#!/usr/bin/env bash

register_plugin app "Antigravity App (pacote RPM/DEB)"

readonly APP_PACKAGE_NAME="antigravity"
readonly APP_DOWNLOAD_PAGE="https://antigravity.google/download/?os=linux"

_app_download_url() {
    local platform page pattern
    case "$(uname -m)" in
        x86_64) platform=linux-x64 ;;
        aarch64|arm64) platform=linux-arm ;;
        *) c_err "Arquitetura sem suporte para o Antigravity App." ; return 1 ;;
    esac
    page="$(curl --compressed -fsSL --max-time 30 "${APP_DOWNLOAD_PAGE}")" || {
        c_err "Falha ao consultar a página oficial do Antigravity App."
        return 1
    }
    pattern='https://storage\.googleapis\.com/antigravity-public/antigravity-hub/[0-9]+\.[0-9]+\.[0-9]+-[0-9]+/'
    pattern+="${platform}"'/Antigravity\.tar\.gz'
    if [[ "${page}" =~ ${pattern} ]]; then
        printf '%s' "${BASH_REMATCH[0]}"
    else
        c_err "Link oficial do Antigravity App para ${platform} não encontrado."
        return 1
    fi
}

# Saída vazia indica ausência. Uma instalação ambígua bloqueia qualquer alteração.
_app_installed_version() {
    local family="$1" version files
    if version="$(pkg_query_version "${family}" "${APP_PACKAGE_NAME}")"; then
        if [[ "${version}" =~ ^([0-9]+:)?([2-9]|[1-9][0-9]+)\.[0-9]+\.[0-9]+(-[[:alnum:].+~]+)?$ ]] &&
            files="$(pkg_files "${family}" "${APP_PACKAGE_NAME}")" &&
            grep -Fxq '/opt/antigravity/resources/app.asar' <<<"${files}" &&
            ! grep -Eq '/resources/app/product\.json$' <<<"${files}"; then
            printf '%s' "${version}"
            return 0
        fi
        c_err "O pacote antigravity pode pertencer à IDE legada. Verifique com 'agv status ide'."
    elif [[ $? == 1 ]]; then
        return 0
    else
        c_err "Falha ao consultar o pacote antigravity."
    fi
    return 1
}

# O Google mudou o nome do executável na 2.42.0. Preserve o ID do pacote
# e ajuste apenas o executável no clone temporário do packaged-gravity.
_app_prepare_packer() {
    local packer="$1" tarball="$2" entries
    entries="$(tar -tzf "${tarball}")" || return 1
    if grep -Eq '^[^/]+/antigravity-app$' <<<"${entries}"; then
        sed -i 's/^\([[:space:]]*AG_EXEC=\)"antigravity"$/\1"antigravity-app"/' "${packer}/lib/detect.sh" || return 1
    elif ! grep -Eq '^[^/]+/antigravity$' <<<"${entries}"; then
        c_err "Executável do Antigravity App não encontrado no arquivo baixado."
        return 1
    fi
}

_app_install_or_update() {
    local action="$1" family current base url release latest
    family="$(pkg_family)" || return 1
    current="$(_app_installed_version "${family}")" || return 1
    if [[ -n "${current}" && "${action}" == install ]]; then
        c_warn "Antigravity App ${current} já está instalado. Use 'agv update app'."
        return 0
    fi
    url="$(_app_download_url)" || return 1
    if [[ -n "${current}" ]]; then
        release="${url#*/antigravity-hub/}"
        latest="${release%%-*}"
        base="${current#*:}"
        base="${base%%-*}"
        if [[ "$(printf '%s\n' "${latest}" "${base}" | sort -V | head -n 1)" == "${latest}" ]]; then
            c_ok "Antigravity App ${current} instalado. Nenhuma versão mais recente disponível no AGV."
            return 0
        fi
    fi
    pkg_build_and_install "${family}" "${APP_PACKAGE_NAME}" "Antigravity App" "${url}" _app_prepare_packer
}

app_install() { _app_install_or_update install; }
app_update() { _app_install_or_update update; }

app_status() {
    local family current
    family="$(pkg_family)" || return 1
    current="$(_app_installed_version "${family}")" || return 1
    if [[ -n "${current}" ]]; then
        c_ok "Antigravity App instalado: ${current}"
    else
        c_warn "Antigravity App não está instalado."
    fi
}

app_uninstall() {
    local family current
    family="$(pkg_family)" || return 1
    current="$(_app_installed_version "${family}")" || return 1
    if [[ -z "${current}" ]]; then
        c_warn "Antigravity App não está instalado."
        return 0
    fi
    pkg_remove "${family}" "${APP_PACKAGE_NAME}" || return 1
    c_ok "Antigravity App removido."
}
