-- Bookworm 2 for XTOS Licorice (uses tools/gamekit): a pet that lives on your reading, in a room.
-- pet.lua is its life (stages, hunger, character, awards, family), home.lua the room, the crumbs
-- and the wishes, lines.lua what it says, pics.lua the pictures; lockscreen.lua tucks it into bed.

local P = require('pet')
local L = require('lines')
local X = require('pics')
local R = require('home')

local W, H = kit.W, kit.H
local SY = 64                       -- the top of the room's picture (480 x 400)
local BTN_Y, BTN_H = 736, 54

local screen = 'home'
local data, view, now = nil, nil, nil
local line, pose, msg, ERR = '', nil, nil, nil
local wishes = {}
local slot, try = 'hat', nil        -- Decorate: the tab and what is being tried on
local awake_at = nil                -- woken at night: stays up while the app is open

local function st() return ctx.state.bw end
local function home() return ctx.state.home end
local function kind() return P.species_of(st()) end
local function sp() return P.SP[kind()] end
local function voice() return L.voice(kind()) end
local function a(s) return (s:match('^[aeiou]') and 'an ' or 'a ') .. s end
local function save() pcall(function() ctx:save_state() end) end

local function hm(sec)
  sec = math.max(0, sec or 0)
  local h, m = sec // 3600, (sec % 3600) // 60
  if h > 0 then return h .. ' h' .. (m > 0 and (' ' .. m .. ' min') or '') end
  return m .. ' min'
end

------------------------------------------------------------------ what it says

