"""The tests of the story apps: App with the package's own files and a clock that can be moved."""
import datetime, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', 'gamekit'))
from uitest import App
PKG = r'''
ctx.package = { open_text = function(self, name, o)
  local f = io.open(DATA .. name, 'rb'); if not f then return nil, 'not_found' end
  return { read_line = function() local l = f:read('l'); if l and #l > o.max_line_bytes then error('line too long in ' .. name) end return l end, close = function() f:close() end } end }
'''
def story(here, before=None, files=None):
    def b(g):
        g.L.globals().DATA = os.path.join(here, 'data', ''); g.L.execute(PKG)
        if before: before(g)
    return App(here, before=b, files=files)
def when(g, y, m, d, hour=22, minute=0):
    s = int((datetime.datetime(y, m, d, hour, minute) - datetime.datetime(1970, 1, 1)).total_seconds())
    g.L.execute(f'NOW = {{ valid = true, year = {y}, month = {m}, day = {d}, hour = {hour}, minute = {minute}, second = 0, local_sec = {s} }}')
def tap(g, s):
    t = g.texts(); g.tap_label(s if s in t else next(x for x in t if x.startswith(s)))
NET = r'''
SERVER, ASKED, OFFLINE = nil, {}, false
ctx.net = { keep_wifi = function() end, request = function(self, o, fn)
  assert(o.method == 'POST' and o.url:match('^https://post%.example/api/')); ASKED[#ASKED + 1] = o.url:match('api/(.+)$') .. '?' .. o.body
  if OFFLINE then return nil, 'offline' end
  fn(ctx, { status = 200, body = SERVER(o.url:match('api/(.+)$'), o.body) }); return { cancel = function() end } end }
ctx.after = function(self, ms, fn) return { cancel = function() end } end
'''
class Post:
    """a stand-in for mailbox/worker.js: the same answers, one friend called Bo"""
    def __init__(self): self.wait, self.n, self.sent = {}, 0, []
    def add(self, kind, name, days, body): self.n += 1; self.wait[f'L{self.n}'] = (kind, name, days, body)
    def __call__(self, path, body):
        import urllib.parse as u
        f = {k: v[0] for k, v in u.parse_qs(body, keep_blank_values=True).items()}; e = lambda s: s.replace('\\', '\\\\').replace('\t', '\\t').replace('\n', '\\n')
        if path == 'join': return 'ok\tKEY\t' + f['name'] + '\tFriends\n' if f['invite'] == 'ABCD-EFGH-JKLM' else 'no\tThat invitation is not known here, or it is too old.\n'
        if f.get('token') != 'KEY': return 'no\tPlease join again: this mailbox does not know you.\n'
        if path == 'people': return 'ok\tAda\nP1\tAda\tme\nP2\tBo\t\n'
        if path == 'send': self.sent.append(f); return 'ok\n'
        if path == 'collect': return 'ok\t1\t4\n' + ''.join(f'{i}\t{n}\t{d}\t{e(b)}\n' for i, (k, n, d, b) in list(self.wait.items())[:5] if k == f['kind'])
        if path == 'done': [self.wait.pop(i, None) for i in f['ids'].split(',')]; return 'ok\n'
        return 'ok\n'
def online(here):
    post = Post()
    def b(g): g.L.execute(NET); g.L.globals().SERVER = post
    g = story(here, before=b, files={'mailbox.txt': 'post.example/\nabcd-efgh-jklm\n'.replace('abcd-efgh-jklm', 'ABCD-EFGH-JKLM')}); g.post = post
    return g
def join(g, button): g.check(); tap(g, button); g.check(); g.type('Ada'); g.tap(100, 440 if False else next(int(v.y) for v in g.draw() if str(v.s).startswith('Your name')) + 40); g.check(); tap(g, 'Join') if False else g.tap(400, 760); g.check(); assert g.api.M.joined()
