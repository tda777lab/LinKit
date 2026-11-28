#!/usr/bin/env bash
is_installed() { command -v lnav >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/tstack/lnav/releases/download/v0.14.1/lnav-0.14.1-linux-musl-x86_64.zip'; hash=ec1750f0a6962eed6bb85ad4249457894f190e961277c56d69c47eecce9e705e; member='lnav-0.14.1/lnav' ;;
        aarch64) url='https://github.com/tstack/lnav/releases/download/v0.14.1/lnav-0.14.1-linux-musl-arm64.zip'; hash=e605ac855af193b5c7201e2fd94372febec931c5721b50fdf828b3e5af90c677; member='lnav-0.14.1/lnav' ;;
    esac
    install_verified_release "$url" "$hash" "$member" lnav
}
