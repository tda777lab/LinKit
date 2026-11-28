// The archive digest is configured independently of the download URL.
export default {
  async fetch(request, env) {
    if (request.method !== 'GET') return new Response('Method not allowed', { status: 405 });
    const url = new URL(request.url);
    const match = /^\/([a-z0-9]+(?:-[a-z0-9]+)*)$/.exec(url.pathname);
    if (!match || url.search) return new Response('Invalid command', { status: 400 });
    const command = match[1];
    const version = env.RELEASE_VERSION || '';
    const digest = env.RELEASE_SHA256 || '';
    const repo = env.GITHUB_REPOSITORY || '';
    if (!/^v[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?$/.test(version) ||
        !/^[0-9a-fA-F]{64}$/.test(digest) ||
        !/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(repo)) {
      return new Response('Worker release configuration is invalid', { status: 503 });
    }
    const archive = `https://github.com/${repo}/releases/download/${version}/linkit.tar.gz`;
    const script = `#!/usr/bin/env bash
set -euo pipefail
for cmd in curl sha256sum tar mktemp; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing command: $cmd" >&2; exit 1; }
done
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
curl -fsSL --retry 3 '${archive}' -o "$dir/linkit.tar.gz"
printf '%s  %s\\n' '${digest}' "$dir/linkit.tar.gz" | sha256sum -c -
mkdir "$dir/project"
tar -xzf "$dir/linkit.tar.gz" -C "$dir/project"
bash "$dir/project/install.sh" '${command}'
`;
    return new Response(script, {
      headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' },
    });
  },
};
