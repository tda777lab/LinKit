#!/usr/bin/env bash
error() { printf 'Error: %s\n' "$*" >&2; }
require() { command -v "$1" >/dev/null 2>&1 || { error "Required command not found: $1"; return 1; }; }
init_system() {
    [[ $(uname -s) == Linux ]] || { error 'Only Linux is supported.'; return 1; }
    [[ -r ${LINKIT_OS_RELEASE:-/etc/os-release} ]] || { error 'Cannot read os-release.'; return 1; }
    # shellcheck source=/dev/null
    source "${LINKIT_OS_RELEASE:-/etc/os-release}" || return 1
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
as_root() { if (( EUID == 0 )); then "$@"; else require sudo && sudo -- "$@"; fi; }
install_system_package() {
    if [[ $OS == amzn ]]; then as_root dnf install -y "$@"
    else as_root apt-get update && as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"; fi
}
package_available() {
    if [[ $OS == amzn ]]; then dnf -q info "$1" >/dev/null 2>&1
    else apt-cache show "$1" 2>/dev/null | grep -q '^Package:'; fi
}
ensure_command() { command -v "$1" >/dev/null 2>&1 || install_system_package "${2:-$1}"; }
