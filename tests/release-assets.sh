#!/usr/bin/env bash
# Network integration test for the pinned release recipes, without installing anything.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
for module in "$ROOT"/packages/*.sh; do
    grep -q 'install_verified_release' "$module" || continue
    for arch in x86_64 aarch64; do
        (
            export ARCH=$arch
            # Called by the sourced package module.
            # shellcheck disable=SC2329
            install_verified_release() {
                local url=$1 hash=$2 member=$3
                curl -fsSL --retry 2 "$url" -o "$dir/archive"
                printf '%s  %s\n' "$hash" "$dir/archive" | sha256sum -c - >/dev/null
                case $url in
                    *.zip) unzip -Z1 "$dir/archive" > "$dir/list" ;;
                    *.tar.xz) tar -tJf "$dir/archive" > "$dir/list" ;;
                    *.tar.gz|*.tgz) tar -tzf "$dir/archive" > "$dir/list" ;;
                    *) return 0 ;;
                esac
                grep -Fxq "$member" "$dir/list" || { echo "Missing $member in $url" >&2; return 1; }
            }
            # shellcheck disable=SC1090
            source "$module"
            install_package
        )
        printf 'OK %s %s\n' "${module##*/}" "$arch"
    done
done
