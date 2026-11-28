#!/usr/bin/env bash
is_installed() { command -v yazi >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/sxyazi/yazi/releases/download/v26.9.1/yazi-x86_64-unknown-linux-musl.zip'; hash=9b9c39decccf8cb0ff53a7d637d38f8a79d93bbd0099f4ea9c619ef6bb392f5d; member='yazi-x86_64-unknown-linux-musl/yazi' ;;
        aarch64) url='https://github.com/sxyazi/yazi/releases/download/v26.9.1/yazi-aarch64-unknown-linux-musl.zip'; hash=dd569daecaae914185f295634109295ccd25c1b42b02eb89a74f651970024f2e; member='yazi-aarch64-unknown-linux-musl/yazi' ;;
    esac
    install_verified_release "$url" "$hash" "$member" yazi yazi
}
