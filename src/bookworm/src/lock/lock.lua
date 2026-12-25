-- Bookworm's sleep screen: one session per wake. It takes in the reading done before the reader
-- slept (food and crumbs), saves that itself, and shows whoever is awake tucked into bed,
-- dreaming of your book. Two pictures: the night sky with its dream cloud, and the bed.
local W = 480

local function center(gg, y, s, f)
  local ok, w = pcall(function() return f:measure(s) end)
  gg:text((W - (ok and tonumber(w) or #s * 10)) // 2, y, s, { font = f })
end
local function wrap(s, f, maxw)
  local out, l = {}, ''
  for w in s:gmatch('[^ ]+') do
    local c = l == '' and w or (l .. ' ' .. w)
    local ok, cw = pcall(function() return f:measure(c) end)
    if l ~= '' and (ok and tonumber(cw) or #c * 10) > maxw then out[#out + 1] = l; l = w else l = c end
  end
  out[#out + 1] = l
  return out
end

local function draw(gg)
  local now
  pcall(function() now = ctx.clock:now() end)
  local data = P.read_data(ctx.reader, now)
  if not ctx.state.bw then ctx.state.bw = P.new(data) end
  if not ctx.state.home then ctx.state.home = RM.new(data) end
  local s = ctx.state.bw
  local view = P.update(s, data)
  RM.update(ctx.state.home, data)
  pcall(RM.grant, ctx.state.home, data)
  pcall(function() ctx:save_state() end)
  -- the last postcard instead, when asked for
  local e = EX.load()
  pcall(function() if not e.fresh then EX.update(e, data, s.name, P.species_of(s), P.day_of, ctx.reader) end end)
  local card = ctx.state.home.lockcard and e.cards[#e.cards]
  if card then
    local F = ctx.fonts or {}
    gg:clear(0)
    EX.scene(gg, card.place, 20, 100, 440, card.kind)
    center(gg, 424, 'Greetings from', F.small)
    local place = EX.PLACE[card.place][2]:gsub('^%l', string.upper)
    center(gg, 448, place, F.large or F.medium)
    for i, l in ipairs(wrap(EX.PLACE[card.place][3], F.medium, 400)) do center(gg, 500 + (i - 1) * 32, l, F.medium) end
    center(gg, 640, card.from .. (card.day and (', ' .. P.label(card.day)) or ''), F.medium)
    if view.reading then center(gg, 750, 'read ' .. ((view.today_sec or 0) // 60) .. ' min today, streak ' .. (view.streak or 0), F.small) end
    return
  end
  local V, F, k = L.voice(P.species_of(s)), ctx.fonts or {}, P.species_of(s)
  local b = view.book
  local f = { title = b and L.short(b.title, 34) or nil, page = b and b.page }
  local dream, bed
  if view.hunger == 'hiding' then dream, bed = L.pick(V.HIDE_NOTE, 0, f), 'z_' .. k .. 'h'
  elseif not s.hatched then dream, bed = L.pick(V.DREAM_EGG, 0, f), 'z_' .. k .. '0'
  else
    bed = 'z_' .. k .. (view.stage - 1)
    dream = L.pick(L.known((view.hunger == 'hungry' or view.hunger == 'sulky') and V.DREAM_HUNGRY or V.DREAM, f), (data.today or 0) + (data.hour or 0), f)
  end
  gg:clear(0)
  local m = now and now.month or 6
  X.draw(gg, { { (m == 12 or m <= 2) and 'n_w' or 'n_n', 0, 0 }, { bed, 0, 330 } })
  local rows = wrap(dream, F.medium, 300)
  local n = math.min(4, #rows)
  for i = 1, n do center(gg, 154 - n * 14 + (i - 1) * 28, rows[i], F.medium) end
  center(gg, 732, s.name .. (s.hatched and (', ' .. view.stage_name) or ', an egg'), F.medium)
  if view.reading then center(gg, 764, 'read ' .. ((view.today_sec or 0) // 60) .. ' min today, streak ' .. (view.streak or 0), F.small) end
end

function on_load(c)
  pcall(function() if ctx.lock then ctx.lock:set_interval(3600) end end)
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(draw, gg)
  if not ok then pcall(function() gg:clear(0); gg:text(20, 380, 'Bookworm: ' .. tostring(e):sub(1, 40)) end) end
end
