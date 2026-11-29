#!/usr/bin/env bash
is_installed() { command -v docker >/dev/null 2>&1; }
install_package() {
    if [[ $OS == amzn ]]; then install_system_package docker || return 1; else install_system_package docker.io || return 1; fi
    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        as_root systemctl enable --now docker
    else
        printf 'Docker installed; start the daemon using your system service manager.\n'
    fi
}
