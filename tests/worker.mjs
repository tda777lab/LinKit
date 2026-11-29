import { readFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
const code = await readFile(new URL('../worker/index.js', import.meta.url), 'utf8');
const { default: worker } = await import(`data:text/javascript;base64,${Buffer.from(code).toString('base64')}`);
const env = { GITHUB_REPOSITORY: 'owner/repo' };
for (const command of ['help', 'info', 'lazygit', 'new-tool']) {
  const response = await worker.fetch(new Request(`https://example.test/${command}`), env);
  assert.equal(response.status, 200);
  const script = await response.text();
  assert.ok(script.includes('releases/latest/download/bootstrap.sh'));
  assert.ok(script.includes(`bash -s -- '${command}' "$@"`));
}
const response = await worker.fetch(new Request('https://example.test/tmuxgo'), env);
const script = await response.text();
const run = spawnSync('bash', ['-c', `curl() { printf '%s\\n' 'printf "<%s>\\n" "$@"'; }; export -f curl; bash -s -- "$@"`, 'test', 'info', 'two words', '$(false)'], { input: script, encoding: 'utf8' });
assert.equal(run.status, 0, run.stderr);
assert.equal(run.stdout, '<tmuxgo>\n<info>\n<two words>\n<$(false)>\n');
for (const path of ['/BAD', '/foo/bar', '/foo%27x', '/foo?x=y']) assert.equal((await worker.fetch(new Request(`https://example.test${path}`), env)).status, 400);
assert.equal((await worker.fetch(new Request('https://example.test/help'), { GITHUB_REPOSITORY: 'bad' })).status, 503);
assert.equal((await worker.fetch(new Request('https://example.test/help', { method: 'POST' }), env)).status, 405);
console.log('Worker tests passed');
