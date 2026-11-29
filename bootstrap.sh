#!/usr/bin/env bash
set -euo pipefail
repo=${LINKIT_REPOSITORY:-tda777lab/LinKit}
[[ $repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo 'Invalid repository.' >&2; exit 1; }
# curl is needed to reach this script; install missing archive tools if necessary.
if ! command -v tar >/dev/null 2>&1 || ! command -v sha256sum >/dev/null 2>&1; then
    [[ -r /etc/os-release ]] || { echo 'Cannot identify the operating system.' >&2; exit 1; }
    # shellcheck source=/dev/null
    source /etc/os-release
    root=(); if (( EUID != 0 )); then root=(sudo); fi
    case ${ID:-}:${VERSION_ID:-} in
        ubuntu:*|debian:*) "${root[@]}" apt-get update; "${root[@]}" apt-get install -y tar coreutils ;;
        amzn:2023) "${root[@]}" dnf install -y tar coreutils ;;
        *) echo 'Unsupported operating system.' >&2; exit 1 ;;
    esac
fi
for command in curl sha256sum tar mktemp awk; do
    command -v "$command" >/dev/null 2>&1 || { echo "Missing command: $command" >&2; exit 1; }
done
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
base="https://github.com/$repo/releases/latest/download"
curl -fsSL --retry 3 "$base/linkit.tar.gz" -o "$dir/linkit.tar.gz"
curl -fsSL --retry 3 "$base/linkit.tar.gz.sha256" -o "$dir/linkit.tar.gz.sha256"
digest=$(awk '$2 == "linkit.tar.gz" {print $1}' "$dir/linkit.tar.gz.sha256")
[[ $digest =~ ^[[:xdigit:]]{64}$ ]] || { echo 'Invalid archive checksum.' >&2; exit 1; }
printf '%s  %s\n' "$digest" "$dir/linkit.tar.gz" | sha256sum -c -
mkdir "$dir/project"
tar -xzf "$dir/linkit.tar.gz" -C "$dir/project"
bash "$dir/project/install.sh" "$@"
