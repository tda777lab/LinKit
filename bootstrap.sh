#!/usr/bin/env bash
set -euo pipefail
: "${LINKIT_ARCHIVE_URL:?Set LINKIT_ARCHIVE_URL to a trusted release archive URL}"
: "${LINKIT_ARCHIVE_SHA256:?Set LINKIT_ARCHIVE_SHA256 to its SHA-256}"
[[ $LINKIT_ARCHIVE_URL == https://* ]] || { echo 'Archive URL must use HTTPS.' >&2; exit 1; }
[[ $LINKIT_ARCHIVE_SHA256 =~ ^[[:xdigit:]]{64}$ ]] || { echo 'Invalid archive SHA-256.' >&2; exit 1; }
for command in curl sha256sum tar mktemp; do
    command -v "$command" >/dev/null 2>&1 || { echo "Missing command: $command" >&2; exit 1; }
done
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
curl -fsSL --retry 3 "$LINKIT_ARCHIVE_URL" -o "$dir/linkit.tar.gz"
printf '%s  %s\n' "$LINKIT_ARCHIVE_SHA256" "$dir/linkit.tar.gz" | sha256sum -c -
mkdir "$dir/project"
tar -xzf "$dir/linkit.tar.gz" -C "$dir/project"
bash "$dir/project/install.sh" "$@"
