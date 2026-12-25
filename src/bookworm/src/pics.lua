-- The pictures: 1-bit PNGs drawn beforehand (tools: art.py), packed in a few small files
-- (bw2_00.bin ...) in the app's own folder; atlas.lua says where each one sits. A session may hold
-- eight decoded pictures, so what a screen no longer needs is released before new ones are made.
local T = require('atlas')
local X = { live = {}, missing = false, split = T.split }

local function bytes(name)
  local e = T.pic[name]
  if not e then return nil end
  local ok, s = pcall(function() return ctx.storage:read(string.format('bw2_%02d.bin', e[1])) end)
  if not ok or type(s) ~= 'string' or #s < e[2] + e[3] then X.missing = true; return nil end
  return s:sub(e[2] + 1, e[2] + e[3])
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
