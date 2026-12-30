
-- One look for every app (MIT): rounded frames, buttons with a lower edge, the chosen tab in white on
-- black, settings with their value on the right, the app's own icon by its title, and a bookworm
-- where a page is empty. It sits between the app and the canvas, so the
-- app's code is unchanged; anything it does not know passes straight through.
do
  local CFG = __SKIN__
  local G, P, live, inner = nil, nil, {}, on_draw
  local want = {}
  __ICON = CFG.title
  local function pic(name, x, y)
    want[name] = true
    if live[name] == nil then
      local ok, im = pcall(function() return ctx.image:decode(ctx.base64:decode(CFG.pics[name])) end)
      live[name] = ok and im or false
    end
    return live[name] and pcall(function() G:image(live[name], x, y) end) or false
  end
  local function drop(all)
    for n, im in pairs(live) do
      if all or not want[n] then if im then pcall(function() im:release() end) end; live[n] = nil end
    end
  end
  P = setmetatable({}, { __index = function(t, k)
    local v = G[k]
    if type(v) ~= 'function' then return v end
    local f = function(_, ...) return G[k](G, ...) end
    rawset(t, k, f)
    return f
  end })
  -- the frames drawn so far, so that a label can be fitted to the button it belongs to
  local boxes, nb = {}, 0
  local nums, nn = {}, 0                             -- the numbers drawn so far: a calendar draws its day first
  local function box_at(x, y)
    for k = nb, math.max(1, nb - 5), -1 do
      local b = boxes[k]
      if x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h then return b end
    end
  end
  local function width(f, s) local ok, w = pcall(function() return f:measure(s) end); return ok and tonumber(w) or nil end
  -- what stands up from the page: a shadow along the lower and the right edge
  local function lift(x, y, w, h, r)
    x, y, w, h, r = math.floor(x), math.floor(y), math.floor(w), math.floor(h), math.max(2, math.floor(r))
    if G.polyline then G:polyline({ x + r, y + h + 1, x + w - r, y + h + 1, x + w, y + h - r // 2, x + w + 1, y + h - r, x + w + 1, y + r }, { line_width = 3 }) end
  end
  local function with(o, k, v) local c = {}; for a, b in pairs(o or {}) do c[a] = b end; c[k] = v; return c end
  rawset(P, 'rect', function(_, x, y, w, h, o)
    if type(w) == 'number' and type(h) == 'number' and not (o and (o.fill or o.radius and not (not CFG.own and (o.line_width or 1) >= 3 and h <= 56 and w <= 240))) and w >= 34 and h >= 26 and w < 476 then
      local lw = o and o.line_width or 1
      local r = o and o.radius or math.floor(math.min(12, h / 4))
      G:rect(x, y, w, h, with(o, 'radius', r))
      if lw <= 2 and h >= 36 and h <= 130 and w >= 40 then lift(x, y, w, h, r) end
      nb = nb + 1
      boxes[nb] = { x = x, y = y, w = w, h = h, r = r, on = CFG.own and lw == 4 and h <= 92 and not (o and o.radius) or not CFG.own and lw >= 3 and h <= 56 and w <= 240 }
      if lw >= 3 and h > 60 and w <= 80 then         -- today in a month: its number in white on black
        for k = nn, 1, -1 do
          local t = nums[k]
          if t.x >= x and t.x < x + w and t.y >= y - 2 and t.y < y + 20 then
            local tw = width(t.o.font, t.s)
            if tw then
              G:rect(math.floor(x) + 4, math.floor(y) + 4, tw + 12, 26, { fill = true, radius = 6 })
              G:text(math.floor(x) + 10, math.floor(y) + 8, t.s, with(t.o, 'color', 0))
            end
            break
          end
        end
      end
      return
    end
    if CFG.own and o and not o.fill and type(h) == 'number' and (o.radius or 0) >= 8 and (o.line_width or 1) <= (h > 130 and 3 or 2) and (h <= 130 or (o.line_width or 1) > 1) and type(w) == 'number' and w >= 60 and w < 470 and h >= 40 then lift(x, y, w, h, o.radius) end
    if o == nil then return G:rect(x, y, w, h) end
    return G:rect(x, y, w, h, o)
  end)
  rawset(P, 'text', function(_, x, y, s, o)
    if CFG.title and s == CFG.title and type(y) == 'number' and y < 30 and x < 30 then
      pic('icon', 12, CFG.own and y - 1 or y - 4)
      x = CFG.own and 60 or 58
    end
    if type(s) ~= 'string' or type(x) ~= 'number' or type(y) ~= 'number' then return G:text(x, y, s, o or {}) end
    for _, e in ipairs(CFG.empty or {}) do
      if s:sub(1, #e[1]) == e[1] then pic(e[2], 120, e[3]) end
    end
    local b = nb > 0 and box_at(x, y)
    local f = o and o.font
    if f and #s <= 2 and s:match('^%d+$') then nn = nn + 1; nums[nn] = { x = x, y = y, s = s, o = o } end
    if b then
      if b.on then                                   -- the chosen one of a few: white on black
        if not b.done then G:rect(b.x, b.y, b.w, b.h, { fill = true, radius = b.r }); if CFG.own and b.h >= 40 then G:rect(math.floor(b.x) + 4, math.floor(b.y) + 4, math.floor(b.w) - 8, math.floor(b.h) - 8, { line_width = 1, color = 0, radius = math.max(2, b.r - 3) }) end; b.done = true end
        o = with(o, 'color', 0)
      end
      if f and not o.align then
        if not CFG.plain then
          local cx, cy = math.floor(b.x + b.w / 2), math.floor(b.y + b.h / 2)
          local c = b.on and 0 or nil
          if s == '<' or s == '>' then
            local d = s == '<' and 5 or -5
            G:polyline({ cx + d, cy - 10, cx - d, cy, cx + d, cy + 10 }, { line_width = 3, color = c }); return
          elseif s == '+' or s == '-' then
            G:line(cx - 8, cy, cx + 8, cy, { line_width = 3, color = c })
            if s == '+' then G:line(cx, cy - 8, cx, cy + 8, { line_width = 3, color = c }) end
            return
          end
          local off = s:match('^%((.+)%)$')              -- a button that does nothing now
          if off and b.h <= 78 then
            local sf = ctx.fonts and ctx.fonts.small or f
            local w = width(sf, off)
            if w then return G:text(math.floor(b.x + (b.w - w) / 2), cy - 9, off, with(o, 'font', sf)) end
          end
          local k, v = s:match('^([^:]+): (.+)$')        -- a setting: its name left, its value right
          if k and b.w >= 300 and b.h <= 80 and k ~= 'Continue' and #k <= 28 and not b.split then
            local wk, wv = width(f, k), width(f, v)
            if wk and wv and wk + wv + 72 < b.w then
              b.split = true
              G:text(math.floor(b.x) + 16, y, k, o)
              return G:text(math.floor(b.x + b.w) - 16 - wv, y, v, o)
            end
          end
        end
        if b.h <= 46 and b.w <= 130 and not b.used and not (CFG.loose and s:find('^[DE]')) then   -- a short label sits in the middle
          local w = width(f, s)
          if w and w < b.w - 4 then x = math.floor(b.x + (b.w - w) / 2) end
        end
        b.used = true
      end
    end
    if o == nil then return G:text(x, y, s) end
    return G:text(x, y, s, o)
  end)
  function __PAINT(lg, fn)                             -- the same look on a picture that the app keeps
    local g, a, b = G, nb, nn
    G, nb, nn = lg, 0, 0
    local ok, e = pcall(fn, P)
    G, nb, nn = g, a, b
    if not ok then error(e, 0) end
  end
  __HELP = CFG.help
  if CFG.hero then
    for k, v in pairs(CFG.hero) do CFG.pics['h' .. k] = v[1] end
    function __HERO(k) local v = CFG.hero[k]; if v then return function(_, y) return pic('h' .. k, v[2], y + v[3]) end end end
  end
  function on_draw(c, gg)
    if not gg then return inner(c, gg) end
    G, want, nb, nn = gg, {}, 0, 0
    local r = inner(c, P)
    drop(false)
    return r
  end
  -- fewer redraws: a finger going down or moving, or a key coming up, changes nothing in most apps
  local input, held = rawget(_G, 'on_input'), false
  if input and not CFG.own then
    function on_input(c, ev)
      local q = false
      if type(ev) == 'table' then
        local ph = ev.phase
        if ev.type == 'pointer' then
          if ph == 'down' then q, held = true, false
          elseif ph == 'move' then q = not CFG.live
          elseif ph == 'hold' then q = held and not CFG.live; held = true end
        elseif ev.type == 'key' then q = ev.key == 'back' and (ph == 'down' or ph == 'press') or ev.key ~= 'back' and (ph == 'up' or ph == 'release') end
      end
      __QUIET = q or nil
      local r = table.pack(pcall(input, c, ev))
      __QUIET = nil
      if not r[1] then error(r[2], 0) end
      return table.unpack(r, 2, r.n)
    end
  end
  local leave = rawget(_G, 'on_leave')
  function on_leave(c) drop(true); if leave then return leave(c) end end
end
