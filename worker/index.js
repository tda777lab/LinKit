export default {
  async fetch(request, env) {
    if (request.method !== 'GET') return new Response('Method not allowed', { status: 405 });
    const url = new URL(request.url);
    const match = /^\/([a-z0-9]+(?:-[a-z0-9]+)*)?$/.exec(url.pathname);
    if (!match || url.search) return new Response('Invalid command', { status: 400 });
    const repo = env.GITHUB_REPOSITORY || '';
    if (!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(repo)) return new Response('Invalid repository', { status: 503 });
    const args = match[1] ? `'${match[1]}' "$@"` : '"$@"';
    const script = match[1] === 'init' ? `#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp)
trap 'rm -f -- "$tmp"' EXIT
cat > "$tmp" <<'LINKIT_COMMAND'
#!/usr/bin/env bash
set -o pipefail
curl -fsSL '${url.origin}/' | bash -s -- "$@"
LINKIT_COMMAND
if (( EUID == 0 )); then
  install -m 0755 "$tmp" /usr/local/bin/lk
else
  sudo install -m 0755 "$tmp" /usr/local/bin/lk
fi
printf 'Installed /usr/local/bin/lk\n'
` : `set -o pipefail
curl -fsSL https://github.com/${repo}/releases/latest/download/bootstrap.sh | LINKIT_REPOSITORY='${repo}' bash -s -- ${args}
`;
    return new Response(script, { headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' } });
  },
};
