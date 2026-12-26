-- Translation Bench (MIT): the original line on top, your own translation underneath, with another wording
-- and a note. texts.txt lists the texts, t<id>.txt holds the lines of one, words.txt the words looked up.
local U = require('ui')
local W, H = kit.W, kit.H
local texts, words = {}, {}           -- { id, title, by, day, pos, n, done } and { word, meaning, count }
local cur, lines = nil, {}            -- lines: { original, mine, other, note }; an empty original is a gap
local top, view, ty = 1, 'both', nil
local MAX = 600
local EXAMPLE = { title = 'Demain, dès l\'aube', by = 'Victor Hugo, 1856, the first two of three stanzas', text = [[
Demain, dès l'aube, à l'heure où blanchit la campagne,
Je partirai. Vois-tu, je sais que tu m'attends.
J'irai par la forêt, j'irai par la montagne.
Je ne puis demeurer loin de toi plus longtemps.

Je marcherai les yeux fixés sur mes pensées,
Sans rien voir au dehors, sans entendre aucun bruit,
Seul, inconnu, le dos courbé, les mains croisées,
Triste, et le jour pour moi sera comme la nuit.]] }

local function more_time() pcall(function() ctx.budget:extend() end) end
local function save_list()
  local r = {}
  for i, t in ipairs(texts) do r[i] = { t.id, t.title, t.by, t.day, t.pos, t.n, t.done } end
  U.save('texts.txt', r)
end
local function file(t) return 't' .. t.id .. '.txt' end
local function save()
  cur.n, cur.done = 0, 0
  for _, l in ipairs(lines) do if l[1] ~= '' then cur.n = cur.n + 1; if l[2] ~= '' then cur.done = cur.done + 1 end end end
  local r = {}
  for i, l in ipairs(lines) do r[i] = { 'L', l[1], l[2], l[3], l[4] } end
  U.save(file(cur), r); save_list()
