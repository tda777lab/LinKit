#!/usr/bin/env bash
set -uo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
source "$ROOT/lib/common.sh"
usage() {
    echo 'Usage: ./install.sh [--profile NAME] PACKAGE...'
    echo 'Interactive help: ./install.sh help (or info)'
}
if (($# == 0)); then usage >&2; exit 2; fi
if [[ $1 == help || $1 == info ]]; then
    (($# == 1)) || { echo 'Help accepts no arguments.' >&2; exit 2; }
    exec bash "$ROOT/lib/menu.sh"
fi
requested=()
while (($#)); do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --profile)
            if (($# < 2)) || [[ ! $2 =~ ^[a-zA-Z0-9_-]+$ ]] || [[ ! -f $ROOT/profiles/$2.txt ]]; then
                echo 'Invalid or missing profile name.' >&2; exit 2
            fi
            while IFS= read -r line || [[ -n $line ]]; do
                line=${line%%#*}; line=${line//[[:space:]]/}
                if [[ $line == @catalog ]]; then
                    while IFS=$'\t' read -r name _; do
                        [[ -z $name ]] || requested+=("$name")
                    done < "$ROOT/catalog/terminal-tools.tsv"
                elif [[ -n $line ]]; then
                    requested+=("$line")
                fi
            done < "$ROOT/profiles/$2.txt"
            shift 2 ;;
        --*) echo "Unknown option: $1" >&2; exit 2 ;;
        *) requested+=("$1"); shift ;;
    esac
done
((${#requested[@]})) || { echo 'No packages requested.' >&2; exit 2; }
for package in "${requested[@]}"; do
    if [[ ! $package =~ ^[a-z0-9-]+$ || ! -f $ROOT/packages/$package.sh ]] || ! catalog_has "$package"; then
        echo "Unknown package: $package" >&2; exit 2
    fi
done
init_system || exit 1
results=(); failed=0; seen=' '
for package in "${requested[@]}"; do
    [[ $seen == *" $package "* ]] && continue
    seen+="$package "
    # shellcheck disable=SC1090
    if ( source "$ROOT/packages/$package.sh"; is_installed ); then
        status SKIP "$package is already installed"; results+=("SKIP $package")
    else
        # shellcheck disable=SC1090
        ( set -e; source "$ROOT/packages/$package.sh"; install_package; is_installed )
        result=$?
        if ((result == 0)); then
            status OK "$package installed"; results+=("OK   $package")
        else
            status FAIL "$package installation failed"; results+=("FAIL $package"); failed=1
        fi
    fi
done
printf '\nSummary:\n'; printf '  %s\n' "${results[@]}"
exit "$failed"
