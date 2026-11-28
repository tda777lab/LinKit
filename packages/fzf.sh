#!/usr/bin/env bash
is_installed() { command -v fzf >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/junegunn/fzf/releases/download/v0.75.0/fzf-0.75.0-linux_amd64.tar.gz'; hash=0d6640f83582d991cf429754baad64b07e3a4e439a6019670f4b91da1314141c; member='fzf' ;;
        aarch64) url='https://github.com/junegunn/fzf/releases/download/v0.75.0/fzf-0.75.0-linux_arm64.tar.gz'; hash=bd0717badb6a5620387e014bb94209aac4d9eab6ab77b5348eabb0833aeb4d59; member='fzf' ;;
    esac
    install_verified_release "$url" "$hash" "$member" fzf
}