end
local function save_words() local r = {}; for i, w in ipairs(words) do r[i] = { w[1], w[2], w[3] } end; U.save('words.txt', r) end
local function open_text(t)
  cur, lines, top = t, {}, 1
  for _, f in ipairs(U.rows(file(t))) do lines[#lines + 1] = { f[2] or '', f[3] or '', f[4] or '', f[5] or '' } end
  t.pos = math.max(1, math.min(#lines, t.pos or 1))
  while lines[t.pos] and lines[t.pos][1] == '' and t.pos < #lines do t.pos = t.pos + 1 end
end

------------------------------------------------------------------ taking a text apart

local CP = { [0x80] = 0x20AC, [0x82] = 0x201A, [0x84] = 0x201E, [0x85] = 0x2026, [0x8A] = 0x160, [0x8C] = 0x152, [0x8E] = 0x17D, [0x91] = 0x2019, [0x92] = 0x2019, [0x93] = 0x201C, [0x94] = 0x201D, [0x96] = 0x2013, [0x97] = 0x2014, [0x9A] = 0x161, [0x9C] = 0x153, [0x9E] = 0x17E, [0x9F] = 0x178 }
local function clean(s, was_cut)
  if was_cut then s = kit.drop_last(s) end
  if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return utf8.char(CP[c:byte()] or c:byte()) end) end
  return (s:gsub('\r\n?', '\n'):gsub('\t', ' '))
end
local function split(s)                          -- lines; a long paragraph is cut after its sentences
  local out, over = {}, false
  local function add(l)
    if l == '' and (#out == 0 or out[#out][1] == '') then return end
    if #out >= MAX then over = true else out[#out + 1] = { l, '', '', '' } end
  end
  local k = 0
  for raw in (s .. '\n'):gmatch('([^\n]*)\n') do
    k = k + 1; if k % 40 == 0 then more_time() end
    if over then break end
    local p = raw:gsub('^ +', ''):gsub(' +$', '')
    if #p <= 160 then add(p)
    else
      local part = ''
      for w in p:gmatch('[^ ]+') do
        part = part == '' and w or part .. ' ' .. w
        if (#part > 60 and w:match('[.!?;:]["\')]*$')) or #part > 220 then add(part); part = '' end
      end
      if part ~= '' then add(part) end
    end
  end
  while #out > 0 and out[#out][1] == '' do out[#out] = nil end
  return out, over
end
local function new_text(title, by, body)
  local l, over = split(body)
  if #l == 0 then U.say('There are no lines in it', 'Type or paste a few, one under the other.'); return false end
  local id = 0
  for _, t in ipairs(texts) do id = math.max(id, t.id) end
  cur = { id = id + 1, title = title or U.fit(l[1][1], 300, 'medium'), by = by or '', day = U.today(), pos = 1, n = 0, done = 0 }
  table.insert(texts, 1, cur); lines, top = l, 1; save(); U.go('work')
  return true, over
end

------------------------------------------------------------------ words

local PUNCT = { '«', '»', '“', '”', '„', '‘', '…', '—', '–', '¿', '¡' }
local function bare(w)                           -- the word itself: no marks, no l' or d', small letters
  w = w:gsub('’', "'")
  for _, p in ipairs(PUNCT) do w = w:gsub(p, '') end
  w = w:gsub("^[%p%d]+", ''):gsub("[%p%d]+$", '')
  w = w:lower():gsub('\195([\128-\158])', function(c) return c == '\151' and nil or '\195' .. string.char(c:byte() + 32) end)
  local rest = w:match("'([^']+)$")
  if rest and w ~= "aujourd'hui" and (utf8.len(rest) or 0) >= 3 then w = rest end
  return w
end
local function known(w) for _, k in ipairs(words) do if k[1] == w then return k end end end
local function sort_words() table.sort(words, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end return a[1] < b[1] end) end
local function ask_meaning(w, k)
  U.ask('What does "' .. w .. '" mean?', k and k[2] or '', function(s)
    if s == '' then return end
    if k then k[2] = s else words[#words + 1] = { w, s, 1 } end
    sort_words(); save_words()
  end, 120)
end
local function tap_word(raw)
  local w = bare(raw)
  if w == '' then return end
  local k = known(w)
  if not k then ask_meaning(w); return end
  k[3] = k[3] + 1; sort_words(); save_words()
  kit.show({ title = w .. ': ' .. k[2], lines = { 'Looked up ' .. k[3] .. ' times.' }, rows = { { { 'Change it', function() kit.close(); ask_meaning(w, k) end }, { 'Close', kit.close } } }, cancel = kit.close })
end

------------------------------------------------------------------ typing with the original in sight

local function finish(keep)
  local e = ty; ty = nil
  if not e then return end
  if e.kb then local t = U.try(function() return e.kb:close() end); if type(t) == 'string' then e.text = t end end
  if keep then e.fn((e.text:gsub('^%s+', ''):gsub('%s+$', ''))) end
end
local function type_in(title, above, text, fn)
  ty = { title = title, above = above, text = text, fn = fn }
  local e = ty
  local ok, k = pcall(function()
    return ctx.input:edit({ rect = { x = 12, y = 222, w = W - 24, h = 134 }, text = text, max_chars = 700, multiline = true, enter = 'newline', placeholder = 'Write here',
      on_change = function(_, t) e.text = t; kit.refresh() end,
      on_end = function(_, t) if ty == e then e.kb = nil; e.text = t or e.text; finish(true); if U.cur == 'type' then U.back() end; kit.refresh() end end })
  end)
  if ok and k then e.kb = k; U.go('type') else ty = nil; U.ask(title, text, fn, 700) end
end
function U.leave(s) if s == 'type' then finish(true) end end

------------------------------------------------------------------ screens

local S = {}
local function sheet(gg, x, y, s)                 -- two papers and a pencil
  local d = U.pen(gg, x, y, s)
  d.box(4, 4, 116, 150, 3, 3); for i, w in ipairs({ 84, 70, 90, 62 }) do d.line({ 18, 10 + i * 24, 18 + w, 10 + i * 24 }, 4) end
  d.box(96, 62, 116, 150, 3, 3); for i, w in ipairs({ 78, 88 }) do d.line({ 110, 70 + i * 24, 110 + w, 70 + i * 24 }, 4) end
  d.line({ 110, 142, 118, 136, 126, 146, 134, 137, 142, 145, 148, 141 }, 3)
  d.white({ 150, 143, 154, 126, 208, 72, 221, 85, 167, 139 }, 3); d.poly({ 150, 143, 152, 134, 159, 141 }); d.line({ 199, 81, 212, 94 }, 3)
end
local function add()
  local m = { { 'Type it or paste it', function() U.write('The original', '', function(s) if s:match('%S') then new_text(nil, nil, s) end end, 8000) end },
    { 'From a .txt file', function() U.page.files = 1; U.go('files') end } }
  for _, t in ipairs(texts) do if t.title == EXAMPLE.title then U.menu('A new text', m); return end end
  m[#m + 1] = { 'An example: Victor Hugo', function() new_text(EXAMPLE.title, EXAMPLE.by, EXAMPLE.text) end }
  U.menu('A new text', m)
end
function S.home(gg)
  U.head(gg, 'Translation Bench', #texts == 0 and 'The original on top, yours underneath' or U.n(#texts, 'text') .. ' on the bench')
  if #texts == 0 then U.mid(gg, function(gg)
    sheet(gg, 124, 120, 1.05)
    U.para(gg, 44, 400, W - 88, 'A poem, a song you love, a page of a letter. Take it line by line and find your own words for it. There is no hurry, and there is always another way to say it.', 'medium')
    U.btn(gg, 60, 590, W - 120, 60, 'Try a poem by Victor Hugo', function() new_text(EXAMPLE.title, EXAMPLE.by, EXAMPLE.text) end)
  end) end
  local a, b = U.pager(gg, 'home', #texts, 5, 684)
  for i = a, b do
    local t, y = texts[i], 80 + (i - a) * 118
    gg:rect(12, y, W - 24, 108, { line_width = 2, radius = 10 })
    U.text(gg, 26, y + 12, U.fit(t.title, W - 54, 'medium'), 'medium')
    U.text(gg, 26, y + 42, U.fit(t.by ~= '' and t.by or 'Begun ' .. U.date(t.day, true), W - 54))
    gg:rect(26, y + 76, 270, 14, { line_width = 2, radius = 7 })
    if t.done > 0 then gg:rect(26, y + 76, math.max(14, 270 * t.done // math.max(1, t.n)), 14, { fill = true, radius = 7 }) end
    U.right(gg, W - 28, y + 74, t.done == t.n and 'every line' or t.done .. ' of ' .. U.n(t.n, 'line'))
    U.hit(12, y, W - 24, 108, function() open_text(t); U.go('work') end)
  end
  U.bar(gg, { { '+ A text', add, { on = true } }, { 'Words', function() U.page.words = 1; U.go('words') end } })
end

function S.files(gg)
  local f = U.files({ 'txt' })
  U.head(gg, 'From a .txt file', U.folder('translationbench'))
  if #f == 0 then
    sheet(gg, 150, 110, 0.8)
    U.para(gg, 40, 330, W - 80, 'No .txt files here yet. Connect the reader to a computer, put a plain text file into the folder ' .. U.folder('translationbench') .. ' and come back.', 'medium')
  end
  local a, b = U.pager(gg, 'files', #f, 9, 684)
  for i = a, b do
    local y = 86 + (i - a) * 64
    U.btn(gg, 12, y, W - 24, 56, U.fit(f[i], W - 60, 'medium'), function()
      local s = U.try(function() return ctx.files:read(f[i], 0, 65536) end)
      if type(s) ~= 'string' or s == '' then U.say('This file could not be read', 'Is it a plain text file, and not empty?'); return end
      local cut = #s >= 65536
      U.back()
      local ok, over = new_text(f[i]:gsub('%.[tT][xX][tT]$', ''), nil, clean(s:gsub('^\239\187\191', ''), cut))
      if ok and (cut or over) then U.say('It is a long one', 'The first ' .. #lines .. ' lines are here. Cut the rest into files of its own.') end
    end)
  end
  U.bar(gg, { { 'Back', U.back } })
end

local function step(d)
  local i = cur.pos + d
  while lines[i] and lines[i][1] == '' do i = i + d end
  if lines[i] then cur.pos = i; save_list() end
end
local function next_open()
  for k = 1, #lines do
    local i = (cur.pos + k - 1) % #lines + 1
    if lines[i][1] ~= '' and lines[i][2] == '' and i ~= cur.pos then cur.pos = i; save_list(); return end
  end
end
local function number(i) local n = 0; for k = 1, i do if lines[k][1] ~= '' then n = n + 1 end end return n end
local function original(gg, s, y, bottom, tapping)  -- as large as fits; each word can be tapped
  local f, lh = 'large', 40
  if #kit.wrap(s, f, W - 48) * lh > bottom - y then f, lh = 'medium', 31 end
  if #kit.wrap(s, f, W - 48) * lh > bottom - y then f, lh = 'small', 25 end
  local font = kit.font(f)
  local gap = kit.width(font, 'a a') - kit.width(font, 'aa')
  for _, l in ipairs(kit.wrap(s, f, W - 48)) do
    if y + lh > bottom + 8 then break end
    U.text(gg, 24, y, l, f)
    local x = 24
    if tapping then
      for w in l:gmatch('[^ ]+') do
        local ww = kit.width(font, w)
        if known(bare(w)) then gg:line(x, y + lh - 8, x + ww, y + lh - 8, { line_width = 2 }) end
        U.hit(x - 4, y - 4, ww + 8, lh, function() tap_word(w) end); x = x + ww + gap
      end
    end
    y = y + lh
  end
  return y
end
local function field(gg, k, y, h, label, hint, f)
  local l = lines[cur.pos]
  gg:rect(12, y, W - 24, h, { line_width = k == 2 and 3 or 1, radius = 10 })
  U.text(gg, 26, y + 8, label)
  local rows = math.max(1, (h - 38) // (f == 'medium' and 29 or 24))
  if f == 'medium' and #kit.wrap(l[k], 'medium', W - 52) > rows then f = 'small'; rows = (h - 38) // 24 end
  U.para(gg, 26, y + 34, W - 52, l[k] ~= '' and l[k] or hint, l[k] ~= '' and f or 'small', rows)
  U.hit(12, y, W - 24, h, function() type_in(label, l[1], l[k], function(s) l[k] = s; save() end) end)
end
local PLAIN = 'AAAAAAACEEEEIIIIDNOOOOO*OUUUUYTsaaaaaaaceeeeiiiidnooooo/ouuuuyty'
local function plain(t)                          -- a file name keeps its letters, without the accents
  return U.safe((t:gsub('\195([\128-\191])', function(c) return PLAIN:sub(c:byte() - 127, c:byte() - 127) end):gsub('\197\147', 'oe'):gsub("'", ' ')))
end
local function print_html(only)
  local q = U.svg().q
  local function c(s) return (q(s):gsub('\n', '<br>')) end
  local o, notes = {}, {}
  o[1] = '<!doctype html><meta charset="utf-8"><title>' .. q(cur.title) .. '</title><style>@page{margin:18mm}body{font-family:Georgia,serif;font-size:17px;line-height:1.5;max-width:900px;margin:24px auto;padding:0 16px}h1{font-size:27px;margin:0}p{margin:2px 0 22px}table{width:100%;border-collapse:collapse}td{width:50%;vertical-align:top;padding:3px 18px 3px 0}tr{break-inside:avoid}tr.g td{height:16px}sup{font-size:11px}ol{border-top:1px solid #000;margin-top:28px;padding:12px 0 0 24px;font-size:15px}button{font-size:17px;padding:10px 18px;margin-bottom:20px}@media print{button{display:none}body{margin:0;padding:0;max-width:none}}</style><button onclick="print()">Print</button><h1>'
    .. q(cur.title) .. '</h1><p>' .. q(cur.by) .. '</p><table>'
  for i, l in ipairs(lines) do
    if i % 40 == 0 then more_time() end
    if l[1] == '' then o[#o + 1] = '<tr class="g"><td></td></tr>'
    else
      local m = l[2] ~= '' and c(l[2]) or '...'
      if l[4] ~= '' and not only then notes[#notes + 1] = '<li>' .. c(l[4]) .. '</li>'; m = m .. '<sup>' .. #notes .. '</sup>' end
      o[#o + 1] = '<tr>' .. (only and '' or '<td>' .. c(l[1]) .. '</td>') .. '<td>' .. m .. '</td></tr>'
    end
  end
  o[#o + 1] = '</table>' .. (#notes > 0 and '<ol>' .. table.concat(notes) .. '</ol>' or '')
  local name = plain(cur.title) .. ' ' .. cur.id .. (only and ' mine' or '') .. '.html'
  if U.fwrite(name, table.concat(o)) then U.say('Saved', 'Connect the reader to a computer and open ' .. U.folder('translationbench') .. '/' .. name .. '. That page prints it.')
  else U.say('Not saved', 'The reader did not let the app write the file.') end
end
local function more()
  local l = lines[cur.pos]
  U.menu(U.fit(cur.title, 380, 'medium'), {
    { 'Print both together', function() print_html(false) end }, { 'Print only my translation', function() print_html(true) end },
    { 'Correct the original line', function() U.write('The original', l[1], function(s) s = s:gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''); if s ~= '' then l[1] = s; save() end end, 600) end },
    { 'Add lines at the end', function() U.write('More lines', '', function(s)
      local extra = split(s)
      if #extra == 0 then return end
      if #lines + #extra > MAX then U.say('That is too much for one text', 'Start a new one for the next part.'); return end
      lines[#lines + 1] = s:match('^\n') and { '', '', '', '' } or nil
      for _, e in ipairs(extra) do lines[#lines + 1] = e end
      save()
    end, 8000) end },
    { 'Title', function() U.ask('Title', cur.title, function(s) if s ~= '' then cur.title = s; save_list() end end, 80) end },
    { 'Who wrote it, and when', function() U.ask('Who wrote it, and when?', cur.by, function(s) cur.by = s; save_list() end, 80) end },
    { 'Delete this text', function() U.sure('Delete ' .. U.fit(cur.title, 300, 'medium') .. '?', 'Your translation goes too. This cannot be undone.', 'Delete', function()
      U.remove(file(cur)); for i, t in ipairs(texts) do if t == cur then table.remove(texts, i) break end end
      save_list(); U.home() end) end } })
end
function S.work(gg)
  local l = lines[cur.pos]
  if not l then U.home(); S.home(gg); return end
  local n = number(cur.pos)
  U.text(gg, 14, 12, U.fit(cur.title, 300)); U.right(gg, W - 14, 12, n .. ' of ' .. cur.n)
  gg:line(14, 40, W - 14, 40); if cur.done > 0 then gg:line(14, 40, 14 + (W - 28) * cur.done // cur.n, 40, { line_width = 5 }) end
  local y = original(gg, l[1], 58, 238, true) + 6
  local hits = 0
  local seen = {}
  for w in l[1]:gmatch('[^ ]+') do
    local k = known(bare(w))
    if k and not seen[k[1]] and y + 24 <= 292 then seen[k[1]] = true; hits = hits + 1; U.text(gg, 24, y, U.fit(k[1] .. ': ' .. k[2], W - 48)); y = y + 24 end
  end
  if hits == 0 and #words == 0 then U.text(gg, 24, y, 'Tap a word to note what it means.') end
  field(gg, 2, 298, 142, 'Yours', 'Tap to write your line.', 'medium')
  field(gg, 3, 450, 100, 'Another wording', 'What else could it be?', 'medium')
  if l[2] ~= '' and l[3] ~= '' then gg:rect(W - 126, 426, 106, 48, { fill = true, color = 0 }); U.btn(gg, W - 122, 428, 98, 44, 'Swap', function() l[2], l[3] = l[3], l[2]; save() end, { font = 'small' }) end
  field(gg, 4, 560, 90, 'Note', 'A doubt, a rhyme, a reason.', 'small')
  U.btn(gg, 12, 662, 100, 60, '<', function() step(-1) end, { off = n <= 1 }); U.btn(gg, 120, 662, W - 240, 60, cur.done == cur.n and 'Every line has words' or 'Next empty line', next_open, { off = cur.done == cur.n }); U.btn(gg, W - 112, 662, 100, 60, '>', function() step(1) end, { off = n >= cur.n })
  U.bar(gg, { { 'Back', U.back }, { 'Read', function() top = 1; U.go('read') end }, { 'Words', function() U.page.words = 1; U.go('words') end }, { 'More', more } })
end
function S.type(gg)
  if not ty then U.back(); S[U.cur](gg, U.arg); return end
  U.text(gg, 14, 20, U.fit(ty.title, 230, 'medium'), 'medium')
  U.btn(gg, W - 212, 10, 96, 48, 'Cancel', function() finish(false); U.back() end); U.btn(gg, W - 108, 10, 96, 48, 'Save', function() finish(true); U.back() end, { on = true })
  original(gg, ty.above, 76, 214, false)
end

------------------------------------------------------------------ reading

local TOP, BOTTOM = 72, 722
local function height(l)
  if l[1] == '' then return 20 end
  if view == 'mine' then return l[2] == '' and 34 or #kit.wrap(l[2], 'medium', W - 60) * 29 + 5 end
  return math.max(#kit.wrap(l[1], 'small', 218), l[2] == '' and 1 or #kit.wrap(l[2], 'small', 218)) * 24 + 10
end
local function last_of(i) local h = 0; while lines[i] do h = h + height(lines[i]); if h > BOTTOM - TOP then break end; i = i + 1 end return i - 1 end
local function turn(d)
  if d > 0 then local z = last_of(top); if z < #lines then top = math.max(top + 1, z + 1) end
  else
    local h, i = 0, top - 1
    while i >= 1 do h = h + height(lines[i]); if h > BOTTOM - TOP then break end; i = i - 1 end
    top = math.max(1, math.min(top, i + 1))
  end
end
function S.read(gg)
  U.btn(gg, 12, 10, 224, 48, 'Side by side', function() view = 'both' end, { on = view == 'both' }); U.btn(gg, 244, 10, 224, 48, 'Only mine', function() view = 'mine' end, { on = view == 'mine' })
  local y, z = TOP, math.max(top, last_of(top))
  if view == 'both' then gg:line(W // 2, TOP, W // 2, BOTTOM) end
  for i = top, z do
    local l = lines[i]
    local h = height(l)
    if l[1] ~= '' then
      if view == 'both' then
        U.para(gg, 14, y, 218, l[1], 'small', 26)
        if l[2] ~= '' then U.para(gg, 250, y, 218, l[2], 'small', 26) else gg:line(250, y + 16, 320, y + 16) end
      elseif l[2] ~= '' then U.para(gg, 30, y, W - 60, l[2], 'medium', 22) else gg:line(30, y + 20, 130, y + 20) end
      U.hit(0, y, W, h, function() cur.pos = i; save_list(); U.back() end)
    end
    y = y + h
  end
  U.bar(gg, { { 'Back', U.back }, { '<', function() turn(-1) end, { off = top <= 1 } }, { '>', function() turn(1) end, { off = z >= #lines } } })
end

function S.words(gg)
  U.head(gg, 'Words', #words == 0 and 'The ones you keep looking up' or U.n(#words, 'word') .. ', the most looked up first')
  if #words == 0 then sheet(gg, 150, 120, 0.8); U.para(gg, 44, 340, W - 88, 'Tap a word in an original line and write what it means. From then on it is underlined, with its meaning below the line. It is here too, in every text.', 'medium') end
  local a, b = U.pager(gg, 'words', #words, 9, 684)
  for i = a, b do
    local w, y = words[i], 80 + (i - a) * 66
    U.text(gg, 16, y + 6, U.fit(w[1], 330, 'medium'), 'medium'); U.text(gg, 16, y + 34, U.fit(w[2], W - 32)); if w[3] > 1 then U.right(gg, W - 16, y + 8, w[3] .. ' times') end
    gg:line(12, y + 62, W - 12, y + 62)
    U.hit(0, y, W, 66, function() U.menu(w[1], { { 'Change the meaning', function() ask_meaning(w[1], w) end }, { 'Take it off the list', function() for k, v in ipairs(words) do if v == w then table.remove(words, k) break end end; save_words() end } }) end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ A word', function() U.ask('Word = what it means', '', function(s)
    local w, m = s:match('^%s*(.-)%s*=%s*(.+)$')
    if not w or w == '' then if s ~= '' then U.say('Write both, with = between them', 'Like this: la mer = the sea') end; return end
    local k = known(w); if k then k[2] = m else words[#words + 1] = { w, m, 1 } end
    sort_words(); save_words() end, 160) end } })
end

U.run(S, {
  load = function()
    texts, words = {}, {}
    for _, f in ipairs(U.rows('texts.txt')) do texts[#texts + 1] = { id = tonumber(f[1]) or 0, title = f[2] or '', by = f[3] or '', day = tonumber(f[4]) or 0, pos = tonumber(f[5]) or 1, n = tonumber(f[6]) or 0, done = tonumber(f[7]) or 0 } end
    for _, f in ipairs(U.rows('words.txt')) do words[#words + 1] = { f[1], f[2] or '', tonumber(f[3]) or 1 } end
  end,
  leave = function() if ty then finish(true); if U.cur == 'type' then U.back() end end end,
  turn = function(d) if U.cur == 'work' then step(d); return true elseif U.cur == 'read' then turn(d); return true end end,
})
if rawget(_G, '__TEST') then __TEST.api.lines = function() return lines end; __TEST.api.bare = bare end
