#!/usr/bin/env bash
set -eo pipefail
cd "$(dirname "$0")/.."
source lib/common.sh
source lib/packaging.sh
source plugins/app.sh
trap - EXIT

pkg_family() { printf '%s' "$backend"; }
uname() { printf '%s' "$arch"; }
prefix=https://storage.googleapis.com/antigravity-public/antigravity-hub
curl() {
    [[ "${!#}" == "$APP_DOWNLOAD_PAGE" ]] || return 1
    printf '%s\n' "$mock_page"
}
pkg_build_and_install() { calls+="build $*"; }
require_sudo() { SUDO=record; }
record() { calls+="$*"; }
rpm() {
    [[ "${!#}" == antigravity ]] || return 2
    case "$1" in
        -q) [[ -n "$installed" ]] || return "$query_error"; echo "$installed" ;;
        -ql) echo "$manifest" ;;
        *) return 2 ;;
    esac
}
dpkg-query() {
    [[ "${!#}" == antigravity ]] || return 2
    case "$1" in
        -W) [[ -n "$installed" ]] || return "$query_error"; echo "$state $installed" ;;
        -L) echo "$manifest" ;;
        *) return 2 ;;
    esac
}
blocked() {
    local action
    for action in app_install app_update app_uninstall; do
        if "$action" >/dev/null 2>&1; then
            echo "Ação indevida: $action ($backend $installed)" >&2
            exit 1
        fi
        [[ -z "$calls" ]]
    done
}

for backend in rpm deb; do
    manager=dnf
    if [[ "$backend" == deb ]]; then manager=apt-get; fi
    arch=x86_64
    mock_page="$prefix/2.42.0-111/linux-x64/Antigravity.tar.gz"
    mock_page+=" $prefix/2.42.0-222/linux-arm/Antigravity.tar.gz"
    installed=""
    state=installed
    query_error=1
    manifest=/opt/antigravity/resources/app.asar
    calls=""
    [[ "$(app_status 2>&1)" == *"não está instalado"* ]]
    app_uninstall
    [[ -z "$calls" ]]
    app_install
    [[ "$calls" == "build $backend antigravity Antigravity App $prefix/2.42.0-111/linux-x64/Antigravity.tar.gz _app_prepare_packer" ]]
    mock_page="${mock_page/0-111/0-333}"
    [[ "$(_app_download_url)" == "$prefix/2.42.0-333/linux-x64/Antigravity.tar.gz" ]]
    calls=""
    arch=aarch64
    installed=2.9.0
    app_install
    [[ -z "$calls" ]]
    app_update
    [[ "$calls" == "build $backend antigravity Antigravity App $prefix/2.42.0-222/linux-arm/Antigravity.tar.gz _app_prepare_packer" ]]
    calls=""
    installed="2.42.0-1"
    [[ "$(app_status)" == *"$installed"* ]]
    app_update
    [[ -z "$calls" ]]
    mock_page="$prefix/2.43.0-987654/linux-arm/Antigravity.tar.gz"
    app_update
    [[ "$calls" == "build $backend antigravity Antigravity App $mock_page _app_prepare_packer" ]]
    calls=""
    installed=99.0.0
    app_update
    [[ -z "$calls" ]]
    app_uninstall
    [[ "$calls" == "$manager remove -y antigravity" ]]
    calls=""
    installed=""
    mock_page="$prefix/2.43.0-invalid/linux-arm/Antigravity.tar.gz"
    if app_install 2>/dev/null; then exit 1; fi
    [[ -z "$calls" ]]
    mock_page="$prefix/2.43.0-987654/linux-arm/Antigravity.tar.gz"
    query_error=2
    blocked
    installed=1.23.2
    manifest=/usr/share/antigravity/resources/app/product.json
    blocked
    installed=2.42.0
    blocked
    manifest+=$'\n/opt/antigravity/resources/app.asar'
    blocked
    manifest=""
    blocked
    if [[ "$backend" == deb ]]; then
        state=half-installed
        manifest=/opt/antigravity/resources/app.asar
        blocked
    fi
    echo "OK $backend"
done

# O nome do pacote e o comando público permanecem estáveis entre releases.
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/lib" "$work/Antigravity-x64"
for executable in antigravity antigravity-app; do
    printf '%s\n' '  AG_ID="antigravity"' '  AG_EXEC="antigravity"' '  AG_EXEC="antigravity-ide"' > "$work/lib/detect.sh"
    touch "$work/Antigravity-x64/$executable"
    tar -czf "$work/app.tar.gz" -C "$work" "Antigravity-x64/$executable"
    _app_prepare_packer "$work" "$work/app.tar.gz"
    grep -Fq "AG_EXEC=\"$executable\"" "$work/lib/detect.sh"
    grep -Fq 'AG_ID="antigravity"' "$work/lib/detect.sh"
    grep -Fq 'AG_EXEC="antigravity-ide"' "$work/lib/detect.sh"
done
tar -czf "$work/invalid.tar.gz" -C "$work" lib/detect.sh
if _app_prepare_packer "$work" "$work/invalid.tar.gz" 2>/dev/null; then exit 1; fi
echo "OK executáveis do App"
