// The mailbox behind Pen Pal, Message in a Bottle and Time Capsule Post (MIT).
// A Cloudflare Worker with one D1 database (binding DB) and one secret (OWNER_KEY).
// People join with an invitation; a letter waits until it is collected, and is then deleted.
const MAX_BODY = 4000, MAX_NAME = 24, MAX_WAITING = 60, INVITE_DAYS = 30, INVITE_USES = 6, FAR = 366 * 20;
const DAY = 86400000, KINDS = ['letter', 'bottle', 'capsule'];
const ABC = 'ABCDEFGHJKMNPQRSTVWXYZ23456789';

const bytes = n => crypto.getRandomValues(new Uint8Array(n));
const id = () => [...bytes(12)].map(b => b.toString(16).padStart(2, '0')).join('');
const code = () => { let s = ''; while (s.length < 12) { const b = bytes(1)[0]; if (b < 240) s += ABC[b % 30]; } return s.match(/.{4}/g).join('-'); };
const tidy = s => String(s || '').toUpperCase().replace(/[^A-Z0-9]/g, '').replace(/(.{4})(?=.)/g, '$1-');
const hash = async s => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s)))].map(b => b.toString(16).padStart(2, '0')).join('');
const clean = (s, n) => String(s || '').replace(/[\u0000-\u0009\u000b-\u001f\u007f]/g, ' ').trim().slice(0, n);
const esc = s => String(s ?? '').replace(/\\/g, '\\\\').replace(/\t/g, '\\t').replace(/\r/g, '').replace(/\n/g, '\\n');
// answers are plain rows of fields with tabs between them: "ok" or "no" first, so that a small reader can read them
const rows = (list, status = 200) => new Response(list.map(r => r.map(esc).join('\t')).join('\n') + '\n', { status, headers: { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff' } });
const no = (why, status = 400) => rows([['no', why]], status);
async function same(a, b) { const [x, y] = await Promise.all([hash(a), hash(b)]); let d = 0; for (let i = 0; i < x.length; i++) d |= x.charCodeAt(i) ^ y.charCodeAt(i); return d === 0; }

async function api(path, f, env) {
  const db = env.DB, now = Date.now(), q = (s, ...a) => db.prepare(s).bind(...a);

  if (path === 'invite') {                                       // only the owner makes invitations
    if (!env.OWNER_KEY || env.OWNER_KEY.length < 12) return no('Set the OWNER_KEY secret first (12 characters or more).', 503);
    if (!await same(String(f.get('key') || ''), env.OWNER_KEY)) return no('That is not the owner key.', 403);
    const name = clean(f.get('circle'), 40) || 'Friends';
    let c = await q('SELECT id FROM circles WHERE name = ?', name).first();
    if (!c) { c = { id: id() }; await q('INSERT INTO circles (id, name) VALUES (?, ?)', c.id, name).run(); }
    const n = Math.max(1, Math.min(10, parseInt(f.get('count')) || 1)), out = [];
    for (let i = 0; i < n; i++) { const v = code(); await q('INSERT INTO invites (code, circle, made) VALUES (?, ?, ?)', v, c.id, now).run(); out.push([v]); }
    await q('DELETE FROM invites WHERE person IS NULL AND made < ?', now - INVITE_DAYS * DAY).run();
    return rows([['ok', name], ...out]);
  }

  if (path === 'join') {
    const v = await q('SELECT * FROM invites WHERE code = ?', tidy(f.get('invite'))).first();
    if (!v || (!v.person && v.made < now - INVITE_DAYS * DAY)) return no('That invitation is not known here, or it is too old.', 403);
    if (v.uses >= INVITE_USES) return no('That invitation has been used on too many devices.', 403);
    let p = v.person;
    if (!p) {
      const name = clean(f.get('name'), MAX_NAME);
      if (!name) return no('Please give a name.');
      const all = await q('SELECT name FROM people WHERE circle = ?', v.circle).all();
      if (all.results.some(x => x.name.toLowerCase() === name.toLowerCase())) return no('Somebody here already has that name.');
      p = id(); await q('INSERT INTO people (id, circle, name) VALUES (?, ?, ?)', p, v.circle, name).run();
    }
    // an invitation used again (another app, another device) belongs to the same person
    const took = await q('UPDATE invites SET person = ?, uses = uses + 1 WHERE code = ? AND (person IS NULL OR person = ?)', p, v.code, p).run();
    if (!took.meta.changes) return no('That invitation was just used.', 409);
    const key = id() + id(); await q('INSERT INTO keys (hash, person) VALUES (?, ?)', await hash(key), p).run();
    const me = await q('SELECT p.name AS name, c.name AS circle FROM people p JOIN circles c ON c.id = p.circle WHERE p.id = ?', p).first();
    return rows([['ok', key, me.name, me.circle]]);
  }

  const me = await q('SELECT p.* FROM keys k JOIN people p ON p.id = k.person WHERE k.hash = ?', await hash(String(f.get('token') || ''))).first();
  if (!me) return no('Please join again: this mailbox does not know you.', 401);
  const kind = f.get('kind');

  if (path === 'people') {
    const r = await q('SELECT id, name FROM people WHERE circle = ? ORDER BY name COLLATE NOCASE', me.circle).all();
    return rows([['ok', me.name], ...r.results.map(p => [p.id, p.name, p.id === me.id ? 'me' : ''])]);
  }
  if (path === 'send') {
    const body = String(f.get('body') || '').replace(/\r/g, '').replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, ' ').trim();
    if (!KINDS.includes(kind)) return no('Unknown kind of post.');
    if (!body) return no('There is nothing written on it.');
    if (body.length > MAX_BODY) return no('It is too long: ' + MAX_BODY + ' letters at most.');
    let to = null;
    if (kind !== 'bottle') {
      const p = await q('SELECT id FROM people WHERE id = ? AND circle = ?', String(f.get('to') || ''), me.circle).first();
      if (!p) return no('That person is not in your circle.');
      to = p.id;
    }
    const w = await q('SELECT COUNT(*) AS n FROM letters WHERE sender = ?', me.id).first();
    if (w.n >= MAX_WAITING) return no('You already have ' + MAX_WAITING + ' waiting to be collected.', 429);
    const days = Math.max(0, Math.min(FAR, parseFloat(f.get('days')) || 0));
    await q('INSERT INTO letters (id, circle, kind, sender, name, recipient, body, made, opens) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)', id(), me.circle, kind, me.id, me.name, to, body, now, Math.round(now + days * DAY)).run();
    return rows([['ok']]);
  }
  if (path === 'collect') {                                      // nothing is deleted until the reader says that it has it
    if (!KINDS.includes(kind)) return no('Unknown kind of post.');
    if (kind === 'bottle' && f.get('look') === '1') {
      const held = await q("SELECT id FROM letters WHERE kind = 'bottle' AND recipient = ?", me.id).first();
      if (!held) await q("UPDATE letters SET recipient = ? WHERE id = (SELECT id FROM letters WHERE kind = 'bottle' AND circle = ? AND recipient IS NULL AND sender <> ? AND opens <= ? ORDER BY RANDOM() LIMIT 1) AND recipient IS NULL", me.id, me.circle, me.id, now).run();
    }
    const r = await q('SELECT id, name, body, made FROM letters WHERE recipient = ? AND kind = ? AND opens <= ? ORDER BY opens LIMIT 5', me.id, kind, now).all();
    const later = kind === 'bottle' ? { n: 0 } : await q('SELECT COUNT(*) AS n, MIN(opens) AS t FROM letters WHERE recipient = ? AND kind = ? AND opens > ?', me.id, kind, now).first();
    return rows([['ok', later.n, later.t ? Math.max(1, Math.ceil((later.t - now) / DAY)) : ''], ...r.results.map(l => [l.id, kind === 'bottle' ? '' : l.name, Math.floor((now - l.made) / DAY), l.body])]);
  }
  if (path === 'done') {
    for (const l of String(f.get('ids') || '').split(',').slice(0, 10)) if (l) await q('DELETE FROM letters WHERE id = ? AND recipient = ?', l, me.id).run();
    return rows([['ok']]);
  }
  if (path === 'leave') {                                        // takes everything about this person away
    await db.batch([q('DELETE FROM letters WHERE sender = ? OR recipient = ?', me.id, me.id), q('DELETE FROM keys WHERE person = ?', me.id), q('DELETE FROM invites WHERE person = ?', me.id), q('DELETE FROM people WHERE id = ?', me.id)]);
    return rows([['ok']]);
  }
  return no('Not found', 404);
}

const STYLE = `body{font:18px/1.5 Georgia,serif;max-width:620px;margin:0 auto;padding:24px 18px 60px;color:#111;background:#fff}h1{font-size:28px;margin:0 0 4px}h2{font-size:21px;margin:34px 0 8px}label{display:block;margin:14px 0 4px}input,select,textarea{font:inherit;width:100%;box-sizing:border-box;padding:10px;border:2px solid #111;border-radius:4px;background:#fff;color:#111}textarea{min-height:170px}button{font:inherit;padding:10px 18px;margin:14px 8px 0 0;border:2px solid #111;border-radius:4px;background:#111;color:#fff;cursor:pointer}button.b{background:#fff;color:#111}button:focus-visible,input:focus-visible,select:focus-visible,textarea:focus-visible{outline:3px solid #888;outline-offset:2px}.l{border:2px solid #111;border-radius:4px;padding:14px 16px;margin:14px 0;white-space:pre-wrap;overflow-wrap:anywhere}.n{color:#444;font-size:16px}[hidden]{display:none}code{font-size:20px;letter-spacing:1px}`;
const SHARED = `const $=i=>document.getElementById(i);const un=s=>s.replace(/\\\\(.)/g,(m,c)=>c=='n'?'\\n':c=='t'?'\\t':c);
async function ask(p,o){let r;try{r=await fetch('/api/'+p,{method:'POST',body:new URLSearchParams(o)})}catch(e){return{no:'The mailbox could not be reached.'}}const t=(await r.text()).trim().split('\\n').map(l=>l.split('\\t').map(un));return t[0][0]=='ok'?{ok:t[0].slice(1),rows:t.slice(1)}:{no:t[0][1]||'Something went wrong.'}}`;
const page = (title, body, script) => `<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>${title}</title><style>${STYLE}</style>${body}<script>${SHARED}${script}</script></html>`;

const HOME = page('The mailbox', `<h1>The mailbox</h1><p class="n" id="who">Letters between friends, slowly.</p>
<div id="join"><label for="inv">Your invitation</label><input id="inv" autocapitalize="characters" autocomplete="off" placeholder="ABCD-EFGH-JKLM"><label for="nm">Your name, as your friends will see it</label><input id="nm" maxlength="24"><button id="jb">Come in</button></div>
<div id="in" hidden><h2>For you</h2><div id="got"></div><button id="cb" class="b">Look again</button><button id="bb" class="b">Walk along the beach</button>
<h2>Write</h2><label for="kd">What is it?</label><select id="kd"><option value="letter">A letter</option><option value="capsule">A time capsule</option><option value="bottle">A message in a bottle, to nobody in particular</option></select>
<div id="tw"><label for="to">To</label><select id="to"></select></div><div id="dw"><label for="dy">How long should it take?</label><select id="dy"></select></div>
<label for="bd">Your words</label><textarea id="bd" maxlength="4000"></textarea><button id="sb">Post it</button>
<h2>Leaving</h2><p class="n">Takes away your name, and every letter to or from you that is still waiting.</p><button id="lb" class="b">Leave the circle</button></div><p id="say" role="status"></p>`,
`let T='';try{T=localStorage.getItem('post')||''}catch(e){}const say=s=>$('say').textContent=s||'';
const D={letter:[[0,'It arrives at once'],[1,'One day'],[3,'Three days'],[7,'A week'],[14,'Two weeks']],capsule:[[7,'Open it in a week'],[30,'In a month'],[91,'In three months'],[182,'In half a year'],[365,'In a year'],[1826,'In five years']]};
function kind(){const k=$('kd').value;$('tw').hidden=$('dw').hidden=k=='bottle';if(D[k])$('dy').replaceChildren(...D[k].map(([v,n])=>new Option(n,v)))}
function show(l,k){const d=document.createElement('div');d.className='l';const h=document.createElement('p');h.className='n';h.textContent=(k=='bottle'?'In a bottle':(k=='capsule'?'A capsule from ':'From ')+l[1])+(l[2]>0?', written '+l[2]+' days ago':'');h.style.margin='0 0 8px';const b=document.createElement('button');b.className='b';b.textContent='I have read it: throw it away';b.onclick=async()=>{const r=await ask('done',{token:T,ids:l[0]});r.no?say(r.no):d.remove()};const t=document.createElement('div');t.textContent=l[3];d.append(h,t,b);$('got').append(d)}
async function look(beach){say();$('got').replaceChildren();let n=0,w=0;for(const k of ['letter','capsule','bottle']){const r=await ask('collect',{token:T,kind:k,look:beach&&k=='bottle'?1:0});if(r.no)return say(r.no);r.rows.forEach(l=>{show(l,k);n++});w+=+r.ok[0]}if(!n)$('got').textContent=(beach?'Only seaweed. ':'Nothing today. ')+(w?w+' on the way.':'')}
async function start(){const r=await ask('people',{token:T});if(r.no){$('join').hidden=false;$('in').hidden=true;return say(r.no)}$('join').hidden=true;$('in').hidden=false;$('who').textContent='You are '+r.ok[0]+'.';$('to').replaceChildren(...r.rows.map(p=>new Option(p[1]+(p[2]?' (you)':''),p[0])));kind();look()}
$('kd').onchange=kind;$('cb').onclick=()=>look();$('bb').onclick=()=>look(1);
$('jb').onclick=async()=>{const r=await ask('join',{invite:$('inv').value,name:$('nm').value});if(r.no)return say(r.no);T=r.ok[0];try{localStorage.setItem('post',T)}catch(e){}say();start()};
$('sb').onclick=async()=>{const r=await ask('send',{token:T,kind:$('kd').value,to:$('to').value,days:$('dy').value,body:$('bd').value});if(r.no)return say(r.no);$('bd').value='';say('Posted.')};
let sure=0;$('lb').onclick=async()=>{if(!sure){sure=1;$('lb').textContent='Press again to leave for good';return}const r=await ask('leave',{token:T});if(r.no)return say(r.no);try{localStorage.removeItem('post')}catch(e){}location.reload()};
if(T)start();`);
const OWNER = page('Invitations', `<h1>Invitations</h1><p class="n">One for each person. It works on all of their devices, and an unused one lasts 30 days.</p><label for="k">Owner key</label><input id="k" type="password" autocomplete="off"><label for="c">Circle (people only see others in the same one)</label><input id="c" value="Friends" maxlength="40"><label for="n">How many?</label><input id="n" type="number" min="1" max="10" value="1"><button id="b">Make them</button><div id="o"></div><p id="say" role="status"></p>`,
`$('b').onclick=async()=>{const r=await ask('invite',{key:$('k').value,circle:$('c').value,count:$('n').value});$('say').textContent=r.no||'';if(r.no)return;$('o').replaceChildren(...r.rows.map(x=>{const d=document.createElement('div');d.className='l';const c=document.createElement('code');c.textContent=x[0];const b=document.createElement('button');b.className='b';b.textContent='Save mailbox.txt for the reader';b.onclick=()=>{const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([location.origin+'\\n'+x[0]+'\\n'],{type:'text/plain'}));a.download='mailbox.txt';a.click()};d.append(c,document.createElement('br'),b);return d}))};`);

export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (u.pathname === '/' || u.pathname === '/owner') return new Response(u.pathname === '/' ? HOME : OWNER, { headers: { 'content-type': 'text/html; charset=utf-8', 'x-frame-options': 'DENY', 'referrer-policy': 'no-referrer', 'content-security-policy': "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'; form-action 'none'; base-uri 'none'" } });
    if (!u.pathname.startsWith('/api/')) return no('Not found', 404);
    if (req.method !== 'POST') return no('Use POST', 405);
    if (+(req.headers.get('content-length') || 0) > 40000) return no('Too long', 413);
    try {
      const text = await req.text(); if (text.length > 40000) return no('Too long', 413);
      return await api(u.pathname.slice(5), new URLSearchParams(text), env);
    } catch (e) { console.error(e); return no('The mailbox is having trouble. Try again later.', 500); }
  }
};
