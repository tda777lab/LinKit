#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
test_dir=$(mktemp -d); trap 'rm -rf -- "$test_dir"' EXIT
mkdir "$test_dir/bin"
for name in lazygit btop git; do
    printf '#!/usr/bin/env bash\nexit 0\n' > "$test_dir/bin/$name"; chmod +x "$test_dir/bin/$name"
done
export PATH="$test_dir/bin:$PATH"
awk -F '\t' 'NF != 6 || seen[$1]++ { exit 1 }' "$ROOT/catalog.tsv"
output=$(bash "$ROOT/install.sh" --profile developer lazygit)
[[ $output == *'SKIP lazygit'* && $output == *'SKIP btop'* ]]
[[ $(printf '%s\n' "$output" | grep -c '^  SKIP lazygit$') == 1 ]]
if bash "$ROOT/install.sh" lazygit unknown >"$test_dir/out" 2>&1; then echo 'Unknown package accepted' >&2; exit 1; fi
grep -q 'Unknown package: unknown' "$test_dir/out"
if bash "$ROOT/install.sh" --profile ../bad >"$test_dir/out" 2>&1; then echo 'Invalid profile accepted' >&2; exit 1; fi
if LINKIT_REPOSITORY=bad bash "$ROOT/bootstrap.sh" >"$test_dir/out" 2>&1; then echo 'Invalid repository accepted' >&2; exit 1; fi
(
    # shellcheck source=lib/common.sh
    source "$ROOT/lib/common.sh"
    # shellcheck disable=SC2329
    uname() { case $1 in -s) echo Linux;; -m) echo aarch64;; esac; }
    printf 'ID=amzn\nVERSION_ID=2023\n' > "$test_dir/os"
    # shellcheck disable=SC2329
    dnf() { :; }
    LINKIT_OS_RELEASE=$test_dir/os init_system >/dev/null
    [[ $OS == amzn && $ARCH == aarch64 ]]
    # shellcheck disable=SC2329
    apt-get() { :; }
    # shellcheck disable=SC2329
    uname() { case $1 in -s) echo Linux;; -m) echo x86_64;; esac; }
    printf 'ID=debian\nVERSION_ID=12\n' > "$test_dir/os"
    LINKIT_OS_RELEASE=$test_dir/os init_system >/dev/null
    [[ $OS == debian && $ARCH == x86_64 ]]
    printf 'ID=unsupported\nVERSION_ID=1\n' > "$test_dir/os"
    if LINKIT_OS_RELEASE=$test_dir/os init_system >"$test_dir/out" 2>&1; then exit 1; fi
    grep -q 'Unsupported OS' "$test_dir/out"
    # shellcheck disable=SC2329
    install_system_package() { printf '%s\n' "$*" > "$test_dir/dependency"; }
    ensure_command linkit_missing dependency-package
    grep -qx dependency-package "$test_dir/dependency"
)
(
    # shellcheck source=packages/adminer.sh
    source "$ROOT/packages/adminer.sh"
    # shellcheck disable=SC2329
    docker() { :; }
    docker_cmd() {
        printf '%s\n' "$*" >> "$test_dir/docker.log"
        case "$1 $2" in 'inspect -f') return 1;; 'network inspect') return 0;; esac
    }
    # shellcheck disable=SC2030
    export LINKIT_ADMINER_NETWORK=postgres-net
    install_package >/dev/null
)
grep -q -- '-p 127.0.0.1:8080:8080 --network postgres-net' "$test_dir/docker.log"
(
    # shellcheck source=packages/adminer.sh
    source "$ROOT/packages/adminer.sh"
    # shellcheck disable=SC2329
    docker() { :; }
    # shellcheck disable=SC2031
    export LINKIT_ADMINER_NETWORK=''
    docker_cmd() { case $1 in inspect|run) return 1;; esac; }
    if install_package >"$test_dir/out" 2>&1; then echo 'Failed Adminer start accepted' >&2; exit 1; fi
    if grep -q '^Adminer:' "$test_dir/out"; then echo 'Adminer reported success after failure' >&2; exit 1; fi
)
if command -v script >/dev/null 2>&1; then
    printf '1\n2\n3\n0\n' | script -q -c "bash '$ROOT/install.sh' help" /dev/null > "$test_dir/menu"
    grep -q 'Terminal Tools' "$test_dir/menu"; grep -q 'Port Forwarding' "$test_dir/menu"; grep -q 'Web Administration' "$test_dir/menu"
    printf '0\n' | script -q -c "bash '$ROOT/install.sh' info" /dev/null > "$test_dir/info"
    grep -q 'Terminal Tools' "$test_dir/info"
fi
# A network failure must be reported without trying to install an asset.
(
    # shellcheck source=lib/common.sh
    source "$ROOT/lib/common.sh"
    # shellcheck source=lib/github.sh
    source "$ROOT/lib/github.sh"
    OS=debian ARCH=x86_64
    # shellcheck disable=SC2329
    curl() { return 22; }
    if install_github example/repo '.*' example >"$test_dir/out" 2>&1; then exit 1; fi
    grep -q 'No stable release available' "$test_dir/out"
)
# Exercise a successful release download and checksum without changing the system.
(
    # shellcheck source=lib/common.sh
    source "$ROOT/lib/common.sh"
    # shellcheck source=lib/github.sh
    source "$ROOT/lib/github.sh"
    OS=debian ARCH=x86_64
    mkdir "$test_dir/fixture"
    printf 'binary' > "$test_dir/fixture/example"
    tar -czf "$test_dir/example-x86_64.tar.gz" -C "$test_dir/fixture" example
    digest=$(sha256sum "$test_dir/example-x86_64.tar.gz"); digest=${digest%% *}
    printf '{"draft":false,"prerelease":false,"tag_name":"v1.0.0","assets":[{"name":"example-x86_64.tar.gz","browser_download_url":"https://github.com/example/repo/archive","digest":"sha256:%s"}]}' "$digest" > "$test_dir/release.json"
    # shellcheck disable=SC2329
    curl() { if [[ $* == *api.github.com* ]]; then cp "$test_dir/release.json" "${@: -1}"; else cp "$test_dir/example-x86_64.tar.gz" "${@: -1}"; fi; }
    # shellcheck disable=SC2329
    as_root() { [[ $1 == install && -f $4 ]]; cp "$4" "$test_dir/installed"; }
    install_github example/repo 'example-{arch}.tar.gz' example >/dev/null
    [[ $(cat "$test_dir/installed") == binary ]]
    sed -i 's/"prerelease":false/"prerelease":true/' "$test_dir/release.json"
    if install_github example/repo 'example-{arch}.tar.gz' example >"$test_dir/out" 2>&1; then exit 1; fi
    grep -q 'No stable release' "$test_dir/out"
    sed -i 's/"prerelease":true/"prerelease":false/' "$test_dir/release.json"
    printf 'corrupted' > "$test_dir/example-x86_64.tar.gz"
    rm "$test_dir/installed"
    if install_github example/repo 'example-{arch}.tar.gz' example >"$test_dir/out" 2>&1; then exit 1; fi
    [[ ! -e $test_dir/installed ]]
)
echo 'Tests passed'
