-- One-bit cloth: eight pixels by eight for each pattern, and small PNG pictures of blocks made from them.
local P = {}
P.CLOTH = {                             -- name, eight rows of eight bits (1 is black), dark enough to be drawn black where pictures fail
  { 'Plain', { 0, 0, 0, 0, 0, 0, 0, 0 } },
  { 'Small dots', { 0x00, 0x22, 0x00, 0x00, 0x00, 0x88, 0x00, 0x00 } },
  { 'Stripes', { 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11 } },
  { 'Twill', { 0x11, 0x22, 0x44, 0x88, 0x11, 0x22, 0x44, 0x88 } },
  { 'Gingham', { 0xF5, 0xFA, 0xF5, 0xFA, 0x50, 0xA0, 0x50, 0xA0 } },
  { 'Checks', { 0xF0, 0xF0, 0xF0, 0xF0, 0x0F, 0x0F, 0x0F, 0x0F }, true },
  { 'Sprigs', { 0x10, 0x38, 0x10, 0x00, 0x01, 0x83, 0x01, 0x00 } },
  { 'Night dots', { 0xFF, 0xBB, 0xFF, 0xFF, 0xFF, 0xEE, 0xFF, 0xFF }, true },
  { 'Dark weave', { 0x77, 0xDD, 0x77, 0xDD, 0x77, 0xDD, 0x77, 0xDD }, true },
}
local CRC = nil
local function crc(s)
  if not CRC then
    CRC = {}
    for n = 0, 255 do local c = n; for _ = 1, 8 do c = c & 1 == 1 and ((c >> 1) & 0x7FFFFFFF) ~ 0xEDB88320 or (c >> 1) & 0x7FFFFFFF end; CRC[n] = c end
  end
  local c = 0xFFFFFFFF
  for i = 1, #s do c = CRC[(c ~ s:byte(i)) & 255] ~ ((c >> 8) & 0xFFFFFF) end
  return c ~ 0xFFFFFFFF
end
local function be(v) return string.char((v >> 24) & 255, (v >> 16) & 255, (v >> 8) & 255, v & 255) end
local function chunk(kind, d) return be(#d) .. kind .. d .. be(crc(kind .. d)) end
local A = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function b64(s)
  local o = {}
  for i = 1, #s, 3 do
    local a, b, c = s:byte(i, i + 2)
    local v = (a << 16) | ((b or 0) << 8) | (c or 0)
    local function at(k) local n = ((v >> k) & 63) + 1; return A:sub(n, n) end
    o[#o + 1] = at(18) .. at(12) .. (b and at(6) or '=') .. (c and at(0) or '=')
  end
  return table.concat(o)
end
-- row(y, t) fills t[0 .. w - 1] with 1 for black
function P.png(w, h, row)
  local t, rows = {}, {}
  for y = 0, h - 1 do
    row(y, t)
    local r = {}
    for x = 0, w - 1, 8 do
      local v = 0
      for k = 0, 7 do v = v * 2 + ((x + k < w and t[x + k] == 1) and 0 or 1) end
      r[#r + 1] = string.char(v)
    end
    rows[#rows + 1] = '\0' .. table.concat(r)
  end
  local d = table.concat(rows)
  local z, a, b = { '\120\1' }, 1, 0
  for i = 1, #d do a = (a + d:byte(i)) % 65521; b = (b + a) % 65521 end
  for i = 1, #d, 65535 do local p = d:sub(i, i + 65534); z[#z + 1] = string.char(i + 65535 > #d and 1 or 0, #p & 255, #p >> 8, ~#p & 255, (~#p >> 8) & 255) .. p end
  z[#z + 1] = string.char(b >> 8, b & 255, a >> 8, a & 255)
  return b64('\137PNG\r\n\26\n' .. chunk('IHDR', be(w) .. be(h) .. '\1\0\0\0\0') .. chunk('IDAT', table.concat(z)) .. chunk('IEND', ''))
end
function P.bit(cloth, x, y) return (P.CLOTH[cloth][2][y % 8 + 1] >> (7 - x % 8)) & 1 end
-- a block: shapes { fabric, x1, y1, ... } in units (n to a side), turned rot quarter turns, w pixels wide
function P.turn(shapes, n, rot)
  local o = {}
  for i, s in ipairs(shapes) do
    local q = { s[1] }
    for k = 2, #s, 2 do local x, y = s[k], s[k + 1]; for _ = 1, rot do x, y = n - y, x end; q[k], q[k + 1] = x, y end
    o[i] = q
  end
  return o
end
function P.block(shapes, n, w, cloth)   -- cloth[fabric]: which pattern
  local before, own = {}, {}
  return P.png(w, w, function(y, t)
    before, own = own, before
    local fy = (y + 0.5) * n / w
    for i, s in ipairs(shapes) do
      local a, b = nil, nil
      for k = 2, #s, 2 do
        local x1, y1 = s[k], s[k + 1]
        local x2, y2 = s[k + 2] or s[2], s[k + 3] or s[3]
        if (y1 <= fy) ~= (y2 <= fy) then local x = x1 + (fy - y1) * (x2 - x1) / (y2 - y1); a, b = math.min(a or x, x), math.max(b or x, x) end
      end
      if a then for x = math.max(0, math.ceil(a * w / n - 0.5)), math.min(w - 1, math.ceil(b * w / n - 0.5) - 1) do own[x] = i end end
    end
    for x = 0, w - 1 do
      local i = own[x]
      if (y > 0 and before[x] ~= i) or (x > 0 and own[x - 1] ~= i) then t[x] = 1 else t[x] = shapes[i] and P.bit(cloth[shapes[i][1]], x, y) or 0 end
    end
  end)
end
function P.flat(w, h, cloth) return P.png(w, h, function(y, t) for x = 0, w - 1 do t[x] = P.bit(cloth, x, y) end end) end
function P.row(w, h, gap)                -- every cloth in one picture, w x h each, one below the other
  return P.png(w, (h + gap) * #P.CLOTH, function(y, t) local c = y // (h + gap) + 1; for x = 0, w - 1 do t[x] = y % (h + gap) < h and P.bit(c, x, y) or 0 end end)
end
return P
