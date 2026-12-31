-- Notes for XTOS Licorice, API 2.9. Freehand drawing, typed text and QR codes on up to 8 pages, kept in
-- ctx.storage; the chosen page becomes the lock screen (lockscreen.lua draws it with a clock).
--
-- Toolbar: Tool (shows the current one; opens Draw / Line / Box / Circle / Erase / Text S / Text M / Text L / QR code)
-- | Undo | Page | Lock | Clear
-- QR code: tap where it goes and type a link, a phone number, a contact card or Wi-Fi details.
-- Erase cuts strokes where the finger passes (the rest stays) and removes text and QR codes it
-- touches; Undo after an erase brings back what it took.
-- Pointer phases down/move/up give the strokes; each stroke is one g:polyline per 60-point chunk.
-- Every ctx.* function is a method on this API: call them colon-style.

local W, H, TOP = 480, 800, 56
local NPAGES, MAXPTS = 8, 60
local MIN_STEP = 3
local ERASE_R = 14        -- eraser radius in px

local G, ERR = nil, nil
local page = 1
local items = {}          -- current page: {k='s', pts={x1,y1,...}} | {k='t', x=,y=,f=,text=} | {k='q', x=,y=,text=}
local cur = nil           -- stroke being drawn
local tool = 'draw'
local fsize = 2           -- 1 small 2 medium 3 large
local pen = 1             -- 1 thin 2 medium 3 thick 4 extra thick
local shape = nil         -- 'line' | 'box' | 'circle'; nil: freehand
local FNAMES = { 'small', 'medium', 'large' }
local SIZE_TAG = { 'S', 'M', 'L', 'XL' }
local status = ''
local erase_snap = nil    -- the items before the erase gesture in progress changed anything
local erase_undo = {}     -- { {before = list, after = list, n = count} }, newest last
local eraser_at = nil     -- {x, y} while erasing, to show the eraser

local function short(s, n) s = tostring(s); if #s > n then return s:sub(1, n - 1) .. '~' end return s end
local function note(s) status = tostring(s) end

------------------------------------------------------------------ storage

local function page_name(p) return 'page' .. p .. '.txt' end

