#!/usr/bin/env bash
is_installed() { command -v bat >/dev/null 2>&1 || command -v batcat >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/sharkdp/bat/releases/download/v0.27.0/bat-v0.27.0-x86_64-unknown-linux-musl.tar.gz'; hash=350b244087c555d316f82c3c2ee45e3273b4dac2530890be892452eb8aa3d22c; member='bat-v0.27.0-x86_64-unknown-linux-musl/bat' ;;
        aarch64) url='https://github.com/sharkdp/bat/releases/download/v0.27.0/bat-v0.27.0-aarch64-unknown-linux-musl.tar.gz'; hash=4a071fc6bcf3cd6eca70981b172cf0f0e25ba8caa286daddaf4303576172f9bd; member='bat-v0.27.0-aarch64-unknown-linux-musl/bat' ;;
    esac
    install_verified_release "$url" "$hash" "$member" bat
}
