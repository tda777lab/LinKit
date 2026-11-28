#!/usr/bin/env bash
is_installed() { command -v dust >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/bootandy/dust/releases/download/v1.2.8/dust-v1.2.8-x86_64-unknown-linux-musl.tar.gz'; hash=4480bb9a3936f23cd9a1d5681618821f7f431ae47af0794be99f2baa5a88a60f; member='dust-v1.2.8-x86_64-unknown-linux-musl/dust' ;;
        aarch64) url='https://github.com/bootandy/dust/releases/download/v1.2.8/dust-v1.2.8-aarch64-unknown-linux-musl.tar.gz'; hash=02140655d64a490e1b1486ae4b55ff797c2e69666e1993cc3c42a2885e169d3c; member='dust-v1.2.8-aarch64-unknown-linux-musl/dust' ;;
    esac
    install_verified_release "$url" "$hash" "$member" dust
}
