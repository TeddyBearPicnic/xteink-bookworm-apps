-- Lettering Practice (MIT): four alphabets to trace with a finger, any word to write, and sheets to print.
-- state.txt: the hand, the letter or word, one or three; pad.txt: what was drawn last and over which letter.
local U = require('ui')
local G = require('glyphs')
local W, H = kit.W, kit.H
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt
local HANDS = G.HANDS
local PX, PY, PW, PH = 12, 46, 456, 376                         -- the pad
local st = { hand = 1, what = 'a', three = false, set = 2, word = '' }
local pad, guide = nil, true
local SETS = { {}, {}, {} }
for i = 0, 25 do SETS[1][i + 1] = string.char(65 + i); SETS[2][i + 1] = string.char(97 + i) end
for i = 0, 9 do SETS[3][i + 1] = tostring(i) end

local function save() U.save('state.txt', { { st.hand, st.what, st.three and 1 or 0, st.set, st.word } }) end
local function hand() return HANDS[st.hand] end

------------------------------------------------------------------ letters on a line

local letters = {}                                              -- worked out once for each hand and letter
local function letter(c, h)
  local k = h.id .. c
  if not letters[k] then
    if (letters.n or 0) > 60 then letters = {} end
    local s, w = G.letter(c, h)
    letters[k] = { s = s, w = w }; letters.n = (letters.n or 0) + 1
  end
  return letters[k]
end
local function wide(text, h)
  local w = 0
  for c in text:gmatch('.') do w = w + (c == ' ' and 34 * h.sx or letter(c, h).w) + h.gap end
  return w - h.gap + 100 * h.slant * 0.6
