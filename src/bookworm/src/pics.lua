-- The pictures: 1-bit PNGs drawn beforehand (art/art.py), kept as text inside the app's own package, in
-- lines of the same length (pic00.txt ...); atlas.lua says where each one sits. A session may hold
-- eight decoded pictures, so what a screen no longer needs is released before new ones are made.
local T = require('atlas')
local X = { live = {}, missing = false, split = T.split }

local CH = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function unpack64(s)
  local ok, b = pcall(function() return ctx.base64:decode(s) end)
  if ok and type(b) == 'string' then return b end
  local v, out, n, bits = {}, {}, 0, 0
  for i = 1, 64 do v[CH:byte(i)] = i - 1 end
  for i = 1, #s do
    local c = v[s:byte(i)]
    if c then
      n, bits = (n << 6 | c) & 0xffffff, bits + 6
      if bits >= 8 then bits = bits - 8; out[#out + 1] = string.char(n >> bits & 255) end
    end
  end
  return table.concat(out)
end
local function bytes(name)
  local e = T.pic[name]
  if not e then return nil end
  local got = {}
  pcall(function()
    local r = ctx.package:open_text(string.format('pic%02d.txt', e[1]), { max_line_bytes = 2048 })
    pcall(function()
      if e[2] > 0 then r:seek(e[2] * (T.line + 1)) end
      for i = 1, (e[3] + T.line - 1) // T.line do got[i] = r:read_line() end
    end)
    r:close()
  end)
  local s = table.concat(got)
  if #s < e[3] then X.missing = true; return nil end
  return unpack64(s:sub(1, e[3]))
end

X.bytes = bytes
function X.has(name) return T.pic[name] ~= nil end

-- draw a list of { name, x, y }: at most eight
function X.draw(gg, list)
  local want = {}
  for _, p in ipairs(list) do want[p[1]] = true end
  for n, im in pairs(X.live) do
    if not want[n] then pcall(function() im:release() end); X.live[n] = nil end
  end
  for _, p in ipairs(list) do
    local n = p[1]
    if not X.live[n] then
      local b = bytes(n)
      if b then
        local ok, im = pcall(function() return ctx.image:decode(b) end)
        if ok and im then X.live[n] = im else X.missing = true end
      end
    end
    if X.live[n] then pcall(function() gg:image(X.live[n], p[2], p[3]) end) end
  end
end

function X.free()
  for n, im in pairs(X.live) do pcall(function() im:release() end); X.live[n] = nil end
end

return X
