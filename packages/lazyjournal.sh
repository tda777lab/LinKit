#!/usr/bin/env bash
is_installed() { command -v lazyjournal >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/Lifailon/lazyjournal/releases/download/0.8.7/lazyjournal-0.8.7-linux-amd64'; hash=e6f322d764450386ee24581965e9e3c4aad12b3fe926a9fcdc070619bc8d5b2b; member='lazyjournal' ;;
        aarch64) url='https://github.com/Lifailon/lazyjournal/releases/download/0.8.7/lazyjournal-0.8.7-linux-arm64'; hash=45ac79b7c74bf5de19682f9dc1a769bdb136185f1cc9031de8c924a7d75ec83f; member='lazyjournal' ;;
    esac
    install_verified_release "$url" "$hash" "$member" lazyjournal
}
