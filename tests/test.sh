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
while IFS=$'\t' read -r name _; do
    bash "$ROOT/install.sh" "$name" help > "$test_dir/help"
    bash "$ROOT/install.sh" "$name" info > "$test_dir/info"
    cmp "$test_dir/help" "$test_dir/info"
    [[ -s $test_dir/help ]]
done < "$ROOT/catalog.tsv"
if bash "$ROOT/install.sh" '../bad' help >"$test_dir/out" 2>&1; then echo 'Invalid help name accepted' >&2; exit 1; fi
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
    grep -q 'Terminal Tools' "$test_dir/menu"; grep -q 'DATABASES & MESSAGING' "$test_dir/menu"; grep -q 'lk lazyredis' "$test_dir/menu"; grep -q 'lk tbunny' "$test_dir/menu"; grep -q 'lk lazysql' "$test_dir/menu"; grep -q 'lk tmuxgo' "$test_dir/menu"; grep -q 'Port Forwarding' "$test_dir/menu"; grep -q 'Web Administration' "$test_dir/menu"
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
# Do not install lazyredis if its binary cannot run on the current system.
(
    # shellcheck source=lib/common.sh
    source "$ROOT/lib/common.sh"
    # shellcheck source=lib/github.sh
    source "$ROOT/lib/github.sh"
    OS=debian ARCH=x86_64
    mkdir "$test_dir/incompatible"
    printf '#!/usr/bin/env bash\nexit 1\n' > "$test_dir/incompatible/lazyredis"
    tar -czf "$test_dir/lazyredis.tar.gz" -C "$test_dir/incompatible" lazyredis
    printf '{"draft":false,"prerelease":false,"tag_name":"v1.0.0","assets":[{"name":"lazyredis.tar.gz","browser_download_url":"https://github.com/example/repo/archive"}]}' > "$test_dir/lazyredis.json"
    # shellcheck disable=SC2329
    curl() { if [[ $* == *api.github.com* ]]; then cp "$test_dir/lazyredis.json" "${@: -1}"; else cp "$test_dir/lazyredis.tar.gz" "${@: -1}"; fi; }
    # shellcheck disable=SC2329
    as_root() { touch "$test_dir/unexpected-install"; }
    if install_github example/repo 'lazyredis.tar.gz' lazyredis >"$test_dir/out" 2>&1; then exit 1; fi
    grep -q 'lazyredis cannot run on this system' "$test_dir/out"
    [[ ! -e $test_dir/unexpected-install ]]
)
# tmuxgo must install tmux before fetching the release, including when tmuxgo exists.
mkdir -p "$test_dir/project/lib" "$test_dir/project/help"
cp "$ROOT/install.sh" "$ROOT/catalog.tsv" "$test_dir/project/"
cp "$ROOT/lib/common.sh" "$test_dir/project/lib/common.sh"
cat >> "$test_dir/project/lib/common.sh" <<'MOCK'
init_system() { OS=debian; ARCH=x86_64; }
command() { if [[ $1 == -v && ${2:-} == tmux ]]; then return 1; fi; builtin command "$@"; }
ensure_command() { printf '%s\n' "$1" >> "$TEST_LOG"; return "${TEST_DEP_FAIL:-0}"; }
MOCK
cat > "$test_dir/project/lib/github.sh" <<'MOCK'
install_github() { printf 'release %s %s %s\n' "$@" >> "$TEST_LOG"; touch "$TEST_BIN/$3"; chmod +x "$TEST_BIN/$3"; }
MOCK
export TEST_LOG="$test_dir/tmuxgo.log" TEST_BIN="$test_dir/bin"
printf '#!/usr/bin/env bash\nexit 0\n' > "$TEST_BIN/tmuxgo"; chmod +x "$TEST_BIN/tmuxgo"
bash "$test_dir/project/install.sh" tmuxgo > "$test_dir/out"
grep -qx tmux "$TEST_LOG"
if grep -q '^release ' "$TEST_LOG"; then echo 'Installed tmuxgo was downloaded again' >&2; exit 1; fi
rm "$TEST_BIN/tmuxgo"; : > "$TEST_LOG"
bash "$test_dir/project/install.sh" tmuxgo > "$test_dir/out"
grep -Fxq 'release amphiscope/tmuxgo tmuxgo_.*_linux_{goarch}.tar.gz tmuxgo' "$TEST_LOG"
[[ $(head -n 1 "$TEST_LOG") == tmux ]]
: > "$TEST_LOG"; export TEST_DEP_FAIL=1
if bash "$test_dir/project/install.sh" tmuxgo > "$test_dir/out" 2>&1; then echo 'Missing tmux dependency accepted' >&2; exit 1; fi
if grep -q '^release ' "$TEST_LOG"; then echo 'Downloaded after tmux failure' >&2; exit 1; fi
echo 'Tests passed'
