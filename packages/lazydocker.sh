#!/usr/bin/env bash
is_installed() { command -v lazydocker >/dev/null 2>&1; }
install_package() {
    # ARCH is set by init_system in the entry point.
    # shellcheck disable=SC2153
    local arch=$ARCH
    [[ $arch != aarch64 ]] || arch=arm64
    install_release_binary jesseduffield/lazydocker 0.25.2 "lazydocker_0.25.2_Linux_${arch}.tar.gz" lazydocker
}
