#!/usr/bin/env bash
is_installed() { command -v btop >/dev/null 2>&1; }
install_package() {
    require curl; require sha256sum; require tar; require mktemp; require install
    local dir name hash
    dir=$(mktemp -d)
    name="btop-$ARCH-unknown-linux-musl.tar.gz"
    case $ARCH in
        x86_64) hash=af589cf82cc9ea9c29ce050b9239a13bef2d1492256d476156e1054a42ce89ad ;;
        aarch64) hash=95328e26ab08f42033af26628e2d169206a5a420f35669ce17459ef85114c14c ;;
    esac
    (
        trap 'rm -rf -- "$dir"' EXIT
        set -e
        curl -fsSL --retry 3 "https://github.com/aristocratos/btop/releases/download/v1.4.8/$name" -o "$dir/$name"
        printf '%s  %s\n' "$hash" "$dir/$name" | sha256sum -c -
        tar -xzf "$dir/$name" -C "$dir" btop/bin/btop
        as_root install -m 0755 "$dir/btop/bin/btop" /usr/local/bin/btop
    )
}
