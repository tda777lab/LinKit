#!/usr/bin/env bash
is_installed() { command -v micro >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/zyedidia/micro/releases/download/v2.0.15/micro-2.0.15-linux64.tar.gz'; hash=dfa1b6ae53e4e0b063b54224fd2b6b0a3c3159ea09d042a3a8f5cd001844d44c; member='micro-2.0.15/micro' ;;
        aarch64) url='https://github.com/zyedidia/micro/releases/download/v2.0.15/micro-2.0.15-linux-arm64.tar.gz'; hash=5ca127857bf5500be3879f1a70b27556e737a49da04a1be5334de9e8e8781ad9; member='micro-2.0.15/micro' ;;
    esac
    install_verified_release "$url" "$hash" "$member" micro
}
