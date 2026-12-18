#!/usr/bin/env bash

readonly PACKAGING_REPO="https://github.com/vittico/packaged-gravity.git"

pkg_family() {
    if command -v dnf >/dev/null 2>&1; then
        printf 'rpm'
    elif command -v apt-get >/dev/null 2>&1; then
        printf 'deb'
    else
        c_err "Distribuição não suportada: dnf ou apt-get não foi encontrado."
        return 1
    fi
}

_pkg_check_deps() {
    local family="$1"
    local missing=()
    local command_name

    require_sudo || return 1

    for command_name in git python3 curl; do
        command -v "${command_name}" >/dev/null 2>&1 || missing+=("${command_name}")
    done

    case "${family}" in
        rpm)
            command -v rpmbuild >/dev/null 2>&1 || missing+=("rpm-build")
            if (( ${#missing[@]} > 0 )); then
                c_info "Instalando dependências: ${missing[*]}"
                ${SUDO} dnf install -y "${missing[@]}" || return 1
            fi
            ;;
        deb)
            command -v dpkg-deb >/dev/null 2>&1 || missing+=("dpkg")
            if (( ${#missing[@]} > 0 )); then
                c_info "Atualizando o índice de pacotes..."
                ${SUDO} apt-get update -qq || return 1
                c_info "Instalando dependências: ${missing[*]}"
                ${SUDO} apt-get install -y "${missing[@]}" || return 1
            fi
            ;;
        *)
            c_err "Família de pacotes desconhecida: ${family}"
            return 1
            ;;
    esac
}

pkg_query_version() {
    local family="$1" package="$2" version
    case "${family}" in
        rpm)
            version="$(rpm -q --qf '%{VERSION}\n' "${package}" 2>/dev/null)" || return $?
            ;;
        deb)
            version="$(dpkg-query -W -f='${db:Status-Status} ${Version}\n' "${package}" 2>/dev/null)" || return $?
            case "${version}" in
                "installed "*) ;;
                "config-files "*|"not-installed "*) return 1 ;;
                *) return 2 ;;
            esac
            version="${version#installed }"
            ;;
        *)
            return 1
            ;;
    esac

    printf '%s' "${version}"
}

pkg_files() {
    local family="$1" package="$2"
    case "${family}" in
        rpm) rpm -ql "${package}" 2>/dev/null ;;
        deb) dpkg-query -L "${package}" 2>/dev/null ;;
        *) return 1 ;;
    esac
}

pkg_remove() {
    local family="$1" package="$2"
    require_sudo || return 1
    case "${family}" in
        rpm) ${SUDO} dnf remove -y "${package}" ;;
        deb) ${SUDO} apt-get remove -y "${package}" ;;
        *) return 1 ;;
    esac
}

pkg_version_from_url() {
    grep -oP '(?<=/stable/)[0-9]+\.[0-9]+\.[0-9]+(?=-[0-9]+/)' <<<"$1" | head -n 1
}

pkg_build_and_install() {
    local family="$1" package="$2" label="$3" url="$4"
    local prepare_packer="${5:-}"
    local build_dir
    local tarball
    local packer_dir
    local dist_dir
    local package_file

    _pkg_check_deps "${family}" || return 1

    agv_workdir >/dev/null || return 1
    build_dir="$(mktemp -d "${AGV_WORK_DIR:?}/${package}.XXXXXX")" || return 1
    tarball="${build_dir}/${package}.tar.gz"
    packer_dir="${build_dir}/packaged-gravity"
    dist_dir="${build_dir}/dist"
    mkdir -p "${dist_dir}" || return 1

    c_info "Baixando o ${label}..."
    curl -fL "${url}" -o "${tarball}" || {
        c_err "Falha ao baixar o ${label}."
        return 1
    }

    c_info "Obtendo o empacotador..."
    git clone --depth 1 "${PACKAGING_REPO}" "${packer_dir}" || {
        c_err "Falha ao clonar packaged-gravity."
        return 1
    }

    if [[ -n "${prepare_packer}" ]]; then
        "${prepare_packer}" "${packer_dir}" "${tarball}" || return 1
    fi

    c_info "Gerando o pacote ${family}..."
    (cd "${packer_dir}" && ./build.sh "${tarball}" --format "${family}" --outdir "${dist_dir}") || {
        c_err "Falha ao gerar o pacote do ${label}."
        return 1
    }

    package_file="$(find "${dist_dir}" -type f -name "*.${family}" -print -quit)"
    if [[ -z "${package_file}" ]]; then
        c_err "O empacotador não gerou um arquivo .${family}."
        return 1
    fi

    c_info "Instalando $(basename "${package_file}")..."
    case "${family}" in
        rpm)
            ${SUDO} dnf install -y "${package_file}" || return 1
            ;;
        deb)
            ${SUDO} apt-get install -y "${package_file}" || return 1
            ;;
    esac

    c_ok "${label} instalado com sucesso."
}
