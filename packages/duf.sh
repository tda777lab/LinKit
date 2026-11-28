#!/usr/bin/env bash
is_installed() { command -v duf >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/muesli/duf/releases/download/v0.9.1/duf_0.9.1_linux_x86_64.tar.gz'; hash=5add851e7062c5e56939abb664705e4d14fa2d06289490aff31d51f153832de7; member='duf' ;;
        aarch64) url='https://github.com/muesli/duf/releases/download/v0.9.1/duf_0.9.1_linux_arm64.tar.gz'; hash=22ea0ad29f6610bf443aa351e600de97e47a9b380ef58316606a84bb8f595216; member='duf' ;;
    esac
    install_verified_release "$url" "$hash" "$member" duf
}
