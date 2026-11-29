#!/usr/bin/env bash
is_installed() {
    command -v docker >/dev/null 2>&1 && id -nG "${SUDO_USER:-$(id -un)}" | grep -qw docker
}
install_package() {
    if ! command -v docker >/dev/null 2>&1; then
        if [[ $OS == amzn ]]; then install_system_package docker || return 1; else install_system_package docker.io || return 1; fi
        if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
            as_root systemctl enable --now docker || return 1
        else
            printf 'Docker installed; start the daemon using your system service manager.\n'
        fi
    fi
    local user=${SUDO_USER:-$(id -un)}
    if ! id -nG "$user" | grep -qw docker; then
        as_root usermod -aG docker "$user" || return 1
        printf 'Log out and back in for Docker group membership to take effect.\n'
    fi
}
