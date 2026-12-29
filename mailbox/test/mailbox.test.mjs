// node mailbox/test/mailbox.test.mjs      (npm i miniflare@4)
import { Miniflare } from 'miniflare'; import fs from 'node:fs'; import assert from 'node:assert/strict';
const dir = new URL('..', import.meta.url).pathname, KEY = 'a-long-test-key-123';
const mf = new Miniflare({ modules: true, script: fs.readFileSync(dir + 'worker.js', 'utf8'), d1Databases: ['DB'], bindings: { OWNER_KEY: KEY }, compatibilityDate: '2026-01-01' });
const db = await mf.getD1Database('DB'); for (const s of fs.readFileSync(dir + 'schema.sql', 'utf8').split(';')) if (s.trim()) await db.prepare(s).run();
const post = async (p, o) => { const r = await mf.dispatchFetch('http://x/api/' + p, { method: 'POST', body: new URLSearchParams(o).toString() }); return (await r.text()).trim().split('\n').map(l => l.split('\t')); };
assert.equal((await post('invite', { key: 'wrong' }))[0][0], 'no');
const inv = (await post('invite', { key: KEY, circle: 'Friends', count: 3 })).slice(1).map(x => x[0]); assert.equal(inv.length, 3); assert.match(inv[0], /^[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$/);
const other = (await post('invite', { key: KEY, circle: 'Others' }))[1][0];
const join = async (i, n) => (await post('join', { invite: i, name: n }))[0];
const a = await join(inv[0].toLowerCase().replaceAll('-', ' '), 'Ada'), b = await join(inv[1], 'Bo'), o = await join(other, 'Zed'); assert.equal(a[0], 'ok'); assert.equal(b[2], 'Bo'); assert.equal(a[3], 'Friends');
assert.equal((await join(inv[2], 'ada'))[0], 'no'); assert.equal((await join('NOPE', 'X'))[0], 'no'); const c = await join(inv[2], 'Cy');
const a2 = await join(inv[0], 'Someone else'); assert.equal(a2[2], 'Ada'); assert.notEqual(a2[1], a[1]);
const [A, B, C, O] = [a[1], b[1], c[1], o[1]]; const ppl = await post('people', { token: A }); assert.deepEqual(ppl.slice(1).map(x => x[1]), ['Ada', 'Bo', 'Cy']); const idB = ppl[2][0], idA = ppl[1][0];
assert.equal((await post('people', { token: 'x' }))[0][0], 'no');
assert.equal((await post('send', { token: O, kind: 'letter', to: idB, body: 'hi' }))[0][0], 'no');                    // not across circles
assert.equal((await post('send', { token: A, kind: 'letter', to: idB, body: 'Dear Bo\n\nA tab\there and a back\\slash.' }))[0][0], 'ok');
let r = await post('collect', { token: B, kind: 'letter' }); assert.equal(r.length, 2); assert.equal(r[1][1], 'Ada'); assert.equal(r[1][3], 'Dear Bo\\n\\nA tab\\there and a back\\\\slash.');
assert.equal((await post('collect', { token: A, kind: 'letter' })).length, 1); await post('done', { token: A, ids: r[1][0] }); assert.equal((await post('collect', { token: B, kind: 'letter' })).length, 2);      // only the one it is for
await post('done', { token: B, ids: r[1][0] }); assert.equal((await post('collect', { token: B, kind: 'letter' })).length, 1);
await post('send', { token: A, kind: 'capsule', to: idA, days: 30, body: 'Hello me' }); r = await post('collect', { token: A, kind: 'capsule' }); assert.deepEqual(r, [['ok', '1', '30']]);
await db.prepare("UPDATE letters SET opens = 1 WHERE kind = 'capsule'").run(); r = await post('collect', { token: A, kind: 'capsule' }); assert.equal(r[1][3], 'Hello me');
await post('send', { token: A, kind: 'bottle', body: 'Ahoy' }); assert.equal((await post('collect', { token: A, kind: 'bottle', look: 1 })).length, 1); assert.equal((await post('collect', { token: O, kind: 'bottle', look: 1 })).length, 1);
r = await post('collect', { token: B, kind: 'bottle' }); assert.equal(r.length, 1); r = await post('collect', { token: B, kind: 'bottle', look: 1 }); assert.equal(r[1][1], ''); assert.equal(r[1][3], 'Ahoy');
assert.equal((await post('collect', { token: C, kind: 'bottle', look: 1 })).length, 1); await post('done', { token: B, ids: r[1][0] });
assert.equal((await post('send', { token: A, kind: 'letter', to: idB, body: 'x'.repeat(4001) }))[0][0], 'no'); assert.equal((await post('send', { token: A, kind: 'letter', to: idB, body: ' ' }))[0][0], 'no');
for (let i = 0; i < 59; i++) assert.equal((await post('send', { token: A, kind: 'bottle', body: 'n' + i }))[0][0], 'ok'); assert.equal((await post('send', { token: A, kind: 'bottle', body: 'one too many' }))[0][0], 'no');
await post('leave', { token: A }); assert.equal((await post('people', { token: a2[1] }))[0][0], 'no'); assert.deepEqual((await post('people', { token: B })).slice(1).map(x => x[1]), ['Bo', 'Cy']); assert.equal((await db.prepare('SELECT COUNT(*) AS n FROM letters').first()).n, 0);
assert.equal((await mf.dispatchFetch('http://x/api/people')).status, 405); assert.equal((await mf.dispatchFetch('http://x/')).status, 200); assert.equal((await mf.dispatchFetch('http://x/owner')).status, 200);
const col = await db.prepare('SELECT hash FROM keys').all(); assert.ok(!col.results.some(k => k.hash === B));
await mf.dispose(); console.log('mailbox: all checks pass');
