#!/usr/bin/env bash
docker_cmd() {
    if docker info >/dev/null 2>&1; then docker "$@"; else as_root docker "$@"; fi
}
is_installed() {
    command -v docker >/dev/null 2>&1 || return 1
    docker_cmd inspect -f '{{.State.Running}}' linkit-adminer 2>/dev/null | grep -qx true || return 1
    [[ -z ${LINKIT_ADMINER_NETWORK:-} ]] || network_connected "$LINKIT_ADMINER_NETWORK"
}
network_connected() {
    docker_cmd network inspect -f '{{range .Containers}}{{println .Name}}{{end}}' "$1" 2>/dev/null | grep -Fxq linkit-adminer
}
install_package() {
    if ! command -v docker >/dev/null 2>&1; then
        ( source "$ROOT/packages/docker.sh" && install_package ) || return 1
    fi
    local network=${LINKIT_ADMINER_NETWORK:-} state
    if [[ -n $network ]]; then docker_cmd network inspect "$network" >/dev/null || return 1; fi
    state=$(docker_cmd inspect -f '{{.State.Running}}' linkit-adminer 2>/dev/null || true)
    if [[ $state == false ]]; then
        docker_cmd start linkit-adminer >/dev/null || return 1
    elif [[ $state != true ]]; then
        local args=(run -d --name linkit-adminer --restart unless-stopped -p 127.0.0.1:8080:8080)
        [[ -z $network ]] || args+=(--network "$network")
        docker_cmd "${args[@]}" adminer:latest >/dev/null || return 1
    fi
    if [[ -n $network ]] && ! network_connected "$network"; then
        docker_cmd network connect "$network" linkit-adminer || return 1
    fi
    printf 'Adminer: http://127.0.0.1:8080\n'
}
