// Run with Node.js locally; the deployed Worker itself runs in Cloudflare.
import { readFile } from 'node:fs/promises';
import assert from 'node:assert/strict';

const code = await readFile(new URL('../worker/index.js', import.meta.url), 'utf8');
const { default: worker } = await import(`data:text/javascript;base64,${Buffer.from(code).toString('base64')}`);
const env = { RELEASE_VERSION: 'v1.2.3', RELEASE_SHA256: 'a'.repeat(64), GITHUB_REPOSITORY: 'owner/repo' };
for (const command of ['help', 'info', 'lazygit', 'new-tool']) {
  const response = await worker.fetch(new Request(`https://example.test/${command}`), env);
  assert.equal(response.status, 200);
  const script = await response.text();
  assert.ok(script.includes(`install.sh" '${command}'`));
  assert.ok(script.includes(env.RELEASE_SHA256));
  assert.ok(script.includes('sha256sum -c -'));
}
for (const path of ['/BAD', '/foo/bar', '/foo%27x', '/foo?x=y']) {
  const response = await worker.fetch(new Request(`https://example.test${path}`), env);
  assert.equal(response.status, 400);
}
assert.equal((await worker.fetch(new Request('https://example.test/help'), { ...env, RELEASE_SHA256: 'bad' })).status, 503);
assert.equal((await worker.fetch(new Request('https://example.test/help', { method: 'POST' }), env)).status, 405);
console.log('Worker tests passed');
