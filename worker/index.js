export default {
  async fetch(request, env) {
    if (request.method !== 'GET') return new Response('Method not allowed', { status: 405 });
    const url = new URL(request.url);
    const match = /^\/([a-z0-9]+(?:-[a-z0-9]+)*)$/.exec(url.pathname);
    if (!match || url.search) return new Response('Invalid command', { status: 400 });
    const repo = env.GITHUB_REPOSITORY || '';
    if (!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(repo)) return new Response('Invalid repository', { status: 503 });
    const script = `set -o pipefail\ncurl -fsSL https://github.com/${repo}/releases/latest/download/bootstrap.sh | LINKIT_REPOSITORY='${repo}' bash -s -- '${match[1]}' "$@"\n`;
    return new Response(script, { headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' } });
  },
};
