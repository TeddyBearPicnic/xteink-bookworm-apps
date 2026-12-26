-- The letters as strokes, in the order and the direction they are written. Base line 0, small letters 60 high,
-- capitals 100, tails to -38; y goes up. 'width|stroke / stroke'; in a stroke: l x y x y ... a line; a cx cy rx ry
-- from to: a part of an oval, in degrees, against the clock when `to` is larger; e x: the little way out of a letter.
local G = {}
G.caps = {
  A = '80|l 40 100 5 0 / l 40 100 75 0 / l 18 36 62 36', B = '64|l 6 100 6 0 / l 6 100 32 100 a 32 76 23 24 90 -90 l 6 52 / l 6 52 33 52 a 33 26 27 26 90 -90 l 6 0',
  C = '84|a 47 50 43 50 48 312', D = '78|l 6 100 6 0 / l 6 100 28 100 a 28 50 44 50 90 -90 l 6 0', E = '58|l 6 100 6 0 / l 6 100 52 100 / l 6 52 46 52 / l 6 0 54 0',
  F = '54|l 6 100 6 0 / l 6 100 52 100 / l 6 52 44 52', G = '92|a 47 50 43 50 48 352 / l 56 46 90 46', H = '74|l 6 100 6 0 / l 68 100 68 0 / l 6 52 68 52', I = '14|l 7 100 7 0',
  J = '50|l 42 100 42 24 a 23 24 19 24 0 -165', K = '64|l 6 100 6 0 / l 58 100 6 40 / l 24 61 62 0', L = '54|l 6 100 6 0 52 0', M = '92|l 10 100 6 0 / l 10 100 46 18 82 100 / l 82 100 86 0',
  N = '76|l 6 100 6 0 / l 6 100 70 0 / l 70 100 70 0', O = '96|a 48 50 44 50 90 450', P = '62|l 6 100 6 0 / l 6 100 32 100 a 32 73 25 27 90 -90 l 6 46',
  Q = '98|a 48 50 44 50 90 450 / l 60 26 92 -8', R = '66|l 6 100 6 0 / l 6 100 32 100 a 32 74 24 26 90 -90 l 6 48 / l 30 48 62 0', S = '60|a 30 75 23 25 42 270 a 30 25 26 25 90 -145',
  T = '70|l 35 100 35 0 / l 3 100 67 100', U = '74|l 6 100 6 31 a 37 31 31 31 180 360 l 68 100', V = '76|l 3 100 38 0 / l 73 100 38 0', W = '104|l 3 100 28 0 / l 52 100 28 0 / l 52 100 76 0 / l 101 100 76 0',
  X = '72|l 5 100 67 0 / l 67 100 5 0', Y = '72|l 3 100 36 48 36 0 / l 69 100 36 48', Z = '68|l 6 100 62 100 5 0 64 0',
}
G.small = {
  a = '62|a 30 30 26 30 40 400 / l 56 60 56 0', b = '62|l 6 100 6 0 / a 32 30 26 30 150 -210', c = '56|a 32 30 27 30 45 315', d = '62|a 30 30 26 30 40 400 / l 56 100 56 0',
  e = '62|l 5 32 57 32 a 31 30 26 30 5 318', f = '40|a 34 82 16 18 55 180 l 18 0 / l 3 60 37 60', g = '62|a 30 30 26 30 40 400 / l 56 60 56 -16 a 32 -16 24 22 0 -150',
  h = '58|l 6 100 6 0 / l 6 34 a 29 34 23 26 180 0 l 52 0', i = '14|l 7 60 7 0 / l 7 84', j = '28|l 21 60 21 -18 a 5 -18 16 20 0 -115 / l 21 84', k = '52|l 6 100 6 0 / l 46 60 6 22 / l 20 35 50 0',
  l = '14|l 7 100 7 0', m = '90|l 6 60 6 0 / l 6 38 a 25 38 19 22 180 0 l 44 0 / l 44 38 a 63 38 19 22 180 0 l 82 0', n = '58|l 6 60 6 0 / l 6 34 a 29 34 23 26 180 0 l 52 0',
  o = '64|a 32 30 28 30 90 450', p = '62|l 6 60 6 -38 / a 32 30 26 30 150 -210', q = '62|a 30 30 26 30 40 400 / l 56 60 56 -38', r = '44|l 6 60 6 0 / l 6 34 a 28 34 22 26 180 50',
  s = '46|a 24 45 17 15 38 270 a 24 15 19 15 90 -148', t = '40|l 18 88 18 16 a 32 16 14 16 180 290 / l 3 60 37 60', u = '58|l 6 60 6 25 a 29 25 23 25 180 360 / l 52 60 52 0', v = '54|l 3 60 27 0 / l 51 60 27 0',
  w = '80|l 3 60 22 0 / l 40 60 22 0 / l 40 60 58 0 / l 77 60 58 0', x = '52|l 4 60 48 0 / l 48 60 4 0', y = '54|l 3 60 27 0 / l 51 60 12 -38', z = '50|l 5 60 45 60 4 0 47 0',
}
G.digits = {
  ['0'] = '60|a 30 50 26 50 90 450', ['1'] = '36|l 6 80 26 100 26 0', ['2'] = '60|a 30 73 24 27 160 -35 l 4 0 56 0', ['3'] = '58|a 28 77 21 23 150 -90 a 28 27 26 27 90 -150',
  ['4'] = '66|l 42 100 5 32 62 32 / l 46 60 46 0', ['5'] = '60|l 12 100 9 55 a 29 32 26 32 135 -145 / l 12 100 50 100', ['6'] = '60|l 46 98 a 52 32 47 66 105 180 a 31 30 26 30 180 540', ['7'] = '58|l 4 100 54 100 18 0',
  ['8'] = '60|a 30 77 20 23 80 270 a 30 27 25 27 90 -270 a 30 77 20 23 -90 80', ['9'] = '60|a 30 70 25 30 0 360 l 55 70 42 0',
}
G.marks = { ['.'] = '14|l 7 2', [','] = '16|l 10 5 4 -14', ['!'] = '14|l 7 100 7 32 / l 7 2', ['?'] = '56|a 28 75 22 25 160 -55 a 40 38 12 16 140 180 / l 28 2', ["'"] = '14|l 8 100 6 76', ['-'] = '40|l 5 34 35 34' }
-- italic: one line for a letter wherever it can be, arches that leave the stem low, and a way out to the next letter
G.italic = {
  a = '61|a 26 30 21 30 55 360 l 47 60 47 10 e 47', b = '54|l 8 100 8 0 8 26 a 28 32 20 28 180 -165', c = '48|a 28 30 21 30 48 312', d = '61|a 26 30 21 30 55 360 l 47 100 47 10 e 47',
  e = '50|l 9 27 30 32 a 27 45 18 15 -50 165 a 29 30 21 30 150 312', f = '44|a 40 84 14 16 45 180 l 26 -18 a 12 -18 14 18 0 -130 / l 11 60 42 60', g = '56|a 26 30 21 30 55 360 l 47 60 47 -16 a 26 -16 21 22 0 -150',
  h = '61|l 8 100 8 0 8 24 a 27 38 20 22 180 0 l 47 10 e 47', i = '25|l 2 46 10 60 10 10 e 10 / l 10 84', j = '24|l 6 46 14 60 14 -18 a -2 -18 16 20 0 -125 / l 14 84', k = '56|l 8 100 8 0 / l 44 60 9 27 36 6 a 46 10 10 10 200 290',
  l = '23|l 8 100 8 10 e 8', m = '89|l 2 46 10 60 10 0 10 24 a 26 38 16 22 180 0 l 42 0 42 24 a 58 38 16 22 180 0 l 74 10 e 74', n = '61|l 2 46 10 60 10 0 10 24 a 28 38 19 22 180 0 l 47 10 e 47',
  o = '56|a 28 30 21 30 90 450', p = '55|l 2 46 10 60 10 -38 10 26 a 30 32 20 28 180 -165', q = '59|a 26 30 21 30 55 360 l 47 60 47 -38 56 -26', r = '44|l 2 46 10 60 10 0 10 24 a 29 38 19 22 180 50',
  s = '42|a 22 45 15 15 40 270 a 22 15 16 15 90 -148', t = '38|l 15 84 15 14 a 27 14 12 14 180 295 / l 3 60 33 60', u = '61|l 2 46 10 60 10 22 a 28 22 19 22 180 360 l 47 60 47 10 e 47', v = '46|l 5 60 22 0 42 60',
  w = '70|l 5 60 19 0 35 52 50 0 66 60', x = '46|l 5 60 41 0 / l 42 60 3 0', y = '57|l 2 46 10 60 10 22 a 28 22 19 22 180 360 l 47 60 47 -16 a 26 -16 21 22 0 -150', z = '48|l 6 60 42 60 5 0 44 0',
}
-- tall narrow capitals carry their middle low
G.low = {
  A = '80|l 40 100 5 0 / l 40 100 75 0 / l 14 26 66 26', B = '66|l 6 100 6 0 / l 6 100 30 100 a 30 70 26 30 90 -90 l 6 40 / l 6 40 32 40 a 32 20 28 20 90 -90 l 6 0', E = '58|l 6 100 6 0 / l 6 100 54 100 / l 6 38 46 38 / l 6 0 54 0',
  F = '54|l 6 100 6 0 / l 6 100 54 100 / l 6 38 44 38', G = '92|a 47 50 43 50 48 350 / l 52 38 88 38', H = '78|l 6 100 6 0 / l 72 100 72 0 / l 6 38 72 38', K = '66|l 6 100 6 0 / l 60 100 6 28 / l 25 53 64 0',
  M = '96|l 6 100 6 0 / l 6 100 48 34 90 100 / l 90 100 90 0', P = '66|l 6 100 6 0 / l 6 100 32 100 a 32 67 28 33 90 -90 l 6 34', R = '68|l 6 100 6 0 / l 6 100 32 100 a 32 68 27 32 90 -90 l 6 36 / l 32 36 64 0',
  Y = '72|l 3 100 36 36 36 0 / l 69 100 36 36',
}
G.HANDS = {
  { id = 'round', name = 'Round print', about = 'Plain and open: circles and straight lines', tip = 'Pull each stroke towards you and lift the pen between strokes.', sx = 1, slant = 0, gap = 14 },
  { id = 'italic', name = 'Slanted italic', about = 'Quick, narrow, almost joined', tip = 'Keep one slant for every letter. The arches leave the stem low.', sx = 0.92, caps = 0.84, slant = 0.2, gap = 4, own = G.italic },
  { id = 'tall', name = 'Tall and narrow', about = 'High letters with low waists', tip = 'Straight sides, small round corners, the middle bar low.', sx = 0.56, slant = 0, gap = 13, xh = 74, square = 0.6, own = G.low },
  { id = 'broad', name = 'Broad pen', about = 'Thick and thin from a slanted edge', tip = 'Think of a flat edge that never turns: thick going down, thin going up to the right.', sx = 0.96, slant = 0, gap = 20, nib = 14, angle = 38 },
}
function G.known(c) return c == ' ' or G.caps[c] or G.small[c] or G.digits[c] or G.marks[c] end
-- the strokes of a letter in a hand: a list of { x, y, x, y, ... }, y up, and the width
function G.letter(c, h)
  local d = h.own and h.own[c] or G.caps[c] or G.small[c] or G.digits[c] or G.marks[c]
  if not d then return {}, 30 end
  local w, body = d:match('^(%d+)|(.*)$')
  local sx = c:match('%l') and h.sx or h.caps or h.sx
  local out = {}
  for part in (body .. '/'):gmatch('([^/]*)/') do
    local s, mode, n = {}, 'l', {}
    local function add(x, y)
      if h.xh and c:match('%l') then if y > 60 then y = h.xh + (y - 60) * (100 - h.xh) / 40 elseif y > 0 then y = y * h.xh / 60 end end
      x = x * sx + y * h.slant
      if #s < 2 or math.abs(s[#s - 1] - x) + math.abs(s[#s] - y) > 0.4 then s[#s + 1] = x; s[#s + 1] = y end
    end
    local function arc(cx, cy, rx, ry, a, b)
      local k = math.max(4, math.ceil(math.abs(b - a) / 15))
      for i = 0, k do
        local t = math.rad(a + (b - a) * i / k)
        local u, v = math.cos(t), math.sin(t)
        if h.square then u = (u < 0 and -1 or 1) * math.abs(u) ^ h.square; v = (v < 0 and -1 or 1) * math.abs(v) ^ h.square end
        add(cx + rx * u, cy + ry * v)
      end
    end
    for tok in part:gmatch('%S+') do
      if tok:match('%a') then mode, n = tok, {}
      else
        n[#n + 1] = tonumber(tok)
        if mode == 'l' and #n == 2 then add(n[1], n[2]); n = {}
        elseif mode == 'a' and #n == 6 then arc(n[1], n[2], n[3], n[4], n[5], n[6]); n = {}
        elseif mode == 'e' then arc(n[1] + 10, 10, 10, 10, 180, 285); n = {} end
      end
    end
    out[#out + 1] = s
  end
  return out, tonumber(w) * sx
end
return G
