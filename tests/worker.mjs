import { readFile, mkdtemp, rm, stat } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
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
const rootResponse = await worker.fetch(new Request('https://example.test/'), env);
assert.equal(rootResponse.status, 200);
const rootScript = await rootResponse.text();
const initResponse = await worker.fetch(new Request('https://example.test/init'), env);
assert.equal(initResponse.status, 200);
const initScript = await initResponse.text();
const dir = await mkdtemp(join(tmpdir(), 'linkit-worker-'));
try {
  const target = join(dir, 'lk');
  const init = spawnSync('bash', ['-c', `install() { test "$1" = -m && test "$2" = 0755 && test "$4" = /usr/local/bin/lk && cp "$3" "$TARGET" && chmod "$2" "$TARGET"; }; sudo() { "$@"; }; export -f install sudo; bash -s`], { input: initScript, encoding: 'utf8', env: { ...process.env, TARGET: target } });
  assert.equal(init.status, 0, init.stderr);
  assert.ok((await stat(target)).mode & 0o111);
  for (const args of [['tmux', 'info'], ['--profile', 'developer', 'lazygit'], ['two words', '$(false)'], []]) {
    const command = `curl() { case "$*" in *example.test*) printf '%s' "$WORKER_SCRIPT";; *) printf '%s\\n' 'printf "<%s>\\n" "$@"';; esac; }; export -f curl; "$TARGET" "$@"`;
    const result = spawnSync('bash', ['-c', command, 'test', ...args], { encoding: 'utf8', env: { ...process.env, TARGET: target, WORKER_SCRIPT: rootScript } });
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stdout, (args.length ? args : ['']).map(arg => `<${arg}>\n`).join(''));
  }
} finally {
  await rm(dir, { recursive: true, force: true });
}
for (const path of ['/BAD', '/foo/bar', '/foo%27x', '/foo?x=y']) assert.equal((await worker.fetch(new Request(`https://example.test${path}`), env)).status, 400);
assert.equal((await worker.fetch(new Request('https://example.test/help'), { GITHUB_REPOSITORY: 'bad' })).status, 503);
assert.equal((await worker.fetch(new Request('https://example.test/help', { method: 'POST' }), env)).status, 405);
console.log('Worker tests passed');
