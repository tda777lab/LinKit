#!/usr/bin/env bash
is_installed() { command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; }
install_package() {
    if ! command -v docker >/dev/null 2>&1; then ( source "$ROOT/packages/docker.sh" && install_package ) || return 1; fi
    # repo and pattern come from the catalog.
    # shellcheck disable=SC2154
    if package_available docker-compose-plugin; then install_system_package docker-compose-plugin
    else install_github "$repo" "$pattern" docker-compose; fi
}
