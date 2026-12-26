-- Songbook (MIT): words with chords over them, big enough to read from a music stand. Songs are ChordPro
-- files (.cho, .chopro, .pro, .txt with [G] before the syllable) in AppFiles, or typed here.
local U = require('ui')
local W, H = kit.W, kit.H
local list, set = {}, {}               -- songs; size and key for each
local cur, lines, pages, title, by = nil, {}, {}, '', ''

local SAMPLES = {
  { 'Amazing Grace', '{title: Amazing Grace}\n{artist: John Newton, 1779}\nA[G]mazing [G7]grace, how [C]sweet the [G]sound\nThat saved a wretch like [D]me\nI [G]once was [G7]lost, but [C]now am [G]found\nWas [Em]blind, but [D]now I [G]see\n\n\'Twas [G]grace that [G7]taught my [C]heart to [G]fear\nAnd grace my fears re[D]lieved\nHow [G]precious [G7]did that [C]grace ap[G]pear\nThe [Em]hour I [D]first be[G]lieved' },
  { 'Scarborough Fair', '{title: Scarborough Fair}\n{artist: Traditional}\n[Am]Are you going to [G]Scarborough [Am]Fair?\n[C]Parsley, [Am]sage, rose[D]mary and [Am]thyme\nRe[Am]member [C]me to one who lives [G]there\n[Am]She once [G]was a true love of [Am]mine\n\n[Am]Tell her to make me a [G]cambric [Am]shirt\n[C]Parsley, [Am]sage, rose[D]mary and [Am]thyme\nWith[Am]out any [C]seams or needle[G]work\n[Am]Then she\'ll [G]be a true love of [Am]mine' },
  { 'Auld Lang Syne', '{title: Auld Lang Syne}\n{artist: Robert Burns, 1788}\nShould [G]auld acquaintance [D]be forgot\nAnd [G]never brought to [C]mind?\nShould [G]auld acquaintance [D]be forgot\nAnd [C]auld [D]lang [G]syne?\n\n{comment: Chorus}\nFor [G]auld lang [D]syne, my dear\nFor [G]auld lang [C]syne\nWe\'ll [G]tak a cup o\' [D]kindness yet\nFor [C]auld [D]lang [G]syne' },
}
-- guitar shapes: low E to high e, x is not played
local SHAPES = { C = 'x32010', D = 'xx0232', E = '022100', F = '133211', G = '320003', A = 'x02220', B = 'x24442', Am = 'x02210', Bm = 'x24432', Cm = 'x35543', Dm = 'xx0231', Em = '022000', Fm = '133111', Gm = '355333',
  C7 = 'x32310', D7 = 'xx0212', E7 = '020100', F7 = '131211', G7 = '320001', A7 = 'x02020', B7 = 'x21202', Am7 = 'x02010', Dm7 = 'xx0211', Em7 = '020000', Cmaj7 = 'x32000', Dsus4 = 'xx0233', Asus2 = 'x02200', Cadd9 = 'x32030',
  Bb = 'x13331', Eb = 'x68886', Ab = '466544', ['F#'] = '244322', ['C#'] = 'x46664', ['F#m'] = '244222', ['C#m'] = 'x46654', ['G#m'] = '466444', Bbm = 'x13321', Ebm = 'x68876' }
local SHARP = { 'C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B' }
local PLACE = { C = 0, ['C#'] = 1, Db = 1, D = 2, ['D#'] = 3, Eb = 3, E = 4, F = 5, ['F#'] = 6, Gb = 6, G = 7, ['G#'] = 8, Ab = 8, A = 9, ['A#'] = 10, Bb = 10, B = 11 }
local function move(ch, n)
  if n % 12 == 0 then return ch end
  return (ch:gsub('([A-G][#b]?)([^/]*)', function(root, rest) return PLACE[root] and (SHARP[(PLACE[root] + n) % 12 + 1] .. rest) or nil end))
