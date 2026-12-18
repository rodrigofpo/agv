#!/usr/bin/env bash

register_plugin ide "Antigravity IDE (pacote RPM/DEB)"

readonly IDE_PACKAGE_NAME="antigravity-ide"
readonly IDE_LEGACY_PACKAGE_NAME="antigravity"
readonly IDE_DOWNLOAD_PAGE="https://antigravity.google/download"
readonly IDE_FALLBACK_URL="https://edgedl.me.gvt1.com/edgedl/release2/j0qc3/antigravity/stable/2.5.5-4923483625488384/linux-x64/Antigravity%20IDE.tar.gz"

_ide_legacy_version() {
    local family="$1"
    local version files

    # O App também usa o nome antigravity. Exija versão e estrutura da IDE.
    version="$(pkg_query_version "${family}" "${IDE_LEGACY_PACKAGE_NAME}")" || return 1
    [[ "${version}" =~ ^([0-9]+:)?1\.[0-9]+\.[0-9]+(-[[:alnum:].+~]+)?$ ]] || return 1
    files="$(pkg_files "${family}" "${IDE_LEGACY_PACKAGE_NAME}")" || return 1
    grep -Eq '/antigravity/resources/app/product\.json$' <<<"${files}" || return 1
    if grep -Eq '/resources/app\.asar$' <<<"${files}"; then
        return 1
    fi
    printf '%s' "${version}"
}

_ide_detect_latest_url() {
    local page
    local url
    local user_agent="Mozilla/5.0 (X11; Linux $(uname -m))"

    page="$(curl --compressed -A "${user_agent}" -fsSL "${IDE_DOWNLOAD_PAGE}" 2>/dev/null || true)"
    url="$(printf '%s' "${page}" \
        | grep -oE 'https://edgedl\.me\.gvt1\.com/[^"[:space:]]*/linux-x64/Antigravity%20IDE\.tar\.gz' \
        | head -n 1 || true)"

    if [[ -n "${url}" ]]; then
        printf '%s' "${url}"
    else
        c_warn "Não foi possível detectar a versão mais recente; usando a URL de fallback."
        printf '%s' "${IDE_FALLBACK_URL}"
    fi
}

ide_install() {
    local family
    local current_version
    local url

    family="$(pkg_family)" || return 1
    current_version="$(pkg_query_version "${family}" "${IDE_PACKAGE_NAME}" || true)"
    if [[ -n "${current_version}" ]]; then
        c_warn "Antigravity IDE ${current_version} já está instalado. Use 'agv update ide'."
        return 0
    fi

    url="$(_ide_detect_latest_url)" || return 1
    pkg_build_and_install "${family}" "${IDE_PACKAGE_NAME}" "Antigravity IDE" "${url}"
}

ide_update() {
    local family
    local current_version
    local latest_version
    local url

    family="$(pkg_family)" || return 1
    current_version="$(pkg_query_version "${family}" "${IDE_PACKAGE_NAME}" || true)"
    if [[ -z "${current_version}" ]]; then
        c_info "Antigravity IDE ainda não está instalado; iniciando a instalação."
        ide_install
        return $?
    fi

    url="$(_ide_detect_latest_url)" || return 1
    latest_version="$(pkg_version_from_url "${url}" || true)"
    if [[ -z "${latest_version}" ]]; then
        c_err "Não foi possível extrair a versão da URL de download."
        return 1
    fi

    if [[ "${current_version}" == "${latest_version}" ]]; then
        c_ok "Antigravity IDE já está atualizado (${current_version})."
        return 0
    fi

    c_info "Atualizando o Antigravity IDE de ${current_version} para ${latest_version}..."
    pkg_build_and_install "${family}" "${IDE_PACKAGE_NAME}" "Antigravity IDE" "${url}"
}

ide_status() {
    local family
    local current_version
    local legacy_version

    family="$(pkg_family)" || return 1
    current_version="$(pkg_query_version "${family}" "${IDE_PACKAGE_NAME}" || true)"
    legacy_version="$(_ide_legacy_version "${family}" || true)"

    if [[ -n "${current_version}" ]]; then
        c_ok "Antigravity IDE instalado: ${current_version}"
    else
        c_warn "Antigravity IDE não está instalado."
    fi

    if [[ -n "${legacy_version}" ]]; then
        c_warn "O pacote legado ${IDE_LEGACY_PACKAGE_NAME} (${legacy_version}) ainda está instalado."
        c_warn "Remova-o com 'agv remove-legacy ide'."
    fi
}

ide_uninstall() {
    local family

    family="$(pkg_family)" || return 1
    if ! pkg_query_version "${family}" "${IDE_PACKAGE_NAME}" >/dev/null; then
        c_warn "Antigravity IDE não está instalado."
        return 0
    fi

    pkg_remove "${family}" "${IDE_PACKAGE_NAME}" || return 1
    c_ok "Antigravity IDE removido."
}

ide_remove_legacy() {
    local family

    family="$(pkg_family)" || return 1
    if ! _ide_legacy_version "${family}" >/dev/null; then
        c_warn "Não foi possível confirmar a presença da IDE legada. Nenhuma alteração realizada."
        return 0
    fi
    pkg_remove "${family}" "${IDE_LEGACY_PACKAGE_NAME}" || return 1

    case "${family}" in
        rpm)
            ${SUDO} rm -f /etc/yum.repos.d/antigravity.repo || return 1
            ;;
        deb)
            ${SUDO} rm -f \
                /etc/apt/sources.list.d/antigravity.list \
                /etc/apt/keyrings/antigravity-repo-key.gpg || return 1
            ;;
    esac

    c_ok "Pacote e repositório legados removidos."
}