local turn = 0
local function fields()
  local b = view.book
  return { title = b and L.short(b.title, 30) or nil, pct = b and b.percent, page = b and b.page,
           name = st().name, min = (view.today_sec or 0) // 60, trait = view.trait_name }
end
local function say(list, extra)
  turn = turn + 1
  local f = fields()
  for k, v in pairs(extra or {}) do f[k] = v end
  line = L.pick(L.known(list, f), (data.today or 0) + turn, f)
end

local function sleeping()
  local h = now and now.hour or 12
  return st().hatched and not awake_at and (h >= 23 or h < 6)
end

local function choose_line()
  local s, V = st(), voice()
  local ev = s.events[#s.events]
  if ev and not ev.told then
    ev.told = true
    local list = ({ hatched = V.HATCHED, grew = V.GREW, finished = V.FINISHED, moth = V.MOTH, woke = V.WOKE })[ev.kind]
    if ev.kind == 'finished' and ev.taste and V.REVIEW[ev.taste] then list = V.REVIEW[ev.taste] end
    if list then pose = 'pet'; return say(list, { other = ev.kind == 'finished' and L.short(ev.text, 30) or ev.text }) end
  end
  local h = view.hunger
  if h == 'egg' then return say(V.EGG) end
  if h == 'hiding' then return say(V.HIDING) end
  if sleeping() then return say(V.NIGHT) end
  if h ~= 'full' then return say(({ peckish = V.PECKISH, hungry = V.HUNGRY, sulky = V.SULKY })[h] or V.FULL) end
  local k = ((data.today or 0) + (now and now.hour or 0) + turn) % 6
  local hr = now and now.hour or 12
  if k == 0 and hr < 11 then return say(V.MORNING) end
  if k == 0 and hr >= 18 then return say(V.EVENING) end
  if k == 1 and view.taste then return say(V.TASTE[view.taste]) end
  if k == 2 and view.trait then return say(V.TRAIT[view.trait]) end
  if k == 3 and view.stage_key == 'elder' then return say(V.ELDER) end
  if (view.today_sec or 0) < 60 then return say(hr < 11 and V.MORNING or hr >= 18 and V.EVENING or V.TRAIT.curious) end
  say(V.FULL)
end

local function add_msg(s) msg = s end

-- wishes that came true
local function check_wishes()
  local n, all
  n, all, wishes = R.grant(home(), data)
  if n > 0 and st().hatched and view.hunger ~= 'hiding' then
    pose = 'pet'
    say(all and voice().WISHES or voice().WISH)
    if all then add_msg('All three wishes: 20 extra crumbs.') end
  end
end

local function refresh_data()
  now = nil
  pcall(function() now = ctx.clock:now() end)
  data = P.read_data(ctx.reader, now)
  if not ctx.state.bw then ctx.state.bw = P.new(data) end
  if not ctx.state.home then ctx.state.home = R.new(data) end
  view = P.update(st(), data)
  local news = R.update(home(), data)
  pose, msg = nil, nil
  choose_line()
  for _, x in ipairs(news) do
    if x.kind == 'crumbs' then add_msg('You read, so the jar has ' .. x.n .. ' new crumb' .. (x.n == 1 and '' or 's') .. '.')
    elseif x.kind == 'book' then add_msg('A finished book: ' .. x.n .. ' crumbs, and it goes on the shelf.')
    elseif x.kind == 'gift' and st().hatched and view.hunger ~= 'hiding' then
      pose = 'pet'
      line = L.pick({ voice().GIFT }, 0, { other = x.name, title = L.short(x.title or 'that book', 30) })
    end
  end
  if #view.earned > 0 then
    for _, w in ipairs(P.AWARDS) do
      if w.id == view.earned[#view.earned] then add_msg('Award: ' .. w.name .. '. ' .. w.text) end
    end
  end
  check_wishes()
end

------------------------------------------------------------------ drawing

local function center(gg, x, y, w, s, f)
  gg:text(x + (w - kit.width(f, s)) // 2, y, s, { font = f })
end

local function header(gg, title, sub)
  gg:text(14, 8, title, { font = kit.font('large') })
  if sub then gg:text(14, 40, kit.short(sub, 52), { font = kit.font('small') }) end
end

-- the crumb jar, top right
local function jar(gg)
  local f = kit.font('medium')
  local s = tostring(home().crumbs)
  local w = kit.width(f, s)
  gg:text(W - 14 - w, 10, s, { font = f })
  local x = W - 34 - w
  gg:circle(x, 22, 10, { fill = true }); gg:circle(x, 22, 7, { fill = true, color = 0 })
  gg:circle(x - 2, 20, 2, { fill = true }); gg:circle(x + 3, 24, 2, { fill = true })
  center(gg, W - 90, 40, 80, 'crumbs', kit.font('small'))
end

local function current_pose()
  if pose then return pose end
  if sleeping() then return 'sleep' end
  return ({ full = 'idle', peckish = 'idle', hungry = 'hungry', sulky = 'sulky' })[view.hunger] or 'idle'
end

-- the room: pictures side by side, never more than eight
local function room(gg, y)
  local h, s, k = home(), st(), kind()
  local on = {}
  for key, v in pairs(h.on) do on[key] = v end
  if try then on[slot] = try end
  local list = { { R.window(now), 0, y }, { 'l_' .. on.left, 0, y + 172 }, { 'a_' .. on.wall, 138, y }, { 't_' .. on.seat, 138, y + 332 },
                 { 's_' .. R.shelf(h), 350, y }, { 'r_' .. on.right, 350, y + 230 } }
  if not s.hatched then list[#list + 1] = { 'e_' .. k .. math.min(3, s.taps or 0), 138, y + 112 }
  elseif view.hunger == 'hiding' then list[#list + 1] = { 'hide_' .. k, 138, y + 112 }
  else
    local g = k .. (view.stage - 1)
    list[#list + 1] = { 'h_' .. g .. '_' .. on.hat, 138, y + 112 }
    list[#list + 1] = { 'b_' .. g .. '_' .. current_pose(), 138, y + X.split[g] }
  end
  X.missing = false
  X.draw(gg, list)
  gg:line(0, y - 1, W, y - 1); gg:line(0, y + 400, W, y + 400)
  if X.missing then
    gg:rect(40, y + 150, W - 80, 90, { fill = true, color = 0 }); gg:rect(40, y + 150, W - 80, 90, { line_width = 2, radius = 8 })
    for i, l in ipairs(kit.wrap('The pictures are missing. Copy the bw2_ files to XTApps/bookworm/files on the card.', 'small', W - 110)) do
      gg:text(56, y + 160 + (i - 1) * 22, l, { font = kit.font('small') })
    end
  end
end

local function bubble(gg, y, h)
  gg:rect(14, y, W - 28, h, { line_width = 3, radius = 14 })
  gg:polygon({ 240, y - 14, 226, y + 3, 256, y + 3 }, { fill = true, color = 0 })
  gg:line(240, y - 14, 226, y + 1, { line_width = 3 }); gg:line(240, y - 14, 256, y + 1, { line_width = 3 })
  local rows = kit.wrap(line, 'medium', W - 64)
  local n = math.min(2, #rows)
  for i = 1, n do gg:text(32, y + (h - n * 27) // 2 + (i - 1) * 27, rows[i], { font = kit.font('medium') }) end
end

local function bar(gg, x, y, w, h, part)
  gg:rect(x, y, w, h, { line_width = 2, radius = h // 2 })
  local f = math.floor((w - 8) * math.max(0, math.min(1, part)))
  if f >= h - 8 then gg:rect(x + 4, y + 4, f, h - 8, { fill = true, radius = (h - 8) // 2 }) end
end

local function heart(gg, x, y, full)
  local pts = { x, y + 9, x - 9, y, x - 9, y - 5, x - 5, y - 8, x, y - 4, x + 5, y - 8, x + 9, y - 5, x + 9, y }
  if full then gg:polygon(pts, { fill = true }) else gg:polygon(pts, { line_width = 2 }) end
end

local BUTTONS = { 'Treat', 'Decorate', 'Diary', 'Family', 'More' }
local BX = { { 10, 78 }, { 94, 110 }, { 210, 78 }, { 294, 86 }, { 386, 84 } }

local function draw_home(gg)
  local s, small = st(), kit.font('small')
  header(gg, s.name, s.hatched and (a(view.stage_name) .. (view.taste_name and (', ' .. view.taste_name) or '')) or 'an egg, not for long')
  jar(gg)
  room(gg, SY)
  bubble(gg, 482, 68)
  if not view.reading then
    gg:text(14, 562, 'The reader shares no reading statistics, so it cannot eat.', { font = small })
  elseif not s.hatched then
    gg:text(14, 562, 'Tap the egg ' .. (P.HATCH_TAPS - (s.taps or 0)) .. ' more time' .. ((P.HATCH_TAPS - (s.taps or 0)) == 1 and '' or 's') .. ' to hatch it.', { font = small })
  else
    local t = view.can_fly and 'All grown up' or (hm(view.to_next) .. ' of reading until it is ' .. (({ young = 'young', grown = 'grown', elder = 'an elder' })[view.next_name] or 'all grown up'))
    gg:text(14, 560, t, { font = small })
    local full = ({ full = 5, peckish = 3, hungry = 2, sulky = 1, hiding = 0 })[view.hunger] or 3
    for i = 1, 5 do heart(gg, 360 + (i - 1) * 24, 571, i <= full) end
    bar(gg, 14, 586, W - 28, 16, view.can_fly and 1 or 1 - view.to_next / math.max(1, view.span))
  end
  gg:text(14, 612, "Today's wishes", { font = kit.font('medium') })
  local t = 'read ' .. hm(view.today_sec) .. ' today'
  gg:text(W - 14 - kit.width(small, t), 614, t, { font = small })
  for k, w in ipairs(wishes) do
    local y = 640 + (k - 1) * 24
    gg:rect(16, y + 2, 15, 15, { line_width = 2 })
    if w.done then gg:polyline({ 18, y + 9, 23, y + 14, 33, y - 1 }, { line_width = 3 }) end
    gg:text(42, y, w.text, { font = small })
    local p = w.done and 'done' or ('+' .. w.pay)
    gg:text(W - 14 - kit.width(small, p), y, p, { font = small })
  end
  if msg then gg:text(14, 713, kit.short(msg, 56), { font = small }) end
  for k, b in ipairs(BUTTONS) do kit.button(gg, BX[k][1], BTN_Y, BX[k][2], BTN_H, b, { font = 'small' }) end
end

local function back_button(gg) kit.button(gg, 12, BTN_Y, W - 24, BTN_H, 'Back') end

-- Decorate: the room above, tabs, and what can go there
local function tab_rect(k) return 10 + (k - 1) * 93, 474, 88, 42 end
local function cell_rect(k) return 10 + ((k - 1) % 3) * 155, 526 + ((k - 1) // 3) * 51, 149, 46 end
local function draw_decorate(gg)
  header(gg, 'Decorate', try and 'Trying it on. It is only yours once you get it.' or 'Tap something to try it')
  jar(gg)
  room(gg, SY)
  local small, h = kit.font('small'), home()
  for k, s in ipairs(R.SLOTS) do
    local x, y, w, th = tab_rect(k)
    gg:rect(x, y, w, th, { line_width = s.key == slot and 4 or 1, radius = 6 })
    center(gg, x, y + 11, w, s.name, small)
  end
  for k, i in ipairs(R.SLOT[slot].items) do
    local x, y, w, ch = cell_rect(k)
    local shown = (try or h.on[slot]) == i[1]
    gg:rect(x, y, w, ch, { line_width = shown and 4 or 1, radius = 6 })
    center(gg, x, y + 3, w, i[2], small)
    center(gg, x, y + 22, w, h.on[slot] == i[1] and 'in use' or R.owns(h, slot, i[1]) and 'yours' or (i[3] .. ' crumbs'), small)
  end
  if try then
    local i = R.item(slot, try)
    kit.button(gg, 12, BTN_Y, 150, BTN_H, 'Put back')
    kit.button(gg, 172, BTN_Y, W - 184, BTN_H, h.crumbs >= i[3] and ('Get it for ' .. i[3]) or ((i[3] - h.crumbs) .. ' more crumbs'), { line_width = h.crumbs >= i[3] and 4 or 1 })
  else back_button(gg) end
end

local function draw_diary(gg)
  header(gg, 'Diary', 'What you two read, the last two weeks')
  local small, medium = kit.font('small'), kit.font('medium')
  local by, bh, best, total, n = {}, 210, 1800, 0, 0
  for _, r in ipairs(P.diary(data)) do
    by[r.day] = r
    if r.sec > best then best = r.sec end
    total = total + r.sec
    if r.sec > 0 then n = n + 1 end
  end
  local top = 100
  local today = data.today or 0
  gg:line(14, top + bh, W - 14, top + bh, { line_width = 2 })
  for k = 0, 13 do
    local d = today - 13 + k
    local x = 18 + k * 32
    local r = by[d]
    if r and r.sec > 0 then
      local hh = math.max(6, bh * r.sec // best)
      gg:rect(x, top + bh - hh, 24, hh, { fill = true, radius = 4 })
    else gg:circle(x + 12, top + bh - 6, 2, { fill = true }) end
    center(gg, x, top + bh + 6, 24, P.label(d):sub(1, 1), small)
    if k == 13 then gg:rect(x - 2, top + bh + 4, 28, 22, { line_width = 2, radius = 4 }) end
  end
  gg:text(14, 344, hm(total) .. ' in all, on ' .. n .. ' day' .. (n == 1 and '' or 's') .. '. Best day ' .. hm(best > 1800 and best or (by[today] and by[today].sec or 0)) .. '.', { font = small })
  gg:text(14, 366, 'Streak ' .. (view.streak or 0) .. ' day' .. ((view.streak == 1) and '' or 's') .. '. Books finished: ' .. (home().books or 0) .. '.', { font = small })
  gg:text(14, 402, 'Day by day', { font = medium })
  local y = 434
  local rows = 0
  for _, r in ipairs(P.diary(data)) do
    if r.sec > 0 and rows < 9 then
      gg:text(14, y, P.label(r.day), { font = small })
      gg:text(116, y, hm(r.sec), { font = small })
      if r.title then gg:text(216, y, kit.short(r.title, 28), { font = small }) end
      y = y + 32
      rows = rows + 1
      gg:line(14, y - 7, W - 14, y - 7)
    end
  end
  if rows == 0 then gg:text(14, y, 'Nothing yet. Open a book and it starts today.', { font = small }) end
  back_button(gg)
end

local function draw_awards(gg)
  local n = 0
  for _, w in ipairs(P.AWARDS) do if P.has_award(ctx.state, w.id) then n = n + 1 end end
  header(gg, 'Awards', n .. ' of ' .. #P.AWARDS .. ' earned')
  local small = kit.font('small')
  for k, w in ipairs(P.AWARDS) do
    local got = P.has_award(ctx.state, w.id)
    local x, y = 12 + ((k - 1) % 2) * 232, 76 + ((k - 1) // 2) * 92
    gg:rect(x, y, 224, 84, { line_width = got and 3 or 1, radius = 8 })
    gg:circle(x + 24, y + 24, 14, { line_width = got and 3 or 1 })
    if got then
      local pts = {}
      for i = 0, 9 do
        local t, r = i * math.pi / 5, i % 2 == 0 and 9 or 4
        pts[#pts + 1] = math.floor(x + 24 + math.sin(t) * r + 0.5); pts[#pts + 1] = math.floor(y + 24 - math.cos(t) * r + 0.5)
      end
      gg:polygon(pts, { fill = true })
    end
    gg:text(x + 46, y + 6, w.name, { font = small })
    for i, l in ipairs(kit.wrap(w.text, 'small', got and 172 or 172)) do
      if i <= 2 then gg:text(x + 46, y + 28 + (i - 1) * 21, l, { font = small }) end
    end
  end
  back_button(gg)
end

local CARD_W, CARD_H = 146, 270
local function card_rect(k) return 12 + (k - 1) * (CARD_W + 9), 72, CARD_W, CARD_H end
local function draw_family(gg)
  local s, small, medium = st(), kit.font('small'), kit.font('medium')
  header(gg, 'Family', 'One is awake at a time; the others nap')
  local list, brood = {}, P.brood(ctx.state)
  for k, c in ipairs(brood) do
    local x, y = card_rect(k)
    list[k] = { c.state == 'locked' and 'p_locked' or ('p_' .. c.sp.key .. ((c.st and c.st.hatched) and ((c.st.stage or 2) - 1) or 0)), x + 4, y + 34 }
  end
  X.draw(gg, list)
  for k, c in ipairs(brood) do
    local x, y, w, h = card_rect(k)
    gg:rect(x, y, w, h, { line_width = c.state == 'awake' and 4 or 1, radius = 10 })
    center(gg, x, y + 10, w, kit.short(c.st and c.st.name or c.sp.name, 14), small)
    local text = c.state == 'locked' and c.sp.card or c.state == 'awake' and 'awake' or c.state == 'asleep' and 'napping: tap to wake' or 'an egg: tap to bring it in'
    for j, l in ipairs(kit.wrap(text, 'small', w - 14)) do if j <= 3 then center(gg, x, y + 198 + (j - 1) * 21, w, l, small) end end
  end
  local y = 362
  gg:text(14, y, kit.short(s.name .. (s.hatched and (', ' .. a(view.stage_name)) or ', an egg'), 40), { font = medium })
  gg:text(14, y + 30, 'Generation ' .. s.gen .. ', here since ' .. (s.born and P.label(s.born) or 'today') .. '. Fed ' .. hm(view.food) .. '.', { font = small })
  if view.trait_name then gg:text(14, y + 52, 'It thinks you are ' .. view.trait_name .. '.', { font = small }) end
  y = y + 88
  if view.can_fly then
    kit.button(gg, 12, y, W - 24, 48, 'Let ' .. s.name .. ' set off')
    y = y + 64
  end
  gg:text(14, y, 'Those before', { font = medium })
  y = y + 30
  if #s.lineage == 0 then
    for _, l in ipairs(kit.wrap('After ' .. P.COCOON_HOURS .. ' hours of reading, ' .. a(sp().kind) .. ' may set off and leave you an egg. Only if you say so.', 'small', W - 28)) do
      gg:text(14, y, l, { font = small }); y = y + 22
    end
  end
  for i = #s.lineage, math.max(1, #s.lineage - 3), -1 do
    local e = s.lineage[i]
    gg:text(14, y, kit.short(e.name .. ': ' .. e.hours .. ' h, ' .. e.books .. ' books; ' .. sp().left .. (e.left and (' ' .. P.label(e.left)) or ''), 56), { font = small })
    y = y + 26
  end
  kit.button(gg, 12, BTN_Y, 222, BTN_H, 'Awards'); kit.button(gg, 246, BTN_Y, 222, BTN_H, 'Back')
end

local HELP = {
  'Reading feeds it. A minute in any book is a crumb in the jar, and a finished book is 50.',
  'Crumbs buy treats, hats and things for the room. Three wishes a day pay a few more.',
  'It grows with the hours you read together: young at 1, grown at 5, elder at 20.',
  'A day off is fine. After two it gets peckish, later sulky, and after ten it hides in a book until you read or bring a treat.',
  'Some kinds of book bring a free hat after half an hour, such as fantasy or mystery.',
  'Your finished books fill the bookcase, and the window follows the time of day and the winter.',
  'Two hours together bring an ink octopus egg. A finished book brings a shelf dragon egg.',
  'More, then Use as sleep screen, tucks it into bed when the reader sleeps.',
  'Tap things in the room. It only sees reading times and titles, and nothing leaves the reader.',
}
local function draw_help(gg)
  header(gg, 'How it works', nil)
  local small, y = kit.font('small'), 66
  for _, p in ipairs(HELP) do
    for _, l in ipairs(kit.wrap(p, 'small', W - 28)) do gg:text(14, y, l, { font = small }); y = y + 23 end
    y = y + 13
  end
  back_button(gg)
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    gg:clear(0)
    if not view then return end
    if screen ~= 'home' and screen ~= 'decorate' and screen ~= 'family' then X.free() end
    local f = ({ diary = draw_diary, awards = draw_awards, family = draw_family, help = draw_help, decorate = draw_decorate })[screen] or draw_home
    f(gg)
    if kit.modal() then kit.draw_modal(gg) end
    if ERR then gg:text(12, H - 30, kit.short('ERR ' .. ERR, 48), { font = kit.font('small') }) end
  end)
  if not ok then pcall(function() gg:text(8, H - 60, kit.short('draw ERR ' .. tostring(e), 46)) end) end
end

------------------------------------------------------------------ doing things

local function is_lock()
  local ok, v = pcall(function() return ctx.lockscreen:is_default() end)
  return ok and v
end

local function rename()
  pcall(function()
    ctx.input:text({ title = 'Name your ' .. sp().kind, text = st().name, max_bytes = 24 }, function(c, text)
      if text and text:match('%S') then st().name = text:gsub('^%s+', ''):gsub('%s+$', ''); line = 'Hello! I am ' .. st().name .. '.'; pose = 'pet'; save() end
      kit.refresh()
    end)
  end)
end

local function more()
  local lock = is_lock()
  kit.show({ title = 'More', rows = {
    { { 'Rename', function() kit.close(); rename() end } },
    { { lock and 'Stop using as sleep screen' or 'Use as sleep screen', function()
        kit.close()
        if lock then pcall(function() ctx.lockscreen:clear_default() end); add_msg('The sleep screen is back to your own.')
        else pcall(function() ctx.lockscreen:set_default() end) end
      end } },
    { { 'How it works', function() kit.close(); screen = 'help' end } },
    { { 'Close', kit.close } } }, cancel = kit.close })
end

local function give(k)
  local t, h, s = R.TREATS[k], home(), st()
  if h.crumbs < t[2] then add_msg(nil); say(voice().POOR); return end
  h.crumbs = h.crumbs - t[2]
  h.treats = (h.treats or 0) + 1
  s.treat_day = data.today
  if k == 3 then s.feasts = (s.feasts or 0) + 1 end
  awake_at = true
  view = P.update(s, data)
  pose = 'treat'
  add_msg(t[1] .. ': ' .. t[2] .. ' crumbs.')
  say(k == 3 and voice().FEAST or voice().TREAT)
  local keep = pose
  check_wishes()
  pose = keep
  save()
end

local function treat()
  if not st().hatched then add_msg('Hatch the egg first: tap it.'); return end
  local rows = {}
  for k, t in ipairs(R.TREATS) do
    rows[#rows + 1] = { { t[1] .. ': ' .. t[2] .. ' crumbs', function() kit.close(); give(k) end, home().crumbs >= t[2] } }
  end
  rows[#rows + 1] = { { 'Close', kit.close } }
  kit.show({ title = 'A treat for ' .. st().name, rows = rows, cancel = kit.close })
end

local function switch_to(key)
  local old = st().name
  P.switch(ctx.state, key, data)
  view = P.update(st(), data)
  pose = nil
  choose_line()
  add_msg(old .. ' is having a nap.')
  screen = 'home'
  save()
end

local function tap_card(c)
  if c.state == 'awake' then return end
  if c.state == 'locked' then
    kit.show({ title = c.sp.name, lines = { 'Its egg ' .. c.sp.hint .. '.' }, rows = { { { 'Close', kit.close } } }, cancel = kit.close })
    return
  end
  kit.show({ title = c.state == 'asleep' and ('Wake ' .. c.st.name .. '?') or ('Bring in the ' .. c.sp.kind .. ' egg?'),
    lines = { st().name .. ' naps meanwhile. It does not get hungry, and it does not grow.' },
    rows = { { { c.state == 'asleep' and 'Wake' or 'Yes', function() kit.close(); switch_to(c.sp.key) end }, { 'Cancel', kit.close } } }, cancel = kit.close })
end

local function set_off()
  local s = st()
  kit.show({ title = 'Let ' .. s.name .. ' set off?', lines = { 'It ' .. sp().ends .. ' and leaves an egg. This cannot be undone.' },
    rows = { { { 'Yes, goodbye', function()
      kit.close(); s.fly = true; view = P.update(s, data); pose = nil; choose_line(); screen = 'home'; save() end }, { 'Not yet', kit.close } } }, cancel = kit.close })
end

local function pat()
  local s, h = st(), home()
  if not s.hatched then
    s.taps = (s.taps or 0) + 1
    view = P.update(s, data)
    if s.hatched then add_msg('Award: Hatched.'); choose_line(); pose = 'pet' else say(voice().EGG) end
    save()
    return
  end
  if view.hunger == 'hiding' then say(voice().HIDING); return end
  s.pets = (s.pets or 0) + 1
  h.pats = (h.pats or 0) + 1
  add_msg(nil)
  if sleeping() then awake_at = true; pose = 'idle'; say(voice().WOKEN) else pose = 'pet'; say(voice().PET) end
  check_wishes()
end

local function inside(x, y, rx, ry, rw, rh) return x >= rx and x < rx + rw and y >= ry and y < ry + rh end

local function tap_room(x, y)
  local h, V = home(), voice()
  if inside(x, y, 138, 112, 212, 288) then pat(); return end
  if not st().hatched or view.hunger == 'hiding' or sleeping() then return end
  pose, msg = nil, nil
  if inside(x, y, 0, 0, 138, 172) then say(V.WINDOW)
  elseif inside(x, y, 350, 0, 130, 230) then say(V.SHELF)
  else
    local k = x < 138 and h.on.left or x >= 350 and h.on.right or h.on.wall
    if k == 'none' then say(V.EMPTY) else say({ V.THINGS[k] or V.ROOM[1] }) end
  end
end

local function tap_decorate(x, y)
  local h = home()
  for k, s in ipairs(R.SLOTS) do
    if inside(x, y, tab_rect(k)) then slot, try = s.key, nil; return end
  end
  for k, i in ipairs(R.SLOT[slot].items) do
    if inside(x, y, cell_rect(k)) then
      if R.owns(h, slot, i[1]) then
        if h.on[slot] ~= i[1] then R.put(h, slot, i[1]); say(slot == 'hat' and voice().WEAR or voice().ROOM); check_wishes(); save() end
        try = nil
      else try = i[1] end
      return
    end
  end
  if y >= BTN_Y then
    if not try then screen = 'home'
    elseif x < 167 then try = nil
    elseif R.buy(h, slot, try) then
      try, pose = nil, 'pet'
      say(slot == 'hat' and voice().WEAR or voice().ROOM)
      check_wishes(); save()
    end
  end
end

local function tap(x, y)
  if kit.tap_modal(x, y) then return end
  if screen == 'decorate' then tap_decorate(x, y); return end
  if screen == 'family' then
    for k, c in ipairs(P.brood(ctx.state)) do
      if inside(x, y, card_rect(k)) then tap_card(c); return end
    end
    if view.can_fly and inside(x, y, 12, 450, W - 24, 48) then set_off(); return end
    if y >= BTN_Y then screen = x < 240 and 'awards' or 'home' end
    return
  end
  if screen ~= 'home' then
    if y >= BTN_Y then screen = screen == 'awards' and 'family' or 'home' end
    return
  end
  if inside(x, y, 0, SY, W, 400) then tap_room(x, y - SY); return end
  if y >= BTN_Y - 6 then
    for k = 1, 5 do
      if x >= BX[k][1] and x < BX[k][1] + BX[k][2] then
        if k == 1 then treat() elseif k == 5 then more()
        else screen = ({ [2] = 'decorate', [3] = 'diary', [4] = 'family' })[k]; try = nil; pose = nil end
        return
      end
    end
  end
end

-- Back closes a box, takes off what is being tried, or goes back; on the home screen it is left
-- to the host, which asks whether to leave the app (only a `true` keeps it)
function on_input(c, ev)
  ERR = nil
  local handled = true
  local ok, e = pcall(function()
    if type(ev) ~= 'table' then return end
    if ev.type == 'pointer' and ev.phase == 'up' then tap(ev.x or 0, ev.y or 0)
    elseif ev.type == 'key' and ev.key == 'back' then
      if ev.phase ~= 'up' and ev.phase ~= nil then return end
      if kit.modal() then if kit.modal().cancel then kit.modal().cancel() end
      elseif try then try = nil
      elseif screen == 'awards' then screen = 'family'
      elseif screen ~= 'home' then screen = 'home'
      else handled = false end
    else handled = ev.type == 'pointer' end
  end)
  if not ok then ERR = tostring(e) end
  kit.refresh()
  return handled
end

function on_load(c)
  local ok, e = pcall(refresh_data)
  if not ok then ERR = tostring(e) end
end

-- back from the sleep screen or another app: the reading may have moved on
function on_resume(c)
  awake_at = nil
  local ok, e = pcall(refresh_data)
  if not ok then ERR = tostring(e) end
  kit.refresh()
end

function on_leave(c) X.free() end

if rawget(_G, '__TEST') then
  __TEST.api = { P = P, L = L, R = R, X = X, go = function(s) screen = s end, msg = function() return msg end, state = function() return ctx.state.bw end,
                 home = function() return ctx.state.home end, view = function() return view end, line = function() return line end,
                 pose = function() return current_pose() end, screen = function() return screen end, refresh = refresh_data }
end
