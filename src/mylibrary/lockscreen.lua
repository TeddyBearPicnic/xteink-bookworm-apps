-- My Library lock screen: the time, the book being read with its progress and time left, a
-- "finish next" nudge for a book past 80 %, the streak, and a line from the quote jar (one a day).
-- Loads alone: it reads lock.txt, which the app writes whenever it opens or closes.

local W, H, M = 480, 800, 24

local function try(f) local ok, v = pcall(f); if ok then return v end return nil end
local function font(n) return ctx.fonts and ctx.fonts[n] end
local function width(f, s) local ok, w = pcall(function() return f:measure(s) end); return (ok and type(w) == 'number') and w or #s * 11 end
local function fit(fname, s, w)
  local f = font(fname); s = tostring(s or '')
  if width(f, s) <= w then return s end
  while #s > 1 and width(f, s .. '...') > w do s = s:gsub('[%z\1-\127\192-\255][\128-\191]*$', '') end
  return s .. '...'
end
local function wrap(fname, s, w, max)
  local f, out, cur = font(fname), {}, ''
  for word in tostring(s or ''):gmatch('[^ \t\n]+') do
    local t = cur == '' and word or (cur .. ' ' .. word)
    if width(f, t) > w and cur ~= '' then out[#out + 1] = cur; cur = word; if #out >= max then return out end else cur = t end
  end
  if cur ~= '' and #out < max then out[#out + 1] = cur end
  return out
end
local function norm(s) return (tostring(s or ''):lower():gsub('[^%w]', '')) end
local function unesc(s) return (tostring(s or ''):gsub('\\(.)', { t = '\t', n = '\n', ['\\'] = '\\' })) end
local function hours(words)
  local m = math.floor((tonumber(words) or 0) / 250 + 0.5)
  if m < 60 then return m .. ' min' end
  return math.floor(m / 60 + 0.5) .. ' h'
end
local DAYS = { 'Thursday', 'Friday', 'Saturday', 'Sunday', 'Monday', 'Tuesday', 'Wednesday' }
local MON = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }

function on_draw(c, gg)
  if not gg then return end
  local ok, err = pcall(function()
    gg:clear(0)
    local now = try(function() return ctx.clock:now() end) or {}
    local hh, mm = tonumber(now.hour), tonumber(now.minute)
    if hh and mm then
      local s = string.format('%d:%02d', (hh + 11) % 12 + 1, mm)
      local f = try(function() return ctx.fonts:size(72) end) or font('large')
      gg:text(M, 40, s, { font = f })
      local w = try(function() return f:measure(s) end) or 150
      gg:text(M + w + 10, 82, hh < 12 and 'am' or 'pm', { font = font('medium') })
    end
    if tonumber(now.local_sec) then
      local day = tonumber(now.local_sec) // 86400
      local z = day + 719468
      local era = z // 146097
      local doe = z - era * 146097
      local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
      local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
      local mp = (5 * doy + 2) // 153
      local d = doy - (153 * mp + 2) // 5 + 1
      local m = mp + (mp < 10 and 3 or -9)
      gg:text(M, 140, DAYS[day % 7 + 1] .. ', ' .. MON[m] .. ' ' .. d, { font = font('medium') })
    end
    gg:line(16, 182, W - 16, 182); gg:line(16, 183, W - 16, 183)

    local data = try(function() return ctx.storage:read('lock.txt') end) or ''
    local words, quotes, nudge = {}, {}, nil
    for l in (data .. '\n'):gmatch('([^\n]*)\n') do
      local k, a, b, c2 = l:match('^(%a)\t([^\t]*)\t?([^\t]*)\t?([^\t]*)$')
      if k == 'B' then words[norm(a)] = tonumber(c2)
      elseif k == 'N' and not nudge then nudge = { a, tonumber(b) }
      elseif k == 'Q' then quotes[#quotes + 1] = unesc(a) end
    end

    local y = 204
    local cur = try(function() return ctx.reader:current() end)
    if type(cur) == 'table' and cur.title then
      gg:text(M, y, 'Reading now', { font = font('small') }); y = y + 28
      for _, l in ipairs(wrap('large', cur.title, W - 2 * M, 2)) do gg:text(M, y, l, { font = font('large') }); y = y + 36 end
      if cur.author and cur.author ~= '' then gg:text(M, y, fit('medium', cur.author, W - 2 * M), { font = font('medium') }); y = y + 34 end
      local p = tonumber(cur.percent) or 0
      gg:rect(M, y + 6, W - 2 * M - 80, 20)
      local fw = math.floor((W - 2 * M - 84) * math.max(0, math.min(100, p)) / 100)
      if fw > 0 then gg:rect(M + 2, y + 8, fw, 16, { fill = true }) end
      gg:text(W - M - 70, y + 2, math.floor(p) .. '%', { font = font('medium') })
      y = y + 40
      local w = words[norm(cur.title)]
      if w then gg:text(M, y, 'about ' .. hours(w * (100 - p) / 100) .. ' left', { font = font('medium') }); y = y + 34 end
    else
      gg:text(M, y, 'Pick something cozy tonight.', { font = font('medium') }); y = y + 40
    end
    if nudge and (type(cur) ~= 'table' or norm(cur.title) ~= norm(nudge[1])) then
      y = y + 10
      for _, l in ipairs(wrap('small', 'Finish next: ' .. nudge[1] .. ' is ' .. (nudge[2] or 80) .. '% done.', W - 2 * M, 2)) do gg:text(M, y, l, { font = font('small') }); y = y + 24 end
    end
    local s = try(function() return ctx.reader:summary() end)
    if type(s) == 'table' and tonumber(s.streak_days) and tonumber(s.streak_days) > 0 then
      y = y + 8
      gg:text(M, y, 'Streak: ' .. s.streak_days .. (tonumber(s.streak_days) == 1 and ' day' or ' days'), { font = font('small') }); y = y + 28
    end
    if #quotes > 0 then
      local day = tonumber(now.local_sec) and (tonumber(now.local_sec) // 86400) or 0
      local q = quotes[day % #quotes + 1]
      local ql = wrap('medium', q, W - 2 * M - 20, 6)
      local qy = H - 60 - #ql * 30
      if qy > y + 10 then
        gg:line(M, qy - 16, M + 60, qy - 16)
        for _, l in ipairs(ql) do gg:text(M, qy, l, { font = font('medium') }); qy = qy + 30 end
      end
    end
  end)
  if not ok then pcall(function() gg:text(10, 760, 'lock error: ' .. tostring(err):sub(1, 40)) end) end
end

function on_load() end
function on_tick() end
function on_input() return false end
