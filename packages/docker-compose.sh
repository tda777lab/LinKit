#!/usr/bin/env bash
is_installed() { command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; }
install_package() {
    if ! command -v docker >/dev/null 2>&1; then
        ( source "$ROOT/packages/docker.sh"; install_package )
    fi
    require curl; require sha256sum; require mktemp; require install
    local dir name hash
    dir=$(mktemp -d)
    name="docker-compose-linux-$ARCH"
    case $ARCH in
        x86_64) hash=b8840f5008c447f41fce0a57ae3adeab42c89b1eb6e6012524bcabbfb4ffbaf6 ;;
        aarch64) hash=1a9c918b2fb49b9c87f0018c64b5abd0d30715155e98dc939779fbaee6c414d3 ;;
    esac
    (
        trap 'rm -rf -- "$dir"' EXIT
        set -e
        curl -fsSL --retry 3 "https://github.com/docker/compose/releases/download/v5.8.0/$name" -o "$dir/$name"
        printf '%s  %s\n' "$hash" "$dir/$name" | sha256sum -c -
        as_root install -d -m 0755 /usr/local/lib/docker/cli-plugins
        as_root install -m 0755 "$dir/$name" /usr/local/lib/docker/cli-plugins/docker-compose
    )
}
