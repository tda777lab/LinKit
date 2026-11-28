#!/usr/bin/env bash
is_installed() { command -v rg >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-x86_64-unknown-linux-musl.tar.gz'; hash=54268ab4643c00a290a29b0086066d64b3f56236dd805ec64629a86f9bd29fd0; member='ripgrep-16.0.0-x86_64-unknown-linux-musl/rg' ;;
        aarch64) url='https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-aarch64-unknown-linux-musl.tar.gz'; hash=374f1886be881e8e8683d7107278f7af1b6017fda75eb97de71f5783f42b0110; member='ripgrep-16.0.0-aarch64-unknown-linux-musl/rg' ;;
    esac
    install_verified_release "$url" "$hash" "$member" rg
}
