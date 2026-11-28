#!/usr/bin/env bash
is_installed() { command -v hx >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/helix-editor/helix/releases/download/25.07.1/helix-25.07.1-x86_64-linux.tar.xz'; hash=3f08e63ecd388fff657ad39722f88bb03dcf326f1f2da2700d99e1dc40ab2e8b; member='helix-25.07.1-x86_64-linux/hx' ;;
        aarch64) url='https://github.com/helix-editor/helix/releases/download/25.07.1/helix-25.07.1-aarch64-linux.tar.xz'; hash=ce23fa8d395e633e3e54c052012f11965d91d8d5c2bfa659685f50430b4f8175; member='helix-25.07.1-aarch64-linux/hx' ;;
    esac
    install_verified_release "$url" "$hash" "$member" hx helix
}
