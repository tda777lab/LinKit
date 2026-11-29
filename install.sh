#!/usr/bin/env bash
set -uo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
source "$ROOT/lib/common.sh"
# shellcheck source=lib/github.sh
source "$ROOT/lib/github.sh"
usage() { echo 'Usage: bash install.sh [--profile NAME] PACKAGE... (or help/info)'; }
if (($# == 0)); then usage >&2; exit 2; fi
if [[ $1 == help || $1 == info ]]; then
    (($# == 1)) || { error 'Help accepts no arguments.'; exit 2; }
    exec bash "$ROOT/lib/menu.sh"
fi
show_tool_help() { cat "$ROOT/help/tools/$1.txt" || { error "Help unavailable for $1"; return 1; }; }
if (($# == 2)) && [[ $2 == help || $2 == info ]]; then
    if [[ ! $1 =~ ^[a-z0-9-]+$ ]] || ! awk -F '\t' -v n="$1" '$1 == n { found=1 } END { exit !found }' "$ROOT/catalog.tsv"; then
        error "Unknown package: $1"; exit 2
    fi
    show_tool_help "$1"
    exit $?
fi
requested=()
while (($#)); do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --profile)
            if (($# < 2)) || [[ ! $2 =~ ^[a-zA-Z0-9_-]+$ || ! -f $ROOT/profiles/$2.txt ]]; then error 'Invalid or missing profile name.'; exit 2; fi
            while IFS= read -r line || [[ -n $line ]]; do
                line=${line%%#*}; line=${line//[[:space:]]/}
                if [[ $line == @catalog ]]; then
                    while IFS=$'\t' read -r name _; do requested+=("$name"); done < "$ROOT/catalog.tsv"
                elif [[ -n $line ]]; then requested+=("$line"); fi
            done < "$ROOT/profiles/$2.txt"
            shift 2 ;;
        --*) error "Unknown option: $1"; exit 2 ;;
        *) requested+=("$1"); shift ;;
    esac
done
((${#requested[@]})) || { error 'No packages requested.'; exit 2; }
for package in "${requested[@]}"; do
    if [[ ! $package =~ ^[a-z0-9-]+$ ]] || ! awk -F '\t' -v n="$package" '$1 == n { found=1 } END { exit !found }' "$ROOT/catalog.tsv"; then
        error "Unknown package: $package"; exit 2
    fi
done
init_system || exit 1
results=(); failed=0; seen=' '
for package in "${requested[@]}"; do
    [[ $seen == *" $package "* ]] && continue
    seen+="$package "
    # shellcheck disable=SC2034
    IFS=$'\t' read -r name category description system_package repo pattern < <(awk -F '\t' -v n="$package" '$1 == n {print; exit}' "$ROOT/catalog.tsv")
    if [[ -f $ROOT/packages/$package.sh ]]; then
        # shellcheck disable=SC1090
        if ( source "$ROOT/packages/$package.sh" && is_installed ); then result=skip
        elif ( source "$ROOT/packages/$package.sh" && install_package && is_installed ); then result=ok
        else result=fail; fi
    else
        installed=0
        if command -v "$package" >/dev/null 2>&1 || { [[ $package == bat ]] && command -v batcat >/dev/null 2>&1; }; then installed=1; fi
        if [[ $package == lazygit ]] && ! command -v git >/dev/null 2>&1; then installed=0; fi
        if [[ $package == tmuxgo ]] && ! command -v tmux >/dev/null 2>&1; then installed=0; fi
        if ((installed)); then result=skip
        elif (
            if [[ $package == lazygit ]]; then ensure_command git || exit 1; command -v lazygit >/dev/null 2>&1 && exit 0; fi
            if [[ $package == tmuxgo ]]; then ensure_command tmux || exit 1; command -v tmuxgo >/dev/null 2>&1 && exit 0; fi
            if [[ $system_package != - ]] && package_available "$system_package"; then install_system_package "$system_package" || exit 1
            elif [[ $repo != - ]]; then install_github "$repo" "$pattern" "$package" || exit 1
            else error "Package $package is unavailable in system repositories."; exit 1; fi
            if ! command -v "$package" >/dev/null 2>&1 && ! { [[ $package == bat ]] && command -v batcat >/dev/null 2>&1; }; then
                error "Executable for $package was not found after installation."; exit 1
            fi
        ); then result=ok
        else result=fail; fi
    fi
    case $result in
        skip) printf '[SKIP] %s is already installed\n' "$package"; results+=("SKIP $package") ;;
        ok)
            printf '[OK] %s installed\n' "$package"; results+=("OK   $package")
            if [[ $package == lazydocker ]] && ! [[ -S /var/run/docker.sock && -r /var/run/docker.sock && -w /var/run/docker.sock ]]; then
                if [[ -t 1 && -z ${NO_COLOR:-} ]]; then printf '\033[31m'; fi
                printf '[WARNING] LazyDocker will not work until you reconnect to the terminal.'
                if [[ -t 1 && -z ${NO_COLOR:-} ]]; then printf '\033[0m'; fi
                printf '\n'
            fi ;;
        fail) printf '[FAIL] %s installation failed\n' "$package" >&2; results+=("FAIL $package"); failed=1 ;;
    esac
done
printf '\nSummary:\n'; printf '  %s\n' "${results[@]}"
exit "$failed"
