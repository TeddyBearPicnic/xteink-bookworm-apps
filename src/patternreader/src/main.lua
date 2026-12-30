-- Pattern Reader (MIT): knitting and crochet patterns a row at a time, with counters. Patterns are plain
-- .txt files in AppFiles (one row on each line, a line starting with # is a heading), or typed here.
local U = require('ui')
local W, H = kit.W, kit.H
local list, st = {}, {}                -- patterns; what is remembered for each: row, counters
local cur, rows = nil, {}

local SAMPLES = {
  { 'Garter bookmark (knit)', '# You need\nAny thin yarn, needles a size up from the label\n# Cast on\nCast on 9 stitches\n# Body\nRow 1: sl1, k to end\nRow 2: sl1, k to end\nRow 3: sl1, k1, yo, k2tog, k1, k2tog, yo, k2\nRow 4: sl1, k1, p5, k2\nRow 5: sl1, k to end\nRow 6: sl1, k1, p5, k2\nRepeat rows 1 to 6 until it is as long as your book\n# Finish\nRow 1: sl1, k to end\nRow 2: sl1, k to end\nBO loosely, weave in the ends, press it under a book' },
  { 'Little round coaster (crochet)', '# You need\nCotton yarn, a 4 mm hook (US terms)\n# Rounds\nRound 1: magic ring, ch 3, 11 dc in the ring, sl st to the top of ch 3 (12)\nRound 2: ch 3, dc in the same st, 2 dc in each st around, sl st to join (24)\nRound 3: ch 3, 2 dc in the next st, *dc in the next st, 2 dc in the next st*, repeat from * around, sl st to join (36)\nRound 4: ch 1, *sc in the next 2 sts, 2 sc in the next st*, repeat from * around, sl st to join (48)\nRound 5: ch 1, sc in each st around, sl st to join (48)\n# Finish\nFO, weave in the ends, and steam it flat' },
}
-- what short forms stand for (US terms), shown under the row that uses them
local TERMS = { k2tog = 'knit 2 together', p2tog = 'purl 2 together', ssk = 'slip, slip, knit both together', yo = 'yarn over', sl1 = 'slip 1 stitch', sl = 'slip', kfb = 'knit in the front and back', pm = 'place marker', sm = 'slip marker',
  bo = 'bind off', co = 'cast on', rs = 'right side', ws = 'wrong side', m1 = 'make 1', m1l = 'make 1 left', m1r = 'make 1 right', psso = 'pass slipped stitch over', tbl = 'through the back loop', wyif = 'with yarn in front', wyib = 'with yarn in back',
  ch = 'chain', sc = 'single crochet', dc = 'double crochet', hdc = 'half double crochet', tr = 'treble crochet', fo = 'fasten off', inc = 'increase', dec = 'decrease', sts = 'stitches', st = 'stitch', blo = 'back loop only', flo = 'front loop only', sc2tog = 'single crochet 2 together', dc2tog = 'double crochet 2 together' }
local function plain(w)
  local a, n = w:match('^([kp])(%d+)$')
  if a then return (a == 'k' and 'knit ' or 'purl ') .. n end
  return TERMS[w] or (w == 'k' and 'knit') or (w == 'p' and 'purl') or nil
end
local function terms(s)
  local out, seen = {}, {}
  for w in s:lower():gmatch('[%a%d]+') do local t = plain(w); if t and not seen[w] and #out < 7 then seen[w] = true; out[#out + 1] = w .. ' = ' .. t end end
  return table.concat(out, '; ')
end

local function save()
  local r = {}
  for name, s in pairs(st) do r[#r + 1] = { name, s.row, s.a, s.b, s.day or '' } end
  table.sort(r, function(p, q) return p[1] < q[1] end)
  U.save('state.txt', r)
end
local function scan()
  list = {}
  for _, f in ipairs(U.files({ 'txt', 'md' })) do list[#list + 1] = { name = f:gsub('%.%w+$', ''), file = f } end
  for i, s in ipairs(SAMPLES) do list[#list + 1] = { name = s[1], sample = i } end
end
local function open(it)
  cur, rows = it, {}
  local head
  for raw in ((it.sample and SAMPLES[it.sample][2] or U.fread(it.file)) .. '\n'):gmatch('([^\n]*)\n') do
    local l = raw:gsub('^%s+', ''):gsub('%s+$', '')
    if l:match('^#') then head = l:gsub('^#+%s*', '') elseif l ~= '' then rows[#rows + 1] = { l, head } end
  end
  if #rows == 0 then rows[1] = { 'This pattern is empty.' } end
  local s = st[it.name] or { row = 1, a = 0, b = 0 }
  s.row = math.max(1, math.min(#rows, s.row)); s.day = U.today()
  st[it.name] = s
  save()
  pcall(function() ctx.device:keep_awake(4 * 3600000) end)
  U.go('read')
end

local S = {}
function S.home(gg)
  U.head(gg, 'Pattern Reader', 'Knitting and crochet, one row at a time')
  local a, b = U.pager(gg, 'home', #list, 6, 670)
  for i = a, b do
    local it, y = list[i], 80 + (i - a) * 96
    U.chrome = true; gg:rect(12, y, W - 24, 86, { line_width = 2, radius = 10 }); U.chrome = false
    U.text(gg, 28, y + 14, U.fit(it.name, W - 60, 'medium'), 'medium')
    local s = st[it.name]
    U.text(gg, 28, y + 48, (it.sample and 'Example' or 'Yours') .. (s and (', at row ' .. s.row .. (s.day and (', ' .. U.ago(U.today() - s.day)) or '')) or ', not started'))
    U.hit(12, y, W - 24, 86, function() open(it) end)
  end
  if #list <= 3 then                                             -- room for a ball of yarn and what it is becoming
    local d = U.pen(gg, 60, 420, 1)
    d.line({ 214, 236, 330, 10 }, 6); d.line({ 330, 236, 214, 10 }, 6); d.disc(330, 8, 9, 4); d.disc(214, 8, 9, 4)
    d.disc(272, 168, 82, 5)
    for _, o in ipairs({ -34, -12, 10, 32 }) do d.line({ 204, 150 + o, 250, 132 + o * 1.3, 306, 134 + o * 1.3, 342, 156 + o }, 3) end
    d.line({ 232, 238, 180, 252, 150, 244 }, 4)
    d.box(0, 60, 150, 190, 4, 2)
    for r = 0, 8 do local q = {}; for k = 0, 9 do q[#q + 1] = 6 + k * 15.3; q[#q + 1] = 72 + r * 20 + (k % 2) * 9 end; d.line(q, 2) end
    for k = 0, 9 do d.line({ 6 + k * 15, 250, 6 + k * 15, 268 }, 3) end
  end
  U.bar(gg, { { '+ Write one', function()
    U.ask('Name of the pattern', '', function(n)
      n = U.safe(n)
      U.write(n .. ': one row on each line', '', function(t) if t:match('%S') then if U.fwrite(n .. '.txt', t) then scan() else U.say('Not saved') end end end, 6000)
    end, 40)
  end, { on = true } }, { 'Add a file', function() U.say('Your own patterns', 'Copy .txt files into ' .. U.folder('patternreader') .. ' on the card, one row on each line. A line that starts with # is a heading.') end } })
end
local function step(d)
  local s = st[cur.name]
  local n = math.max(1, math.min(#rows, s.row + d))
  if n ~= s.row then s.row = n; save() end
end
function S.read(gg)
  local s = st[cur.name]
  U.text(gg, 14, 12, U.fit(cur.name, W - 120, 'medium'), 'medium')
  U.right(gg, W - 14, 14, s.row .. ' / ' .. #rows)
  gg:rect(14, 44, W - 28, 10, { line_width = 2, radius = 5 })
  local w = math.floor((W - 36) * s.row / #rows); if w > 6 then gg:rect(18, 47, w, 4, { fill = true, radius = 2 }) end
  local r = rows[s.row]
  -- the row before, this one in its frame, and what comes after
  local prev, y = rows[s.row - 1], 66
  if prev then U.para(gg, 24, y, W - 48, U.fit(prev[1], W - 60), 'small', 1) end
  y = 96
  local f = U.para(nil, 0, 0, W - 72, r[1], 'large') <= 230 and 'large' or 'medium'
  local th = U.para(nil, 0, 0, W - 72, r[1], f, 11)
  local ex = terms(r[1])
  local eh = ex ~= '' and (U.para(nil, 0, 0, W - 72, ex, 'small', 3) + 16) or 0
  local h = math.max(170, th + eh + 60)
  gg:rect(12, y, W - 24, h, { line_width = 5, radius = 14 })
  if r[2] then U.text(gg, 36, y + 14, U.fit(r[2], W - 80)) end
  U.para(gg, 36, y + 44, W - 72, r[1], f, 11)
  if ex ~= '' then gg:line(36, y + h - eh - 4, W - 36, y + h - eh - 4); U.para(gg, 36, y + h - eh + 4, W - 72, ex, 'small', 3) end
  y = y + h + 14
  local n = s.row + 1
  while rows[n] and y < 500 do
    local t = (rows[n][2] ~= rows[n - 1][2] and rows[n][2] and (rows[n][2] .. ': ') or '') .. rows[n][1]
    local e = U.para(nil, 0, y, W - 48, t, 'small', 2)
    if e > 520 then break end
    U.para(gg, 24, y, W - 48, t, 'small', 2); y = e + 8; n = n + 1
  end
  if not rows[s.row + 1] then U.center(gg, 0, W, y + 6, 'That was the last row.', 'medium') end
  -- two counters for stitches and repeats
  for i, k in ipairs({ 'a', 'b' }) do
    local x = 12 + (i - 1) * 232
    gg:rect(x, 534, 224, 104, { line_width = 2, radius = 12 })
    U.center(gg, x, 224, 542, k == 'a' and 'Repeats' or 'Stitches'); U.center(gg, x + 60, 104, 584, tostring(s[k]), 'large')
    U.btn(gg, x + 8, 574, 56, 54, '-', function() s[k] = math.max(0, s[k] - 1); save() end); U.btn(gg, x + 160, 574, 56, 54, '+', function() s[k] = s[k] + 1; save() end)
    U.hit(x + 66, 534, 92, 104, function() if s[k] > 0 then U.sure('Back to zero?', nil, 'Yes', function() s[k] = 0; save() end) end end)
  end
  U.btn(gg, 12, 650, 110, 74, '<', function() step(-1) end, { off = s.row == 1 })
  U.btn(gg, 130, 650, W - 142, 74, 'Row done', function() step(1) end, { on = true, off = s.row == #rows })
  U.bar(gg, { { 'Back', U.back }, { 'Go to row', function() U.ask('Which row? 1 to ' .. #rows, '', function(t) local v = tonumber(t); if v then s.row = math.max(1, math.min(#rows, math.floor(v))); save() end end, 6) end },
    { 'More', function()
      local m = { { 'Start again from row 1', function() s.row, s.a, s.b = 1, 0, 0; save() end } }
      if cur.file then
        m[#m + 1] = { 'Change the pattern', function() local it = cur; U.write(it.name, U.fread(it.file), function(t) U.fwrite(it.file, t); U.back(); open(it) end, 12000) end }
        m[#m + 1] = { 'Delete it', function() U.sure('Delete ' .. cur.name .. '?', nil, 'Delete', function() pcall(function() ctx.files:remove(cur.file) end); st[cur.name] = nil; save(); scan(); U.home() end) end }
      end
      U.menu(cur.name, m) end } })
end
U.run(S, {
  load = function()
    st = {}
    for _, f in ipairs(U.rows('state.txt')) do st[f[1]] = { row = tonumber(f[2]) or 1, a = tonumber(f[3]) or 0, b = tonumber(f[4]) or 0, day = tonumber(f[5]) } end
    scan()
  end,
  resume = scan,
  turn = function(d) if U.cur == 'read' then step(d); return true end end,
  leave = function() pcall(function() ctx.device:keep_awake(0) end) end,
})
if rawget(_G, '__TEST') then __TEST.api.st = function() return st end; __TEST.api.terms = terms end
