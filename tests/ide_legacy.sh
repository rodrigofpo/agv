#!/usr/bin/env bash
set -eo pipefail
cd "$(dirname "$0")/.."
source lib/common.sh
source lib/packaging.sh
source plugins/ide.sh
trap - EXIT

# Intercepte todas as operações administrativas, inclusive a limpeza de /etc.
pkg_family() { printf '%s' "$backend"; }
require_sudo() { SUDO=record; calls="sudo"; }
record() { calls+="|$*"; }
rpm() {
    [[ "${!#}" == antigravity ]] || return 1
    case "$1" in
        -q) printf '%s\n' "$pkg_version" ;;
        -ql) printf '%s\n' "$manifest" ;;
        *) return 1 ;;
    esac
}
dpkg-query() {
    [[ "${!#}" == antigravity ]] || return 1
    case "$1" in
        -W) printf '%s %s\n' "$state" "$pkg_version" ;;
        -L) printf '%s\n' "$manifest" ;;
        *) return 1 ;;
    esac
}

check() {
    local pkg_version="$1" manifest="$2" expected="$3" state="${4:-installed}"
    local calls="" output
    output="$(ide_status 2>&1)"
    ide_remove_legacy >/dev/null 2>&1
    if [[ "$expected" == legacy ]]; then
        [[ "$output" == *"remove-legacy ide"* ]]
        [[ "$calls" == "sudo|$manager remove -y antigravity|rm -f /etc/"* ]]
    else
        [[ "$output" != *"remove-legacy ide"* ]]
        [[ -z "$calls" ]]
    fi
    echo "OK $backend $pkg_version $state $expected"
}

ide=/usr/share/antigravity/resources/app/product.json
app=/opt/antigravity/resources/app.asar
for backend in rpm deb; do
    manager=dnf
    if [[ "$backend" == deb ]]; then
        manager=apt-get
        check 1.23.2-123 "$ide" legacy
        check 1.23.2-123 "$ide" skip config-files
    fi
    check 1.23.2 "$ide" legacy
    check 2.41.2 "$app" skip
    check 2.41.2 "$ide" skip
    check 1.23.2 "$app" skip
    check 1.23.2 "$ide"$'\n'"$app" skip
    check 1.23.2 "" skip
    check unknown "$ide" skip
    check $'1.23.2\n2.41.2' "$ide" skip
done
