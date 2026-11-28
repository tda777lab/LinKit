#!/usr/bin/env bash
is_installed() { command -v systemctl-tui >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/rgwood/systemctl-tui/releases/download/v0.8.0/systemctl-tui-x86_64-unknown-linux-musl.tar.gz'; hash=69e1236a9a5f742fa905338e252e883c8139253ed863aad28dde47446d0bb909; member='systemctl-tui' ;;
        aarch64) url='https://github.com/rgwood/systemctl-tui/releases/download/v0.8.0/systemctl-tui-aarch64-unknown-linux-musl.tar.gz'; hash=412a7a60b62b0811e9ee30f741f91130b103cf0adf22eb70003269b31d620b1a; member='systemctl-tui' ;;
    esac
    install_verified_release "$url" "$hash" "$member" systemctl-tui
}
