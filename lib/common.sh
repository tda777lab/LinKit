#!/usr/bin/env bash
status() {
    local label=$1 color='' reset=''
    if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
        case $label in OK) color=$'\e[32m';; SKIP) color=$'\e[33m';; FAIL) color=$'\e[31m';; esac
        reset=$'\e[0m'
    fi
    printf '%s[%s]%s %s\n' "$color" "$label" "$reset" "$2"
}
error() { printf 'Error: %s\n' "$*" >&2; }
require() { command -v "$1" >/dev/null 2>&1 || { error "Required command not found: $1"; return 1; }; }
catalog_has() {
    local name
    while IFS=$'\t' read -r name _; do
        [[ $name == "$1" ]] && return 0
    done < "$ROOT/catalog/terminal-tools.tsv"
    return 1
}
init_system() {
    [[ $(uname -s) == Linux ]] || { error 'Only Linux is supported.'; return 1; }
    [[ -r /etc/os-release ]] || { error 'Cannot read /etc/os-release.'; return 1; }
    # shellcheck source=/dev/null
    source /etc/os-release
    case ${ID:-}:${VERSION_ID:-} in
        ubuntu:*|debian:*) OS=$ID; require apt-get || return 1 ;;
        amzn:2023) OS=amzn; require dnf || return 1 ;;
        *) error "Unsupported OS: ${ID:-unknown} ${VERSION_ID:-unknown}"; return 1 ;;
    esac
    case $(uname -m) in
        x86_64|amd64) ARCH=x86_64 ;;
        aarch64|arm64) ARCH=aarch64 ;;
        *) error "Unsupported architecture: $(uname -m)"; return 1 ;;
    esac
    printf 'Detected %s %s (%s)\n' "$OS" "${VERSION_ID:-}" "$ARCH"
}
as_root() {
    if (( EUID == 0 )); then "$@"; else require sudo && sudo -- "$@"; fi
}
install_system_package() {
    if [[ $OS == amzn ]]; then
        as_root dnf install -y "$@"
    else
        as_root apt-get update && as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"
    fi
}
download_checked() {
    local url=$1 checksum_url=$2 name=$3 dir=$4 expected
    require curl && require sha256sum && require awk || return 1
    curl -fsSL --retry 3 "$url" -o "$dir/$name" || return 1
    curl -fsSL --retry 3 "$checksum_url" -o "$dir/checksums" || return 1
    expected=$(awk -v name="$name" '{n=$2; sub(/^\*/, "", n); if (n == name) print $1}' "$dir/checksums")
    [[ $expected =~ ^[[:xdigit:]]{64}$ ]] || { error "Missing or invalid checksum for $name"; return 1; }
    printf '%s  %s\n' "$expected" "$dir/$name" | sha256sum -c -
}
install_release_binary() {
    local repo=$1 version=$2 name=$3 binary=$4 dir
    require tar && require install && require mktemp || return 1
    dir=$(mktemp -d) || return 1
    (
        trap 'rm -rf -- "$dir"' EXIT
        set -e
        download_checked "https://github.com/$repo/releases/download/v$version/$name" "https://github.com/$repo/releases/download/v$version/checksums.txt" "$name" "$dir"
        tar -xzf "$dir/$name" -C "$dir" "$binary"
        as_root install -m 0755 "$dir/$binary" "/usr/local/bin/$binary"
    )
}
install_verified_release() {
    local url=$1 hash=$2 member=$3 binary=$4 extra=${5:-} dir archive
    require curl; require sha256sum; require tar; require mktemp; require install
    case $url in
        *.zip) if ! command -v unzip >/dev/null 2>&1; then install_system_package unzip; fi ;;
        *.tar.xz) if ! command -v xz >/dev/null 2>&1; then
            if [[ $OS == amzn ]]; then install_system_package xz; else install_system_package xz-utils; fi
        fi ;;
    esac
    dir=$(mktemp -d)
    archive=$dir/archive
    (
        trap 'rm -rf -- "$dir"' EXIT
        set -e
        curl -fsSL --retry 3 "$url" -o "$archive"
        printf '%s  %s\n' "$hash" "$archive" | sha256sum -c -
        case $url in
            *.zip) unzip -q "$archive" -d "$dir" ;;
            *.tar.xz) tar -xJf "$archive" -C "$dir" ;;
            *.tar.gz|*.tgz) tar -xzf "$archive" -C "$dir" ;;
            *) mv "$archive" "$dir/$member" ;;
        esac
        if [[ $extra == helix ]]; then
            as_root install -d -m 0755 /usr/local/lib/helix/runtime
            as_root cp -R "$dir/${member%/*}/runtime/." /usr/local/lib/helix/runtime/
            as_root install -m 0755 "$dir/$member" /usr/local/lib/helix/hx
            # Variables are evaluated later by the installed launcher.
            # shellcheck disable=SC2016
            printf '#!/bin/sh\nexport HELIX_RUNTIME="${HELIX_RUNTIME:-/usr/local/lib/helix/runtime}"\nexec /usr/local/lib/helix/hx "$@"\n' > "$dir/hx"
            as_root install -m 0755 "$dir/hx" /usr/local/bin/hx
        else
            as_root install -m 0755 "$dir/$member" "/usr/local/bin/$binary"
            if [[ $extra == yazi ]]; then as_root install -m 0755 "$dir/${member%/*}/ya" /usr/local/bin/ya; fi
        fi
    )
}