local function serialize(list)
  local out = {}
  for _, it in ipairs(list) do
    if it.k == 's' then
      local parts = {}
      for i = 1, #it.pts - 1, 2 do parts[#parts + 1] = it.pts[i] .. ',' .. it.pts[i + 1] end
      out[#out + 1] = 'S' .. ((it.w or 1) > 1 and tostring(it.w) or '') .. ' ' .. table.concat(parts, ' ')
    elseif it.k == 't' then
      local clean = it.text:gsub('[\r\n]', ' ')
      out[#out + 1] = 'T ' .. it.x .. ' ' .. it.y .. ' ' .. it.f .. ' ' .. clean
    elseif it.k == 'q' then
      local clean = it.text:gsub('[\r\n]', ' ')
      out[#out + 1] = 'Q ' .. it.x .. ' ' .. it.y .. ' ' .. clean
    end
  end
  return table.concat(out, '\n')
end

local function parse(s)
  local list = {}
  for line in (s .. '\n'):gmatch('([^\n]*)\n') do
    local kind = line:sub(1, 1)
    if kind == 'S' then
      local pts = {}
      for x, y in line:gmatch('(%-?%d+),(%-?%d+)') do pts[#pts + 1] = tonumber(x); pts[#pts + 1] = tonumber(y) end
      -- "S2 ..." / "S3 ...": pen 2 or 3; plain "S ..." (older pages too) is the thin pen
      local w = tonumber(line:match('^S(%d) ')) or 1
      if #pts >= 2 then list[#list + 1] = { k = 's', pts = pts, w = math.max(1, math.min(4, w)) } end
    elseif kind == 'T' then
      local x, y, f, text = line:match('^T (%-?%d+) (%-?%d+) (%d) (.*)$')
      if x then list[#list + 1] = { k = 't', x = tonumber(x), y = tonumber(y), f = tonumber(f), text = text } end
    elseif kind == 'Q' then
      local x, y, text = line:match('^Q (%-?%d+) (%-?%d+) (.+)$')
      if x then list[#list + 1] = { k = 'q', x = tonumber(x), y = tonumber(y), text = text } end
    end
  end
  return list
end

local function save_page()
  local ok, err = pcall(function() return ctx.storage:write(page_name(page), serialize(items)) end)
  if not ok then note('save ! ' .. short(err, 30)) end
end

local qr_release_all

local function load_page(p)
  if qr_release_all then qr_release_all() end
  page = p
  items = {}
  erase_undo, erase_snap = {}, nil
  local ok, data = pcall(function() return ctx.storage:read(page_name(p)) end)
  if ok and type(data) == 'string' then items = parse(data) end
  pcall(function() ctx.state = ctx.state or {}; ctx.state.page = p end)
end

------------------------------------------------------------------ drawing

-- QR codes: the host makes the image (ctx.qr:encode, API 2.1) with its white margin; a session
-- holds at most 8 such images, so they are kept per text and let go when the page changes. In
-- dark mode the host inverts the frame, code included: phone cameras read an inverted code too
-- (detecting dark mode needs API 2.12, more than this app asks for).
local QR_SIZE = 180
local qr_cache, qr_count = {}, 0

function qr_release_all()
  for _, img in pairs(qr_cache) do
    if img ~= false then pcall(function() img:release() end) end
  end
  qr_cache, qr_count = {}, 0
end

local function qr_image(text)
  local img = qr_cache[text]
  if img ~= nil then return img or nil end
  if qr_count >= 6 then qr_release_all() end
  local ok, res = pcall(function() return ctx.qr:encode(text, { size = QR_SIZE }) end)
  img = (ok and res) or false
  qr_cache[text] = img
  if img then qr_count = qr_count + 1 end
  return img or nil
end

local function draw_qr(gg, it, fonts)
  local img = qr_image(it.text)
  if img then
    gg:image(img, it.x, it.y)
  else
    -- no QR from the host, or the text is too long for one
    gg:rect(it.x, it.y, QR_SIZE, QR_SIZE)
    -- xtapp-ignore: font-small
    gg:text(it.x + 10, it.y + QR_SIZE // 2 - 10, 'QR: ' .. it.text:sub(1, 12), { font = fonts and fonts.small })
  end
end

-- pens: thin, medium, thick and extra thick
local PEN_W = { 1, 3, 5, 9 }

local function draw_stroke(gg, pts, w)
  local n = #pts
  w = PEN_W[w or 1] or 1
  if n == 2 then gg:circle(pts[1], pts[2], math.max(1, (w + 1) // 2), { fill = true }); return end
  -- g:polyline takes a flat {x1, y1, x2, y2, ...} list; chunk long strokes to stay under its
  -- point limit, repeating the joint so the pieces connect
  local i = 1
  while i < n - 1 do
    local j = math.min(n, i + MAXPTS * 2 - 1)
    local chunk = {}
    for k = i, j do chunk[#chunk + 1] = pts[k] end
    gg:polyline(chunk, { line_width = w })
    i = j - 1
  end
end

local function draw_items(gg, list, fonts)
  for _, it in ipairs(list) do
    if it.k == 's' then draw_stroke(gg, it.pts, it.w)
    elseif it.k == 't' then
      local f = fonts and fonts[FNAMES[it.f] or 'medium']
      if f then gg:text(it.x, it.y, it.text, { font = f }) else gg:text(it.x, it.y, it.text) end
    elseif it.k == 'q' then draw_qr(gg, it, fonts)
    end
  end
end

local BTNS = { 'Tool', 'Undo', 'Page', 'Lock', 'Clear' }
local BW = 93

-- the Tool button opens this list under the toolbar: { label, tool, text size }
local TOOLS = { { 'Draw S', 'draw', 1 }, { 'Draw M', 'draw', 2 }, { 'Draw L', 'draw', 3 }, { 'Draw XL', 'draw', 4 },
                { 'Line', 'draw', nil, 'line' }, { 'Box', 'draw', nil, 'box' }, { 'Circle', 'draw', nil, 'circle' }, { 'Erase', 'erase' },
                { 'Text S', 'text', 1 }, { 'Text M', 'text', 2 }, { 'Text L', 'text', 3 }, { 'QR code', 'qr' } }
local tool_menu = false
local MENU_X, MENU_Y, MENU_W, MENU_ROW = 4, TOP + 16, 220, 58
local function tool_label()
  if tool == 'erase' then return 'Erase' elseif tool == 'qr' then return 'QR code'
  elseif tool == 'text' then return 'Text ' .. SIZE_TAG[fsize] end
  if shape then return ({ line = 'Line ', box = 'Box ', circle = 'Circle ' })[shape] .. SIZE_TAG[pen] end
  return 'Draw ' .. SIZE_TAG[pen]
end
local function tool_is(t)
  if t[2] ~= tool then return false end
  if tool == 'text' then return t[3] == fsize elseif tool == 'draw' then return t[4] == shape and (t[4] ~= nil or t[3] == pen) end
  return true
end

-- An in-app question (the firmware's dialog:confirm is not reliable on this host): a box with a
-- title, a few lines and buttons; { title, lines = {..}, buttons = { {label, fn}, .. } }.
local modal = nil
local MODAL_X, MODAL_Y, MODAL_W = 30, 180, W - 60
local MODAL_BTN_H = 52

local function modal_buttons()
  local m = modal
  local y = MODAL_Y + 60 + #m.lines * 26 + 10
  local out = {}
  for i, b in ipairs(m.buttons) do
    out[i] = { x = MODAL_X + 20, y = y + (i - 1) * (MODAL_BTN_H + 10), w = MODAL_W - 40, h = MODAL_BTN_H, label = b[1], fn = b[2] }
  end
  return out, y + #m.buttons * (MODAL_BTN_H + 10) + 10 - MODAL_Y
end

local function draw_modal(gg, F)
  local btns, h = modal_buttons()
  gg:rect(MODAL_X, MODAL_Y, MODAL_W, h)
  gg:rect(MODAL_X + 3, MODAL_Y + 3, MODAL_W - 6, h - 6)
  gg:text(MODAL_X + 20, MODAL_Y + 18, modal.title, { font = F and F.large })
  for i, line in ipairs(modal.lines) do
    -- xtapp-ignore: font-small
    gg:text(MODAL_X + 20, MODAL_Y + 60 + (i - 1) * 26, line, { font = F and F.small })
  end
  for _, b in ipairs(btns) do
    gg:rect(b.x, b.y, b.w, b.h)
    gg:text(b.x + 16, b.y + 14, b.label, { font = F and F.medium })
  end
end

local function draw_tool_menu(gg, F)
  gg:rect(MENU_X, MENU_Y, MENU_W, #TOOLS * MENU_ROW + 8)
  for i, t in ipairs(TOOLS) do
    local y = MENU_Y + 4 + (i - 1) * MENU_ROW
    gg:rect(MENU_X + 4, y, MENU_W - 8, MENU_ROW - 6)
    if tool_is(t) then gg:rect(MENU_X + 7, y + 3, MENU_W - 14, MENU_ROW - 12) end   -- the current one
    gg:text(MENU_X + 20, y + 14, t[1], { font = F and F.medium })
  end
end

-- leave out the points that lie within tol of the line between their neighbours
local function simplify(p, tol)
  local n = #p // 2
  if n < 3 then return p end
  local keep, todo = { [1] = true, [n] = true }, { 1, n }
  while #todo > 0 do
    local b, a = table.remove(todo), table.remove(todo)
    local ax, ay = p[a * 2 - 1], p[a * 2]
    local dx, dy = p[b * 2 - 1] - ax, p[b * 2] - ay
    local l = dx * dx + dy * dy
    local far, at = tol * tol, nil
    for i = a + 1, b - 1 do
      local ux, uy = p[i * 2 - 1] - ax, p[i * 2] - ay
      local t = l > 0 and math.max(0, math.min(1, (ux * dx + uy * dy) / l)) or 0
      ux, uy = ux - t * dx, uy - t * dy
      local d = ux * ux + uy * uy
      if d > far then far, at = d, i end
    end
    if at then keep[at] = true; todo[#todo + 1] = a; todo[#todo + 1] = at; todo[#todo + 1] = at; todo[#todo + 1] = b end
  end
  local o = {  }
  for i = 1, n do if keep[i] then o[#o + 1] = p[i * 2 - 1]; o[#o + 1] = p[i * 2] end end
  return o
end
-- A finger's line comes as a few points, sometimes far apart: a curve goes through all of them. Only a sharp turn that
-- was seen closely (short steps on both sides), or a turn right back, stays a corner.
local function smooth(p, tol)
  local n = #p // 2
  if n < 3 then return p end
  local function at(i) return p[i * 2 - 1], p[i * 2] end
  local len, d = {}, {}                                          -- how far apart the points are (square root: even curves whatever the gaps)
  for i = 1, n - 1 do local x1, y1 = at(i); local x2, y2 = at(i + 1); len[i] = math.max(1, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)); d[i] = math.sqrt(len[i]) end
  -- a hole: the reader looked away between i and i + 1, while it saw the points before (or after) it closely
  local function hole(i, near) return len[i] > 24 and near >= 1 and near < n and len[i] > 2.5 * len[near] end
  local function corner(i)
    if i <= 1 or i >= n then return true end
    if hole(i, i - 1) or hole(i - 1, i) then return false end
    local ax, ay = at(i - 1); local bx, by = at(i); local cx, cy = at(i + 1)
    local c = ((bx - ax) * (cx - bx) + (by - ay) * (cy - by)) / (len[i - 1] * len[i])
    return c < -0.6 or c < 0.25 and len[i - 1] < 40 and len[i] < 40
  end
  -- across a hole the line goes on the way it was going, and comes back the way it is seen again: an arc
  local function arc(i, ax, ay, bx, by)
    local ux, uy, x1, y1 = bx - ax, by - ay, at(i)
    local x2, y2 = at(i + 1)
    local l = math.max(1, math.sqrt(ux * ux + uy * uy))
    local c = (ux * (x2 - x1) + uy * (y2 - y1)) / (l * len[i])
    local m = len[i] * math.min(2, 2 / (1 + math.max(0, c)))
    return ux / l * m, uy / l * m
  end
  local o = { p[1], p[2] }
  for i = 1, n - 1 do
    local x1, y1 = at(i); local x2, y2 = at(i + 1)
    local mx1, my1, mx2, my2 = x2 - x1, y2 - y1, x2 - x1, y2 - y1   -- the direction at both ends
    local c1, c2 = corner(i), corner(i + 1)
    if hole(i, i - 1) then local a = math.max(1, i - 2); local ax, ay = at(a); mx1, my1 = arc(i, ax, ay, x1, y1)
    elseif not c1 then
      local x0, y0 = at(i - 1); local a, b = d[i - 1], d[i]
      if hole(i - 1, i) then mx1, my1 = x2 - x1, y2 - y1
      else mx1 = ((x1 - x0) / a - (x2 - x0) / (a + b) + (x2 - x1) / b) * b; my1 = ((y1 - y0) / a - (y2 - y0) / (a + b) + (y2 - y1) / b) * b end
    end
    if hole(i, i + 1) then local b = math.min(n, i + 3); local bx, by = at(b); mx2, my2 = arc(i, x2, y2, bx, by)
    elseif not c2 then
      local x3, y3 = at(i + 2); local b, c = d[i], d[i + 1]
      if not hole(i + 1, i) then mx2 = ((x2 - x1) / b - (x3 - x1) / (b + c) + (x3 - x2) / c) * b; my2 = ((y2 - y1) / b - (y3 - y1) / (b + c) + (y3 - y2) / c) * b end
    end
    if c1 and not c2 then mx1, my1 = (3 * (x2 - x1) - mx2) / 2, (3 * (y2 - y1) - my2) / 2      -- the first and last pieces bend too
    elseif c2 and not c1 then mx2, my2 = (3 * (x2 - x1) - mx1) / 2, (3 * (y2 - y1) - my1) / 2 end
    local k = math.max(1, math.min(24, math.max(math.abs(x2 - x1), math.abs(y2 - y1)) // 6))
    for j = 1, k do
      local t = j / k; local t2, t3 = t * t, t * t * t
      local h1, h2, h3, h4 = 2 * t3 - 3 * t2 + 1, t3 - 2 * t2 + t, -2 * t3 + 3 * t2, t3 - t2
      o[#o + 1] = math.floor(h1 * x1 + h2 * mx1 + h3 * x2 + h4 * mx2 + 0.5); o[#o + 1] = math.floor(h1 * y1 + h2 * my1 + h3 * y2 + h4 * my2 + 0.5)
    end
  end
  return simplify(o, tol or 0.8)
end
local function now_ms() local ok, t = pcall(function() return ctx.clock:millis() end); return ok and tonumber(t) or nil end
-- How often the screen is drawn while a finger moves. The reader does not look at the finger while it draws: every screen
-- costs points of the line. So the first one waits a little, and when the finger's points come with a hole after a screen,
-- the next screens come further apart (about five times as long as the hole). The line itself loses nothing: it is a curve.
local pace = { wait = 120, at = 0, asked = nil }
local function pace_start() pace.at, pace.asked, pace.t = now_ms() or 0, nil, nil end
local function paced(ev)                                              -- true: draw now
  local now = now_ms()
  if not now then return true end
  local t = tonumber(ev and ev.time_ms) or now
  if pace.asked then
    local hole = t - pace.asked
    if hole >= 0 and hole < 1500 then pace.wait = math.max(120, math.min(1500, (pace.wait + math.max(0, hole - 30) * 5) // 2)) end
    pace.asked = nil
    pace.at = now
  end
  local x, y, slow = ev and ev.x or 0, ev and ev.y or 0, false     -- a finger that hardly moves misses nothing
  if pace.t and t - pace.t >= 60 then slow = math.abs(x - pace.x) + math.abs(y - pace.y) < 5; pace.x, pace.y, pace.t = x, y, t
  elseif not pace.t then pace.x, pace.y, pace.t = x, y, t end
  if now - pace.at >= 0 and now - pace.at < (slow and math.min(200, pace.wait) or pace.wait) then return false end
  pace.at, pace.asked = now, t
  return true
end
-- While the finger draws, the page is kept as one picture (a layer) and only the new line is put on it. When the finger
-- lifts, the line is added to that picture for good: the next line can start at once. The page is written to the card, and
-- drawn afresh, when the finger has rested for a moment.
local sheet, sheet_ok = nil, false
local held, turn_no, unsaved = false, 0, false
local building = false

local function draw_impl(gg)
  gg:clear(0)
  local F = ctx.fonts
  -- xtapp-ignore: font-small
  local small = F and F.small
  for i, name in ipairs(BTNS) do
    local x = 4 + (i - 1) * (BW + 1)
    gg:rect(x, 6, BW, 36)
    if name == 'Tool' then
      gg:text(x + 6, 13, tool_label(), { font = small })
      -- a small down arrow: this button opens a list
      pcall(function() gg:polyline({ x + BW - 18, 20, x + BW - 12, 27, x + BW - 6, 20 }) end)
    else
      gg:text(x + 6, 13, name, { font = small })
    end
  end
  gg:text(6, 46, 'page ' .. page .. '/' .. NPAGES .. '  ' .. status, { font = small })
  gg:line(0, TOP + 8, W, TOP + 8)
  if modal then draw_modal(gg, F); return end
  if tool_menu then draw_tool_menu(gg, F); return end
  draw_items(gg, items, F)
  if cur and not building then draw_stroke(gg, cur.pts, cur.w) end
  if eraser_at then pcall(function() gg:circle(eraser_at[1], eraser_at[2], ERASE_R) end) end
  if ERR then gg:text(6, H - 30, short('ERR ' .. ERR, 46), { font = small }) end
end

local function refresh() if not rawget(_G, '__QUIET') then pcall(function() ctx:invalidate() end) end end
local function after(ms, fn) local ok, t = pcall(function() return ctx:after(ms, fn) end); return ok and t ~= nil and t ~= false end
local function on_sheet(fn) return pcall(function() sheet:draw(function(lg) if __PAINT then __PAINT(lg, fn) else fn(lg) end end) end) end
local function build_sheet()
  if sheet == nil then
    local ok, l = pcall(function() return ctx.layers:create(W, H) end)
    sheet = ok and l or false
  end
  if not sheet then return end
  building = true
  sheet_ok = on_sheet(draw_impl)
  building = false
  if not sheet_ok then pcall(function() sheet:release() end); sheet = false end
end
local function live_points() return shape and cur.pts or smooth(cur.pts) end
local function settle() held = false; if unsaved then unsaved = false; save_page() end end

function on_draw(c, gg)
  G = gg or G
  if not G then return end
  local ok, e = pcall(function()
    if (cur or held) and sheet_ok and sheet and not ERR and not modal and not tool_menu then
      G:image(sheet, 0, 0)
      if cur then draw_stroke(G, live_points(), cur.w) end
      return
    end
    sheet_ok = false
    draw_impl(G)
    if tool == 'draw' and not cur and not modal and not tool_menu then           -- the picture for the next line, made while nothing happens
      turn_no = turn_no + 1
      local mine = turn_no
      after(150, function() if mine == turn_no and not cur and not sheet_ok then build_sheet() end end)
    end
  end)
  if not ok then pcall(function() G:text(6, H - 60, short('draw ERR ' .. tostring(e), 46)) end) end   -- this frame only
end

-- the points of a line, a box or a circle from where the finger went down (x0, y0) to where it is
local function shaped(kind, x0, y0, x, y)
  if math.abs(x - x0) + math.abs(y - y0) < 6 then return { x0, y0 } end
  if kind == 'line' then return { x0, y0, x, y } end
  if kind == 'box' then return { x0, y0, x, y0, x, y, x0, y, x0, y0 } end
  local p, n = {}, math.max(12, math.min(48, (math.abs(x - x0) + math.abs(y - y0)) // 8))
  for i = 0, n do
    local a = i * 2 * math.pi / n
    p[#p + 1] = math.floor((x0 + x + (x - x0) * math.cos(a)) / 2 + 0.5); p[#p + 1] = math.floor((y0 + y + (y - y0) * math.sin(a)) / 2 + 0.5)
  end
  return p
end

------------------------------------------------------------------ actions

local function add_text_at(x, y)
  local ok, err = pcall(function()
    ctx.input:text({ title = 'Text for page ' .. page, text = '', max_bytes = 256 }, function(c, s)
      if type(s) == 'string' and #s > 0 then
        items[#items + 1] = { k = 't', x = x, y = y, f = fsize, text = s }
        save_page()
      end
      refresh()
    end)
  end)
  if not ok then note('text ! ' .. short(err, 30)) end
end

-- a QR code centred where the finger lifted, kept on the page
local function add_qr_at(x, y)
  local ok, err = pcall(function()
    ctx.input:text({ title = 'QR code: link, phone, text', text = '', max_bytes = 256 }, function(c, s)
      if type(s) == 'string' and #s > 0 then
        local qx = math.max(0, math.min(W - QR_SIZE, x - QR_SIZE // 2))
        local qy = math.max(TOP + 10, math.min(H - QR_SIZE, y - QR_SIZE // 2))
        items[#items + 1] = { k = 'q', x = qx, y = qy, text = s }
        save_page()
      end
      refresh()
    end)
  end)
  if not ok then note('qr ! ' .. short(err, 30)) end
end

-- eraser: strokes are cut where they pass within ERASE_R of (x, y), points and segments alike;
-- pieces of a single point are dropped. Text touched inside its box is removed whole.
local function text_box(it)
  local f = ctx.fonts and ctx.fonts[FNAMES[it.f] or 'medium']
  local ok, w = pcall(function() return f:measure(it.text) end)
  w = (ok and type(w) == 'number') and w or (#it.text * 12)
  local okh, h = pcall(function() return f.line_height end)
  h = (okh and tonumber(h)) or 24
  return it.x, it.y, w, h
end

local function near_segment(px, py, x1, y1, x2, y2, r2)
  local dx, dy = x2 - x1, y2 - y1
  local len2 = dx * dx + dy * dy
  local t = len2 > 0 and ((px - x1) * dx + (py - y1) * dy) / len2 or 0
  t = math.max(0, math.min(1, t))
  local qx, qy = x1 + t * dx - px, y1 + t * dy - py
  return qx * qx + qy * qy <= r2
end

-- a point at least every 8 pixels, so a long straight piece can be cut anywhere
local function dense(p)
  local o = { p[1], p[2] }
  for i = 3, #p - 1, 2 do
    local dx, dy = p[i] - p[i - 2], p[i + 1] - p[i - 1]
    local n = math.max(1, math.max(math.abs(dx), math.abs(dy)) // 8)
    for k = 1, n do o[#o + 1] = p[i - 2] + dx * k // n; o[#o + 1] = p[i - 1] + dy * k // n end
  end
  return o
end
local function touches(p, x, y, r2)
  if #p == 2 then return (p[1] - x) ^ 2 + (p[2] - y) ^ 2 <= r2 end
  for i = 1, #p - 3, 2 do if near_segment(x, y, p[i], p[i + 1], p[i + 2], p[i + 3], r2) then return true end end
  return false
end

local function erase_at(x, y)
  local r2 = ERASE_R * ERASE_R
  local out, changed = {}, false
  for _, it in ipairs(items) do
    if it.k == 'q' then
      if x >= it.x and x <= it.x + QR_SIZE and y >= it.y and y <= it.y + QR_SIZE then changed = true
      else out[#out + 1] = it end
    elseif it.k == 't' then
      local bx, by, bw, bh = text_box(it)
      if x >= bx - 4 and x <= bx + bw + 4 and y >= by - 4 and y <= by + bh + 4 then changed = true
      else out[#out + 1] = it end
    elseif it.k == 's' then
      local pts = it.pts
      local r2 = (ERASE_R + (it.w or 1) - 1) ^ 2
      if touches(pts, x, y, r2) then pts = dense(pts) end
      local function gone(i) local dx, dy = pts[i] - x, pts[i + 1] - y; return dx * dx + dy * dy <= r2 end
      local piece, pieces, hit = {}, {}, false
      for i = 1, #pts - 1, 2 do
        if gone(i) then
          hit = true
          if #piece >= 4 then pieces[#pieces + 1] = piece end
          piece = {}
        else
          local n = #piece
          if n >= 2 and near_segment(x, y, piece[n - 1], piece[n], pts[i], pts[i + 1], r2) then
            hit = true                                  -- the eraser crossed between two points
            if n >= 4 then pieces[#pieces + 1] = piece end
            piece = {}
          end
          piece[#piece + 1] = pts[i]; piece[#piece + 1] = pts[i + 1]
        end
      end
      if not hit then out[#out + 1] = it
      else
        changed = true
        if #piece >= 4 then pieces[#pieces + 1] = piece end
        for _, pc in ipairs(pieces) do out[#out + 1] = { k = 's', pts = simplify(pc, 0.6), w = it.w } end
      end
    else
      out[#out + 1] = it
    end
  end
  if changed then
    if not erase_snap then erase_snap = items end
    items = out
  end
end

local function erase_done()
  eraser_at = nil
  if not erase_snap then return end
  erase_undo[#erase_undo + 1] = { before = erase_snap, after = items, n = #items }
  if #erase_undo > 10 then table.remove(erase_undo, 1) end
  erase_snap = nil
  save_page()
end

local function do_lock()
  local L = ctx.lockscreen
  if not L then note('no ctx.lockscreen'); return end
  local function finish(with_clock)
    modal = nil
    pcall(function() ctx.storage:write('lock.txt', page .. '\n' .. (with_clock and 'clock' or 'noclock')) end)
    pcall(function() ctx.state = ctx.state or {}; ctx.state.lock_page = page; ctx.state.lock_clock = with_clock end)
    -- the firmware asks "Set as lock screen" itself; once Notes is the lock screen, changing the
    -- page or the clock only needs lock.txt, which the lock entry reads every time
    local okd, is_default = pcall(function() return L:is_default() end)
    local ok, a = true, nil
    if not (okd and is_default == true) then ok, a = pcall(function() return L:set_default() end) end
    note(ok and ('lock page ' .. page .. (with_clock and ' +clock' or ' no clock')) or ('lock ! ' .. short(a, 24)))
    refresh()
  end
  modal = {
    title = 'Lock screen',
    lines = { 'Show page ' .. page .. ' when the device locks.', 'With the clock, the lock screen is', 'redrawn every minute.' },
    buttons = { { 'With clock', function() finish(true) end }, { 'No clock', function() finish(false) end }, { 'Cancel', function() modal = nil end } },
  }
end

local function do_clear()
  modal = {
    title = 'Clear page ' .. page,
    lines = { 'Erase everything on this page?' },
    buttons = { { 'Erase', function() modal = nil; items = {}; erase_undo = {}; save_page() end }, { 'Cancel', function() modal = nil end } },
  }
end

local function button(i)
  local name = BTNS[i]
  if name == 'Tool' then tool_menu = not tool_menu
  elseif name == 'Undo' then
    -- the last erase is undone once everything drawn after it has been undone
    local top = erase_undo[#erase_undo]
    if top and top.after == items and #items == top.n then
      items = top.before; table.remove(erase_undo); save_page()
    elseif #items > 0 then table.remove(items); save_page() end
  elseif name == 'Page' then
    load_page(page % NPAGES + 1)
  elseif name == 'Lock' then do_lock()
  elseif name == 'Clear' then do_clear() end
end

function on_input(c, ev)
  local redraw = true
  ERR = nil   -- a new interaction clears the last error; a new one sets it again
  local handled = true
  local ok, e = pcall(function()
    if type(ev) ~= 'table' then return end
    if ev.type == 'key' then
      -- Back acts on its release (the host reads only the up event's answer): it closes a box or
      -- the tool list; on the page it is left to the host, which offers to exit
      settle()
      if ev.key ~= 'back' or (ev.phase ~= 'up' and ev.phase ~= nil) then return end
      if modal then modal = nil
      elseif tool_menu then tool_menu = false
      else handled = false end
      return
    end
    if ev.type ~= 'pointer' then return end
    local x, y, ph = ev.x or 0, ev.y or 0, ev.phase
    if ph == 'down' then
      pace_start()
      if held and not (tool == 'draw' and y > TOP + 8) then settle() end
    end
    if modal then
      if ph == 'up' then
        local btns, h = modal_buttons()
        for _, b in ipairs(btns) do
          if x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h then b.fn(); return end
        end
        if y < MODAL_Y or y > MODAL_Y + h then modal = nil end   -- a tap outside the box cancels
      end
      return
    end
    if tool_menu then
      if ph == 'up' then
        local i = math.floor((y - MENU_Y - 4) / MENU_ROW) + 1
        if y < 46 then
          local b = math.floor((x - 4) / (BW + 1)) + 1
          if b ~= 1 then tool_menu = false end           -- another toolbar button: just close
          if b >= 1 and b <= #BTNS then button(b) end
        elseif x >= MENU_X and x < MENU_X + MENU_W and i >= 1 and i <= #TOOLS and y >= MENU_Y then
          local t = TOOLS[i]
          tool = t[2]
          if t[2] == 'text' then fsize = t[3] elseif t[2] == 'draw' then shape = t[4]; pen = t[3] or pen end
          tool_menu = false
        else
          tool_menu = false                              -- a tap elsewhere closes the list
        end
      end
      return
    end
    if tool == 'erase' and (eraser_at or (ph == 'down' and y > TOP + 8)) then
      if ph == 'up' then erase_done(); return end
      if y > TOP + 8 then
        -- follow the finger's path: fast swipes move more than the eraser's width per event
        local px, py = x, y
        if eraser_at then px, py = eraser_at[1], eraser_at[2] end
        local steps = math.max(1, math.ceil(math.sqrt((x - px) ^ 2 + (y - py) ^ 2) / (ERASE_R / 2)))
        for k = 1, steps do erase_at(math.floor(px + (x - px) * k / steps), math.floor(py + (y - py) * k / steps)) end
        eraser_at = { x, y }
        if ph ~= 'down' then redraw = paced(ev) end
      end
      return
    end
    if ph == 'down' then
      if y > TOP + 8 and tool == 'draw' then cur = { k = 's', pts = { x, y }, w = pen }; cur.x, cur.y = x, y; held = false; turn_no = turn_no + 1
        if not sheet_ok then build_sheet() end
        redraw = false                                          -- the first points of a line matter more than its first dot
      end
    elseif ph == 'move' or ph == 'hold' then
      redraw = cur ~= nil and paced(ev)
      if cur and shape then cur.pts = shaped(shape, cur.x, cur.y, x, math.max(TOP + 9, y))
      elseif cur then
        local n = #cur.pts
        local dx, dy = x - cur.pts[n - 1], y - cur.pts[n]
        if dx * dx + dy * dy >= MIN_STEP * MIN_STEP then cur.pts[n + 1] = x; cur.pts[n + 2] = y end
      end
    elseif ph == 'up' then
      if cur then
        local n = #cur.pts
        if shape then cur.pts = shaped(shape, cur.x, cur.y, x, math.max(TOP + 9, y))
        elseif x ~= cur.pts[n - 1] or y ~= cur.pts[n] then cur.pts[n + 1] = x; cur.pts[n + 2] = y end
        cur.pts = live_points()
        local line = cur
        items[#items + 1] = line; cur = nil
        unsaved, turn_no = true, turn_no + 1
        local mine = turn_no
        if sheet_ok and sheet and on_sheet(function(lg) draw_stroke(lg, line.pts, line.w) end) then
          held = after(1500, function()
            if mine ~= turn_no or cur then return end
            settle(); sheet_ok = false; refresh()
          end)
        end
        if not held then settle(); sheet_ok = false end
      elseif y < 46 then
        local i = math.floor((x - 4) / (BW + 1)) + 1
        if i >= 1 and i <= #BTNS then button(i) end
      elseif y > TOP + 8 and tool == 'text' then
        add_text_at(x, y)
      elseif y > TOP + 8 and tool == 'qr' then
        add_qr_at(x, y)
      end
    end
  end)
  if not ok then ERR = tostring(e) end
  if redraw then refresh() end
  return handled
end

function on_load(c)
  local p = 1
  pcall(function() p = tonumber(ctx.state and ctx.state.page) or 1 end)
  if p < 1 or p > NPAGES then p = 1 end
  load_page(p)
end

function on_leave()
  if sheet then pcall(function() sheet:release() end) end
  sheet, sheet_ok = nil, false
  turn_no = turn_no + 1
  settle()
end
