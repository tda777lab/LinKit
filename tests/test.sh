#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
mkdir "$dir/bin"
for name in lazygit lazydocker btop; do
    printf '#!/usr/bin/env bash\nexit 0\n' > "$dir/bin/$name"
    chmod +x "$dir/bin/$name"
done
export PATH="$dir/bin:$PATH"
output=$(bash "$ROOT/install.sh" --profile developer lazygit)
[[ $output == *'SKIP lazygit'* && $output == *'SKIP btop'* ]]
[[ $(printf '%s\n' "$output" | grep -c '^  SKIP lazygit$') == 1 ]]
if bash "$ROOT/install.sh" lazygit unknown >"$dir/out" 2>&1; then
    echo 'Unknown package unexpectedly succeeded' >&2; exit 1
fi
grep -q 'Unknown package: unknown' "$dir/out"
if bash "$ROOT/install.sh" --profile ../bad >"$dir/out" 2>&1; then
    echo 'Invalid profile unexpectedly succeeded' >&2; exit 1
fi
if bash "$ROOT/bootstrap.sh" >"$dir/out" 2>&1; then
    echo 'Bootstrap accepted missing archive settings' >&2; exit 1
fi
mkdir -p "$dir/project/packages"
cp "$ROOT/install.sh" "$dir/project/"
cp -R "$ROOT/lib" "$dir/project/"
cat > "$dir/project/packages/broken.sh" <<'PACKAGE'
is_installed() { return 1; }
install_package() { false; echo 'Should not continue' >&2; }
PACKAGE
if bash "$dir/project/install.sh" broken >"$dir/out" 2>&1; then
    echo 'Failed installation unexpectedly succeeded' >&2; exit 1
fi
grep -q 'FAIL broken' "$dir/out"
if grep -q 'Should not continue' "$dir/out"; then
    echo 'Installation continued after failure' >&2; exit 1
fi
echo 'Tests passed'
