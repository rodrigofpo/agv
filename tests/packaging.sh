#!/usr/bin/env bash
set -eo pipefail
cd "$(dirname "$0")/.."
source lib/common.sh
source lib/packaging.sh
source plugins/ide.sh

# Simule a rede, o empacotador e todas as operações administrativas.
pkg_family() { printf '%s' "$backend"; }
require_sudo() { SUDO=record; }
record() { calls+="|$*"; }
rpmbuild() { return 1; }
dpkg-deb() { return 1; }
rpm() {
    [[ "${!#}" == antigravity-ide && -n "$installed" ]] || return 1
    printf '%s' "$installed"
}
dpkg-query() {
    [[ "${!#}" == antigravity-ide && -n "$installed" ]] || return 1
    printf 'installed %s' "$installed"
}
curl() {
    if [[ "$1" == --compressed ]]; then
        printf '%s' 'https://edgedl.me.gvt1.com/stable/2.10.0-123/linux-x64/Antigravity%20IDE.tar.gz'
    else
        [[ "$3" == -o ]] || return 1
        touch "$4"
    fi
}
git() {
    local dir="${!#}"
    mkdir "$dir" || return 1
    cat > "$dir/build.sh" <<'BUILD'
#!/usr/bin/env bash
[[ -f "$1" && "$2" == --format && "$4" == --outdir ]] || exit 1
touch "$5/result.${OUTPUT_FORMAT:-$3}"
BUILD
    chmod +x "$dir/build.sh"
}

for backend in rpm deb; do
    manager=dnf
    other=deb
    if [[ "$backend" == deb ]]; then
        manager=apt-get
        other=rpm
    fi
    calls=""
    installed=""
    ide_install
    [[ "$calls" == "|$manager install -y "*/result."$backend" ]]
    first="$calls"
    calls=""
    installed=2.9.0
    ide_update
    [[ "$calls" == "|$manager install -y "*/result."$backend" && "$calls" != "$first" ]]
    calls=""
    installed=2.10.0
    ide_update
    [[ -z "$calls" ]]
    ide_uninstall
    [[ "$calls" == "|$manager remove -y antigravity-ide" ]]
    calls=""
    if OUTPUT_FORMAT="$other" pkg_build_and_install "$backend" exemplo Exemplo https://example.invalid/archive 2>/dev/null; then
        exit 1
    fi
    [[ -z "$calls" ]]
    echo "OK $backend"
done
