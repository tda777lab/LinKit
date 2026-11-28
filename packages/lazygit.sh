#!/usr/bin/env bash
is_installed() { command -v lazygit >/dev/null 2>&1 && command -v git >/dev/null 2>&1; }
install_package() {
    if ! command -v git >/dev/null 2>&1; then install_system_package git; fi
    if command -v lazygit >/dev/null 2>&1; then return 0; fi
    # ARCH is set by init_system in the entry point.
    # shellcheck disable=SC2153
    local arch=$ARCH
    [[ $arch != aarch64 ]] || arch=arm64
    install_release_binary jesseduffield/lazygit 0.65.1 "lazygit_0.65.1_linux_${arch}.tar.gz" lazygit
}