end
-- any other chord of a common kind: the open E or A shape slid up the neck
local EFORM = { [''] = '022100', m = '022000', ['7'] = '020100', m7 = '020000', maj7 = '021100', sus4 = '022200' }
local AFORM = { [''] = 'x02220', m = 'x02210', ['7'] = 'x02020', m7 = 'x02010', maj7 = 'x02120', sus4 = 'x02230', sus2 = 'x02200' }
local function shape(c)
  c = c:match('^[^/]+') or c
  if SHAPES[c] then return SHAPES[c] end
  local root, kind = c:match('^([A-G][#b]?)(.*)$')
  if not PLACE[root or ''] then return end
  local up, form = (PLACE[root] - 4) % 12, EFORM[kind]
  if up > 6 or not form then up, form = (PLACE[root] - 9) % 12, AFORM[kind] end
  if form then local s = form:gsub('%d', function(d) return tostring(math.min(9, tonumber(d) + up)) end); return s end
end

local function save() local r = {}; for n, s in pairs(set) do r[#r + 1] = { n, s.size, s.key } end; table.sort(r, function(a, b) return a[1] < b[1] end); U.save('songs.txt', r) end
local function scan()
  list = {}
  for _, f in ipairs(U.files({ 'cho', 'chopro', 'pro', 'crd', 'txt' })) do list[#list + 1] = { name = f:gsub('%.%w+$', ''), file = f } end
  for i, s in ipairs(SAMPLES) do list[#list + 1] = { name = s[1], sample = i } end
end
local FONTS = { 'small', 'medium', 'large' }
local LH = { small = 23, medium = 28, large = 35 }
-- one line of the song as rows of pieces: { { chord, text }, ... } folded to the width
local function layout()
  local s = set[cur.name]
  local f = FONTS[s.size]
  local font = kit.font(f)
  lines, title, by = {}, cur.name, ''
  local src = cur.sample and SAMPLES[cur.sample][2] or U.fread(cur.file)
  for l in (src .. '\n'):gmatch('([^\n]*)\n') do
    local k, v = l:match('^%s*{%s*([%a_]+)%s*:?%s*(.-)%s*}%s*$')
    if k then
      k = k:lower()
      if k == 'title' or k == 't' then title = v elseif k == 'artist' or k == 'subtitle' or k == 'st' then by = v
      elseif k == 'comment' or k == 'c' then lines[#lines + 1] = { note = v, h = LH[f] + 6 }
      elseif k:match('^start_of') or k == 'soc' then lines[#lines + 1] = { note = v ~= '' and v or k == 'soc' and 'Chorus' or (k:gsub('start_of_', ''):gsub('^%l', string.upper)), h = LH[f] + 6 } end
    elseif not l:match('^%s*#') then
      if not l:match('%S') then lines[#lines + 1] = { gap = true, h = 16 }
      else
        local bits, any = {}, false                -- a word at a time, each with the chord that falls on it
        local rest = l
        local ch = nil
        while rest ~= '' do
          local a, b = rest:match('^%[([^%]]*)%](.*)$')
          if a then
            if ch then bits[#bits + 1] = { ch, '' } end
            ch, rest, any = move(a, s.key), b, true
          else
            local w, r2 = rest:match('^([^%[ ]* ?)(.*)$')
            if w == '' then w, r2 = rest:sub(1, 1), rest:sub(2) end
            bits[#bits + 1] = { ch, w }; ch, rest = nil, r2
          end
        end
        if ch then bits[#bits + 1] = { ch, '' } end
        local row, x = {}, 0
        local function flush() if #row > 0 then lines[#lines + 1] = { row = row, chords = any, h = LH[f] * (any and 2 or 1) + 4 }; row, x = {}, 0 end end
        for i, b in ipairs(bits) do
          local w = kit.width(font, b[2])
          local cw = b[1] and kit.width(font, b[1]) + 8 or 0
          -- a word cut by a chord stays in one piece
          local need, j = w, i
          while bits[j] and bits[j][2]:sub(-1) ~= ' ' and bits[j + 1] do j = j + 1; need = need + kit.width(font, bits[j][2]) end
          if x > 0 and x + need > W - 40 and (i == 1 or bits[i - 1][2]:sub(-1) == ' ') then flush(); x = 14 end
          row[#row + 1] = { b[1], b[2], x }
          if b[1] and bits[i + 1] and bits[i + 1][1] then w = math.max(w, cw) end
          x = x + w
        end
        flush()
      end
    end
  end
  pages = { { 1 } }
  local y = 0
  for i, l in ipairs(lines) do
    if y + l.h > 610 and y > 0 then
      -- turn the page at the gap before a verse when one is near
      local at = i
      for k = i, math.max(pages[#pages][1] + 3, i - 6), -1 do if lines[k] and lines[k].gap then at = k + 1 break end end
      pages[#pages + 1] = { at }; y = 0
      for k = at, i - 1 do y = y + lines[k].h end
    end
    y = y + l.h
  end
end
local function open(it) cur = it; set[it.name] = set[it.name] or { size = 2, key = 0 }; U.page.song = 1; layout(); pcall(function() ctx.device:keep_awake(2 * 3600000) end); U.go('song') end
local function chords()
  local out, seen = {}, {}
  for _, l in ipairs(lines) do for _, b in ipairs(l.row or {}) do if b[1] and b[1] ~= '' and not seen[b[1]] then seen[b[1]] = true; out[#out + 1] = b[1] end end end
  return out
end

local S = {}
function S.home(gg)
  U.head(gg, 'Songbook', U.n(#list, 'song'))
  local a, b = U.pager(gg, 'home', #list, 9, 676)
  for i = a, b do
    local it, y = list[i], 80 + (i - a) * 65
    U.text(gg, 22, y + 10, U.fit(it.name, W - 140, 'medium'), 'medium')
    if it.sample then U.right(gg, W - 20, y + 14, 'example') end
    gg:line(12, y + 60, W - 12, y + 60); U.hit(0, y, W, 62, function() open(it) end)
  end
  if #list <= 5 then                                             -- a line of music while the book is thin
    local d = U.pen(gg, 0, 460, 1)
    for k = 0, 4 do d.line({ 0, 60 + k * 24, 480, 60 + k * 24 }, 2) end
    for _, q in ipairs({ { 96, 144, 1 }, { 170, 120, 1 }, { 236, 96, 1 }, { 322, 108 }, { 396, 72 } }) do
      gg:polygon({ q[1] - 17, 460 + q[2] + 4, q[1] - 10, 460 + q[2] - 8, q[1] + 6, 460 + q[2] - 13, q[1] + 16, 460 + q[2] - 5, q[1] + 10, 460 + q[2] + 8, q[1] - 6, 460 + q[2] + 13 }, { fill = true })
      if q[1] < 300 then d.fill(q[1] + 12, q[2] - 84, 4, 84) end
    end
    d.poly({ 108, 60, 252, 12, 252, 28, 108, 76 })
    d.fill(334, 34, 4, 74); d.fill(408, -2, 4, 74); d.poly({ 334, 34, 412, -2, 412, 14, 334, 50 })
  end
  U.bar(gg, { { '+ Write one', function()
    U.ask('Name of the song', '', function(n)
      n = U.safe(n)
      U.write(n .. ': put chords like [G]this', '', function(t) if t:match('%S') then if U.fwrite(n .. '.cho', t) then scan() else U.say('Not saved') end end end, 6000)
    end, 40)
  end, { on = true } }, { 'Add files', function() U.say('Your own songs', 'Copy ChordPro files (.cho or .txt) into ' .. U.folder('songbook') .. ' on the card. A chord goes in square brackets just before its syllable.') end } })
end
function S.song(gg)
  local s = set[cur.name]
  local f = FONTS[s.size]
  U.text(gg, 14, 10, U.fit(title, W - 90, 'medium'), 'medium'); U.text(gg, 14, 38, U.fit(by .. (s.key ~= 0 and ((by ~= '' and ' · ' or '') .. 'moved ' .. (s.key > 0 and '+' or '') .. s.key) or ''), W - 40))
  U.pager(gg, 'song', #pages, 1)
  local p = U.page.song
  U.right(gg, W - 14, 12, p .. '/' .. #pages)
  gg:line(14, 64, W - 14, 64, { line_width = 2 })
  local y = 76
  for i = pages[p][1], (pages[p + 1] and pages[p + 1][1] - 1 or #lines) do
    local l = lines[i]
    if l.note then local w = kit.width(kit.font('small'), l.note); gg:rect(18, y + 1, w + 20, 26, { line_width = 2, radius = 13 }); U.text(gg, 28, y + 4, l.note)
    elseif l.row then
      local ty = y + (l.chords and LH[f] - 3 or 0)
      for _, b in ipairs(l.row) do
        if b[1] then U.text(gg, 20 + b[3], y, b[1], f); gg:line(20 + b[3], y + LH[f] - 5, 20 + b[3] + kit.width(kit.font(f), b[1]), y + LH[f] - 5) end
        if b[2] ~= '' then U.text(gg, 20 + b[3], ty, b[2], f) end
      end
    end
    y = y + l.h
  end
  U.hit(0, 66, W // 2, 660, function() U.page.song = math.max(1, p - 1) end); U.hit(W // 2, 66, W // 2, 660, function() U.page.song = math.min(#pages, p + 1) end)
  U.bar(gg, { { 'Back', U.back }, { 'Chords', function() U.go('chords') end, { font = 'small' } }, { 'Key & size', function()
    local function ch(k, v) return function() s[k] = v; save(); layout() end end
    local rows = { { { 'Up a step', ch('key', s.key >= 11 and 0 or s.key + 1) }, { 'Down', ch('key', s.key <= -11 and 0 or s.key - 1) }, { 'As written', ch('key', 0) } },
      { { 'Small', ch('size', 1) }, { 'Medium', ch('size', 2) }, { 'Large', ch('size', 3) } } }
    if cur.file then rows[#rows + 1] = { { 'Change the words', function() kit.close(); local it = cur; U.write(it.name, U.fread(it.file), function(t) U.fwrite(it.file, t); layout() end, 12000) end } } end
    rows[#rows + 1] = { { 'Close', kit.close } }
    kit.show({ title = 'Key and size', rows = rows, cancel = kit.close }) end, { font = 'small' } } })
end
function S.chords(gg)
  U.head(gg, 'Chords', title .. ', for guitar')
  local list = chords()
  if #list == 0 then U.text(gg, 14, 90, 'This song has no chords in it.') end
  local a, b = U.pager(gg, 'chords', #list, 9, 676)
  for i = a, b do
    local c, k = list[i], i - a
    local x, y = 22 + (k % 3) * 152, 84 + (k // 3) * 196
    U.center(gg, x, 130, y, c, 'medium')
    local sh = shape(c)
    if sh then
      local low = 99
      for x in sh:gmatch('%d') do local d = tonumber(x); if d > 0 then low = math.min(low, d) end end
      local base = 1
      for d in sh:gmatch('%d') do if tonumber(d) > 4 then base = low end end
      for n = 0, 5 do gg:line(x + 20 + n * 18, y + 48, x + 20 + n * 18, y + 158) end
      for n = 0, 4 do gg:line(x + 20, y + 48 + n * 27, x + 110, y + 48 + n * 27, { line_width = n == 0 and base == 1 and 5 or 1 }) end
      if base > 1 then U.text(gg, x - 4, y + 52, tostring(base)) end
      for n = 1, 6 do
        local d = sh:sub(n, n)
        local cx = x + 20 + (n - 1) * 18
        if d == 'x' then U.center(gg, cx - 10, 20, y + 27, 'x') elseif d == '0' then gg:circle(cx, y + 38, 5, { line_width = 2 }) else gg:circle(cx, y + 48 + (tonumber(d) - base) * 27 + 14, 8, { fill = true }) end
      end
    else U.center(gg, x, 130, y + 90, 'no shape here') end
  end
  U.bar(gg, { { 'Back', U.back } })
end
U.run(S, { load = function() set = {}; for _, f in ipairs(U.rows('songs.txt')) do set[f[1]] = { size = math.max(1, math.min(3, tonumber(f[2]) or 2)), key = tonumber(f[3]) or 0 } end; scan() end, resume = scan,
  leave = function() pcall(function() ctx.device:keep_awake(0) end) end })
if rawget(_G, '__TEST') then __TEST.api.move = move; __TEST.api.lines = function() return lines end; __TEST.api.pages = function() return pages end end