end
-- the strokes of a text on the screen: s = its size, (x, y) = where the base line starts
local function lay(text, h, s, x, y, extra)
  local out = {}
  for c in text:gmatch('.') do
    if c == ' ' then x = x + (34 * h.sx + h.gap) * s
    else
      local l = letter(c, h)
      for n, p in ipairs(l.s) do
        local q = { n = n, many = #l.s }
        for i = 1, #p, 2 do q[i], q[i + 1] = x + p[i] * s, y - p[i + 1] * s end
        out[#out + 1] = q
      end
      x = x + (l.w + h.gap + (extra or 0)) * s
    end
  end
  return out
end
local function nib(h, s) local a = math.rad(h.angle); return h.nib * s / 2 * math.cos(a), -h.nib * s / 2 * math.sin(a) end
local function put(gg, p, dx, dy, lw)
  local q = {}
  for i = 1, #p, 2 do
    q[#q + 1] = floor(p[i] + dx + 0.5); q[#q + 1] = floor(p[i + 1] + dy + 0.5)
    if #q >= 120 and i < #p - 1 then gg:polyline(q, { line_width = lw }); q = { q[#q - 1], q[#q] } end
  end
  if #q >= 4 then gg:polyline(q, { line_width = lw }) else gg:circle(q[1], q[2], max(1, (lw + 1) // 2 + 1), { fill = true }) end
end
-- a written line; for the broad pen: the slanted edge pulled along, as lines side by side
local function many(h, s) return h.nib and max(3, min(9, floor(h.nib * s / 3) + 1)) or 1 end
local function ink(gg, line, h, s, lw)
  local p = line
  if not h.nib then put(gg, p, 0, 0, lw); return end
  local nx, ny = nib(h, s)
  local n = many(h, s)
  if #p == 2 then p = { p[1] - 1, p[2] - 1, p[1] + 1, p[2] + 1 } end
  local w = max(2, min(5, math.ceil(h.nib * s / (n - 1)) + 1))
  for i = 0, n - 1 do local t = -1 + 2 * i / (n - 1); put(gg, p, nx * t, ny * t, w) end
end
-- the line to trace: dashes; for the broad pen the slanted edge, over and over
local function dots(gg, line, h, s, on, off)
  local p = line
  if #p == 2 then ink(gg, p, h, s, 4); return end
  local nx, ny = 0, 0
  if h.nib then nx, ny = nib(h, s) end
  local d, nextd, len = 0, 0, 0
  for i = 1, #p - 3, 2 do len = len + sqrt((p[i + 2] - p[i]) ^ 2 + (p[i + 3] - p[i + 1]) ^ 2) end
  local step = len / max(1, floor(len / (on + off) + 0.5))
  for i = 1, #p - 3, 2 do
    local x, y, x2, y2 = p[i], p[i + 1], p[i + 2], p[i + 3]
    local l = sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2)
    while l > 0 and nextd <= d + l + 0.01 do
      local t = (nextd - d) / l
      local px, py = x + (x2 - x) * t, y + (y2 - y) * t
      if h.nib then gg:line(floor(px - nx + 0.5), floor(py - ny + 0.5), floor(px + nx + 0.5), floor(py + ny + 0.5), { line_width = 1 })
      elseif on <= 3 then gg:circle(floor(px + 0.5), floor(py + 0.5), on, { fill = true })
      else local e = i + 4 > #p and min(on, l * (1 - t)) or min(on, l * (1 - t) + 4); gg:line(floor(px + 0.5), floor(py + 0.5), floor(px + (x2 - x) / l * e + 0.5), floor(py + (y2 - y) / l * e + 0.5), { line_width = 2 }) end
      nextd = nextd + step
    end
    d = d + l
  end
end
local function number(gg, p, h, s, taken)                        -- a little number just before the start of a stroke
  local ux, uy = 0, 1
  if #p > 2 then local k = min(#p - 1, 5); ux, uy = p[k] - p[1], p[k + 1] - p[2]; local l = sqrt(ux * ux + uy * uy); ux, uy = ux / l, uy / l end
  local far = h.nib and 15 + h.nib * s / 2 or 17
  local x, y
  for _, turn in ipairs({ 0, 40, -40, 80, -80, 120, -120 }) do    -- beside another number, not over it
    local a = math.rad(turn)
    local vx, vy = ux * math.cos(a) - uy * math.sin(a), ux * math.sin(a) + uy * math.cos(a)
    x, y = floor(p[1] - vx * far + 0.5), floor(p[2] - vy * far + 0.5)
    local free = y > PY + 11
    for _, t in ipairs(taken) do if (t[1] - x) ^ 2 + (t[2] - y) ^ 2 < 24 ^ 2 then free = false end end
    if free then break end
  end
  taken[#taken + 1] = { x, y }
  gg:circle(x, y, 11, { fill = true, color = 0 }); gg:circle(x, y, 11, { line_width = 1 })
  U.text(gg, x - kit.width(kit.font('small'), tostring(p.n)) // 2, y - 9, tostring(p.n))
end
local function rules(gg, x, w, y, s, h)                          -- base line, top of the small letters, top and tail
  gg:line(x, floor(y), x + w, floor(y), { line_width = 2 })
  local top = floor(y - (h.xh or 60) * s)
  for k = 0, (w - 6) // 14 do gg:line(x + k * 14, top, x + k * 14 + 6, top, { line_width = 1 }) end
  gg:line(x, floor(y - 100 * s), x + w, floor(y - 100 * s), { line_width = 1 }); gg:line(x, floor(y + 38 * s), x + w, floor(y + 38 * s), { line_width = 1 })
end

------------------------------------------------------------------ sheets for the printer

local function sheet(lines, name)                                -- lines: texts; each is a group of rows that get fainter
  local h = hand()
  local g = U.svg()
  local X, WIDE = 50, 900
  local s = 1.05
  for _, t in ipairs(lines) do s = min(s, WIDE / wide(t, h)) end
  local rows = max(#lines * 3, min(12, floor(1190 / (158 * s))))
  rows = rows // #lines * #lines
  local each = rows // #lines
  s = min(s, 1190 / rows / 158)
  local step = 1190 / rows
  g:raw(('<text x="50" y="58" font-size="24">%s</text><text x="950" y="58" font-size="16" text-anchor="end" fill="#666">%s</text>'):format(g.q(h.name), g.q(#lines == 1 and #lines[1] <= 40 and lines[1] or name)))
  local GREY = { '#000', '#444', '#777', '#999', '#b4b4b4', '#c8c8c8', '#d8d8d8' }
  local r = 0
  for _, t in ipairs(lines) do
    for k = 1, each do
      local y = 85 + r * step + 100 * s + (step - 150 * s) / 2
      r = r + 1
      g:raw(('<g fill="none" stroke-width="1"><path stroke="#888" d="M%d %.1fH%d"/><path stroke="#aaa" stroke-dasharray="6 7" d="M%d %.1fH%d"/><path stroke="#ccc" d="M%d %.1fH%dM%d %.1fH%d"/></g>'):format(X, y, X + WIDE, X, y - (h.xh or 60) * s, X + WIDE, X, y - 100 * s, X + WIDE, X, y + 38 * s, X + WIDE))
      local blank = each >= 6 and k > each - 2                    -- the last rows are for you alone
      if not blank then
        local w = wide(t, h) + 44
        local spread = (#lines > 1 or t == '0123456789') and max(0, min(50, (WIDE / s - wide(t, h) - 20) / (#t - 1))) or 0
        local copies = spread > 0 and 1 or max(1, floor((WIDE + 40) / (w * s)))
        local shade = GREY[min(#GREY, each <= 4 and (({ 1, 3, 5, 6 })[k]) or k)]
        for c = 0, copies - 1 do
          for _, line in ipairs(lay(t, h, s, X + c * w * s + 4, y, spread)) do
            local p = line
            if h.nib then
              local nx, ny = nib(h, s)
              if #p == 2 then p = { p[1] - 2, p[2] - 2, p[1] + 2, p[2] + 2, n = p.n } end
              local q = {}
              for i = 1, #p - 3, 2 do q[#q + 1] = ('M%.1f %.1fL%.1f %.1f %.1f %.1f %.1f %.1fz'):format(p[i] - nx, p[i + 1] - ny, p[i] + nx, p[i + 1] + ny, p[i + 2] + nx, p[i + 3] + ny, p[i + 2] - nx, p[i + 3] - ny) end
              g:raw(('<path fill="%s" stroke="%s" stroke-width="1" d="%s"/>'):format(shade, shade, table.concat(q)))
            elseif #p == 2 then g:raw(('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>'):format(p[1], p[2], 4 * s, shade))
            else
              local q = {}
              for i = 1, #p do q[i] = ('%.1f'):format(p[i]) end
              g:raw(('<polyline points="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round"%s/>'):format(table.concat(q, ' '), shade, k == 1 and 5 * s or 4 * s, k == 1 and '' or (' stroke-dasharray="0.1 ' .. ('%.1f'):format(8 * s) .. '"')))
            end
            if k == 1 and c == 0 and p.n and s > 0.45 then g:raw(('<text x="%.1f" y="%.1f" font-size="11" fill="#555">%d</text>'):format(p[1] - 11 - (h.nib and 6 * s or 0), p[2] - 3 + (p.n - 1) * 2, p.n)) end
          end
        end
      end
    end
  end
  g:raw('<text x="50" y="1330" font-size="15" fill="#666">Trace the dark rows, then the faint ones. The numbers show where each stroke starts.</text>')
  U.export('lettering', U.safe(h.name .. ', ' .. name) .. '.html', U.page_html(h.name .. ', ' .. name, g:done(), 1000, 1360))
end
local function print_menu()
  local m = {}
  if st.word ~= '' then m[1] = { 'Print "' .. U.fit(st.word, 240) .. '"', function() sheet({ st.word }, st.word) end } end
  m[#m + 1] = { 'Capitals', function() sheet({ 'ABCDEFGHI', 'JKLMNOPQR', 'STUVWXYZ' }, 'capitals') end }
  m[#m + 1] = { 'Small letters', function() sheet({ 'abcdefghi', 'jklmnopqr', 'stuvwxyz' }, 'small letters') end }
  m[#m + 1] = { 'Numbers', function() sheet({ '0123456789' }, 'numbers') end }
  U.menu('A sheet in ' .. hand().name:lower(), m)
end

------------------------------------------------------------------ screens

local function is_word() return #st.what > 1 or st.what == st.word end
local function key() return hand().id .. '|' .. st.what .. '|' .. (st.three and 3 or 1) end
local function setup()
  pad = U.pad({ x = PX, y = PY, w = PW, h = PH, pen = 4 })
  local r = U.rows('pad.txt')[1]
  if r and r[1] == key() then pad.strokes = U.text_strokes(r[2]) end
  pad.changed = function() U.save('pad.txt', { { key(), U.strokes_text(pad.strokes) } }) end
  pad.key = key()
end
local function open(what) st.what = what; save(); pad = nil end
local function word()
  U.ask('A word to practise', st.word, function(s)
    local bad, out = false, ''
    for _, code in utf8.codes(s) do local c = utf8.char(code); if #c == 1 and G.known(c) then out = out .. c else bad = true end end
    out = out:gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''):sub(1, 14)
    if out == '' then if bad then U.say('Nothing to write with that', 'These alphabets have A to Z, a to z, 0 to 9 and . , ! ? - and the apostrophe.') end return end
    st.word = out; open(out)
    if U.cur ~= 'trace' then U.go('trace') end
    if bad then U.say('A few signs were left out', 'These alphabets have A to Z, a to z, 0 to 9 and . , ! ? - and the apostrophe.') end
  end, 40)
end

local S = {}
function S.home(gg)
  U.head(gg, 'Lettering Practice', 'Four hands to learn, one stroke at a time')
  for i, h in ipairs(HANDS) do
    local y = 78 + (i - 1) * 162
    gg:rect(12, y, W - 24, 152, { line_width = 2, radius = 10 })
    local text = ({ 'Good day', 'Good day', 'GOOD day', 'Good day' })[i]
    local s = min(0.72, 410 / wide(text, h))
    for _, p in ipairs(lay(text, h, s, 28, y + 82)) do ink(gg, p, h, s, 3) end
    U.text(gg, 28, y + 118, h.name, 'medium')
    U.right(gg, W - 26, y + 121, U.fit(h.about, W - 60 - kit.width(kit.font('medium'), h.name)))
    U.hit(12, y, W - 24, 152, function() st.hand = i; save(); U.go('letters') end)
  end
  U.bar(gg, { { 'Type a word', word }, { 'Print a sheet', print_menu } })
end
function S.letters(gg)
  local h = hand()
  U.head(gg, h.name, h.about)
  for i, l in ipairs({ 'ABC', 'abc', '123' }) do U.btn(gg, 12 + (i - 1) * 154, 74, 148, 48, l, function() st.set = i; save() end, { on = st.set == i }) end
  local set = SETS[st.set]
  local cols, ch = st.set == 3 and 3 or 5, st.set == 3 and 145 or 98
  local cw, s = (W - 24) // cols, st.set == 3 and 0.85 or 0.5
  for i, c in ipairs(set) do
    local x, y = 12 + ((i - 1) % cols) * cw, 134 + ((i - 1) // cols) * ch
    gg:rect(x + 2, y, cw - 4, ch - 6, { line_width = 1, radius = 8 })
    local base = y + floor(ch * (st.set == 2 and 0.64 or 0.5) + (st.set == 2 and 0 or 50 * s) - 3)
    for _, p in ipairs(lay(c, h, s, x + (cw - wide(c, h) * s) / 2, base)) do ink(gg, p, h, s, 3) end
    U.hit(x, y, cw, ch, function() st.three = false; open(c); U.go('trace') end)
  end
  U.bar(gg, { { 'Back', U.back }, { 'A word', word }, { 'Print', print_menu } })
end
local function neighbour(d)
  for _, set in ipairs(SETS) do for i, c in ipairs(set) do if c == st.what then local n = set[(i - 1 + d) % #set + 1]; open(n); return end end end
end
function S.trace(gg)
  local h = hand()
  if not pad or pad.key ~= key() then setup() end
  local w = is_word()
  U.text(gg, 14, 12, U.fit(w and st.what or h.name .. ', ' .. (st.what:match('%d') and '' or st.what:match('%u') and 'capital ' or 'small ') .. st.what, W - 28, 'medium'), 'medium')
  local text = st.what
  local s = min(2.25, (PW - 60) / wide(text, h))
  local n = 1
  if not w and st.three then s = min(1.9, (PW - 40 - 80) / (3 * wide(text, h))); n = 3 end
  local parts = { text }
  if w and s < 0.8 and text:find(' ') then                       -- a long one goes on two lines, so that it stays large enough
    local best
    for i in text:gmatch('() ') do
      local a, b = text:sub(1, i - 1), text:sub(i + 1)
      local t = min(2.25, (PW - 60) / max(wide(a, h), wide(b, h)))
      if not best or t > best then best, parts = t, { a, b } end
    end
    s = min(best, 1.15)
  end
  local rows = #parts > 1 and 2 or w and max(1, min(3, floor(PH / (152 * s)))) or st.three and max(1, min(2, floor(PH / (152 * s)))) or 1
  local total = 0                                                -- how long all lines are: that sets how far apart the dashes lie
  for _, t in ipairs(parts) do for _, p in ipairs(lay(t, h, s, 0, 0)) do for i = 1, #p - 3, 2 do total = total + sqrt((p[i + 2] - p[i]) ^ 2 + (p[i + 3] - p[i + 1]) ^ 2) end end end
  total = total / #parts
  local most, wish = h.nib and 340 or 460, h.nib and max(4, min(7, 8 * s)) or max(7, min(14, 14 * s))
  while rows > #parts and total * n * rows / most > wish do rows = rows - 1 end
  local step = max(wish, total * n * rows / most)
  local on = max(4, min(6, step * 0.45))
  local few = #lay(text, h, s, 0, 0) * n * rows / #parts <= 60  -- room for a dot where each stroke starts
  local gap, taken, late = PH / rows, {}, {}
  for r = 0, rows - 1 do
    local y = PY + r * gap + (gap - 138 * s) / 2 + 100 * s + 2
    rules(gg, PX + 6, PW - 12, y, s, h)
    if guide then
      for k = 0, n - 1 do
        local t = parts[r + 1] or text
        local x = n == 1 and PX + (PW - wide(t, h) * s) / 2 or PX + 26 + k * (PW - 40) / 3
        for _, p in ipairs(lay(t, h, s, x, y)) do
          dots(gg, p, h, s, on, (k == 0 and step or step * 1.25) - on)
          if s >= 1.25 and k + r == 0 then late[#late + 1] = p elseif #p > 2 and few then gg:circle(floor(p[1]), floor(p[2]), s < 0.8 and 2 or 3, { fill = true }) end
        end
      end
    end
  end
  for _, p in ipairs(late) do number(gg, p, h, s, taken) end
  local live = type(pad.live) == 'table' and not U.skip and pad.live or nil
  for i = 1, #pad.strokes + (live and 1 or 0) do
    local q, p = pad.strokes[i] or live, {}
    for k = 1, #q, 2 do p[k], p[k + 1] = q[k] + PX, q[k + 1] + PY end
    ink(gg, p, h, s, max(3, min(6, floor(s * 3))))
  end
  pad.show = function(g)
    local p = {}
    for k = 1, #pad.live, 2 do p[k], p[k + 1] = pad.live[k] + PX, pad.live[k + 1] + PY end
    ink(g, p, h, s, max(3, min(6, floor(s * 3))))
  end
  gg:rect(PX - 2, PY - 2, PW + 4, PH + 4, { line_width = 2, radius = 2 })
  U.btn(gg, 12, 434, 108, 48, 'Clear', function() U.pad_clear(pad) end, { font = 'small', off = #pad.strokes == 0 })
  U.btn(gg, 128, 434, 108, 48, 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before })
  U.btn(gg, 244, 434, 108, 48, guide and 'Hide dots' or 'Show dots', function() guide = not guide end, { font = 'small' })
  if w then U.btn(gg, 360, 434, 108, 48, 'New word', word, { font = 'small' })
  else U.btn(gg, 360, 434, 108, 48, st.three and 'One large' or 'In a row', function() st.three = not st.three; save(); pad = nil end, { font = 'small' }) end
  -- how it is made: stroke after stroke, or the whole word
  if w then
    local s2 = min(1.05, (W - 60) / wide(text, h))
    for _, p in ipairs(lay(text, h, s2, (W - wide(text, h) * s2) / 2, 570 + 25 * s2)) do ink(gg, p, h, s2, 4) end
    U.btn(gg, 12, 672, W - 24, 52, 'Hand: ' .. h.name, function() st.hand = st.hand % #HANDS + 1; save(); pad = nil end)
  else
    local l = letter(text, h)
    local k = #l.s
    local cw, s2 = min(114, (W - 24) // k), 0.88
    if wide(text, h) * s2 > cw - 18 then s2 = (cw - 18) / wide(text, h) end
    for i = 1, k do
      local x = floor(W / 2 + (i - 1 - k / 2) * cw)
      gg:rect(x + 3, 496, cw - 6, 146, { line_width = 1, radius = 8 })
      for j, p in ipairs(lay(text, h, s2, x + (cw - wide(text, h) * s2) / 2, 594)) do
        if j < i then dots(gg, p, h, s2, 4, h.nib and 2 or 5)
        elseif j == i then
          ink(gg, p, h, s2, 4)
          if #p > 2 and not h.nib then gg:circle(floor(p[1]), floor(p[2]), 5, { fill = true }) end
        end
      end
      if k > 1 then U.text(gg, x + 10, 500, tostring(i)) end
    end
    U.para(gg, 20, 656, W - 40, h.tip, 'small', 3)
  end
  U.bar(gg, w and { { 'Done', U.back }, { 'Print', print_menu } } or { { 'Done', U.back }, { '<', function() neighbour(-1) end }, { '>', function() neighbour(1) end }, { 'Print', print_menu } })
end

U.run(S, {
  load = function()
    local r = U.rows('state.txt')[1]
    if r then st = { hand = max(1, min(#HANDS, tonumber(r[1]) or 1)), what = r[2] and r[2] ~= '' and r[2] or 'a', three = r[3] == '1', set = max(1, min(3, tonumber(r[4]) or 2)), word = r[5] or '' } end
    pad = nil
  end,
  pointer = function(ev)
    if U.cur ~= 'trace' or not pad then return false end
    local x, y = ev.x or 0, ev.y or 0
    if not pad.live and #pad.strokes >= floor(200 / (hand().nib and 9 or 3)) and x >= PX and x < PX + PW and y >= PY and y < PY + PH then
      if ev.phase == 'up' then U.say('The pad is full of ink', 'Clear it and go round again.') end
      return true
    end
    return U.pad_input(pad, ev)
  end,
  turn = function(d) if U.cur == 'trace' and not is_word() then neighbour(d); return true end end,
})
if rawget(_G, '__TEST') then __TEST.api.G = G; __TEST.api.st = function() return st end; __TEST.api.pad = function() return pad end end
