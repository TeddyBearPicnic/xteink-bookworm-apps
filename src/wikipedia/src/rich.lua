-- rich: links and pictures for an article that is shown as plain text.
--
-- The text comes from TextExtracts, which leaves links and pictures out. They are read from the
-- article's wikitext, asked quietly once the text is on the screen: [[Target|shown words]] gives the
-- words to underline and where they lead, [[File:...|caption]] and <gallery> lines the pictures and the
-- section they belong to. Their sizes and addresses come from one or two imageinfo requests, the
-- pictures from upload.wikimedia.org in its standard widths (330, 250 when that is too big for an
-- answer, 500 full screen). What was found is kept beside the saved article (m_*.txt), with its first
-- pictures (p_*), so an article read before has them without Wi-Fi.
--
-- E: api(params, on_done(data, err, body), lang), get(url, on_done(bytes, err)), changed() (sizes known:
--    lay the text out again), refresh(), extend(), pics() -> true when pictures are on
local M = {}

local INLINE_W, INLINE_H = 330, 320      -- the largest a picture is in the text
local KEEP = 5                           -- pictures of an article kept on the card
local MAX_PICS, MAX_LINKS = 32, 900

local FILE_NS = {}
for n in ('file image datei bild fichier archivo imagen immagine bestand afbeelding ficheiro arquivo imagem plik grafika fil dosya resim'):gmatch('%a+') do FILE_NS[n] = true end
local OTHER_NS = {}
for n in ('category kategorie categoria categorie kategoria kategori wikipedia wp help hilfe ayuda aide template vorlage portal user talk special spezial wikt wiktionary commons wikisource wikiquote wikibooks wikinews wikidata species meta mw module draft s q b n d v c m'):gmatch('%a+') do OTHER_NS[n] = true end
local OPTIONS = {}
for n in ('thumb thumbnail miniatur mini vignette frame framed frameless border left right center centre none upright baseline middle top bottom text-top text-bottom sub super'):gmatch('%S+') do OPTIONS[n] = true end

local ENT = { nbsp = ' ', amp = '&', quot = '"', lt = '<', gt = '>', ndash = '–', mdash = '—', apos = "'", minus = '−', times = '×', thinsp = ' ' }

-- a piece of a JSON string as text
local function unesc(s)
  if not s:find('\\', 1, true) then return s end
  s = s:gsub('\\u([dD][89abAB]%x%x)\\u([dD][c-fC-F]%x%x)', function(a, b)
    return utf8.char(0x10000 + (tonumber(a, 16) - 0xD800) * 0x400 + (tonumber(b, 16) - 0xDC00))
  end)
  s = s:gsub('\\u(%x%x%x%x)', function(h) local n = tonumber(h, 16); return (n < 0xD800 or n > 0xDFFF) and utf8.char(n) or '' end)
  return (s:gsub('\\(.)', function(c) if c == 'n' then return '\n' elseif c == 't' then return ' ' elseif c == 'r' then return '' end return c end))
end

-- wikitext to plain words, for captions, headings and link texts
local function plain(s)
  s = s:gsub('<!%-%-.-%-%->', ''):gsub('<ref[^>]*/>', ''):gsub('<ref.-</ref>', '')
  for _ = 1, 3 do s = s:gsub('{{[^{}]*}}', '') end
  s = s:gsub('%[%[[^%[%]|]*|([^%[%]]*)%]%]', '%1'):gsub('%[%[([^%[%]]*)%]%]', '%1'):gsub('%[https?://%S+%s*([^%]]*)%]', '%1')
  s = s:gsub("''+", ''):gsub('<[^>]*>', ' '):gsub('&(%a+);', function(e) return ENT[e] end)
  return (s:gsub('[ \n]+', ' '):gsub('^ ', ''):gsub(' $', ''))
end

local function up1(s) return (s:gsub('_', ' '):gsub('^%s+', ''):gsub('%s+$', ''):gsub('^%l', string.upper)) end
local function esc(s) return (tostring(s or ''):gsub('[\t\n]', ' ')) end

-- the first word of a phrase as the text's words are looked up: no punctuation around it
local QUOTES = { ['“'] = true, ['‘'] = true, ['„'] = true, ['”'] = true, ['’'] = true, ['…'] = true }
local function bare(w)
  local a = 0
  while true do
    local n = #w:match('^%p*')
    if n > 0 and n < #w then a = a + n; w = w:sub(n + 1)
    elseif QUOTES[w:sub(1, 3)] then a = a + 3; w = w:sub(4)
    elseif w:sub(1, 2) == '«' then a = a + 2; w = w:sub(3)
    else break end
  end
  while true do
    local t = w:gsub('%p+$', '')
    if QUOTES[t:sub(-3)] then t = t:sub(1, -4) elseif t:sub(-2) == '»' then t = t:sub(1, -3) end
    if t == w or t == '' then break end
    w = t
  end
  return w, a
end

-- the templates inside a fact, the common ones written out, the others left out
local MONTHS = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }
local LISTS = {}
for n in ('plainlist ubl hlist flatlist unbulleted_list plain_list bulleted_list small nowrap nobr big smaller larger center longitem nobold resize'):gmatch('%S+') do LISTS[n:gsub('_', ' ')] = true end
local function template(inner)
  local a = {}
  for v in (inner .. '|'):gmatch('([^|]*)|') do a[#a + 1] = v:gsub('^%s+', ''):gsub('%s+$', '') end
  local n = (a[1] or ''):lower():gsub('_', ' ')
  local plainargs = {}
  for k = 2, #a do if not a[k]:match('^[%a_ ]+%d*%s*=') then plainargs[#plainargs + 1] = a[k] elseif a[k]:match('^1=') then plainargs[#plainargs + 1] = a[k]:sub(3) end end
  if n == 'convert' or n == 'cvt' then return (plainargs[1] or '') .. ' ' .. (plainargs[2] or '') end
  if n:match('date') or n:match('^birth') or n:match('^death') or n:match('^start') then
    local y, m, d = plainargs[1], tonumber(plainargs[2]), tonumber(plainargs[3])
    if y and y:match('^%d+$') then return (d and (d .. ' ') or '') .. (m and MONTHS[m] and (MONTHS[m] .. ' ') or '') .. y end
    return y or ''
  end
  if n == 'url' or n == 'official website' or n == 'flag' or n == 'flagu' or n == 'circa' or n == 'c.' or n == 'us$' or n == 'gbp' then
    return (n:match('^c') and 'c. ' or n == 'us$' and '$' or n == 'gbp' and '£' or '') .. (plainargs[1] or '')
  end
  if n:match('^lang') or n == 'transl' or n == 'native name' or n == 'abbr' and false then return plainargs[#plainargs] or '' end
  if n == 'abbr' or n == 'nihongo' or n == 'sort' then return plainargs[n == 'sort' and 2 or 1] or '' end
  if LISTS[n] then return table.concat(plainargs, ', ') end
  if n:match('^formatnum:') then return n:sub(11) end
  if n == 'ndash' or n == 'snd' or n == 'spnd' then return '–' end
  return ''
end
local function value(v)
  v = v:gsub('<!%-%-.-%-%->', ''):gsub('<ref[^>]*/>', ''):gsub('<ref.-</ref>', ''):gsub('%[%[([^%[%]|]*)|([^%[%]]*)%]%]', '%2')
  for _ = 1, 6 do
    local n
    v, n = v:gsub('{{([^{}]*)}}', template)
    if n == 0 then break end
  end
  v = v:gsub('<br%s*/?>', ', '):gsub('\n%s*%*+%s*', ', '):gsub('^%s*%*+%s*', '')
  v = plain(v):gsub('%s+,', ','):gsub(',%s*,+', ','):gsub('^[,%s]+', ''):gsub('[,%s]+$', '')
  return v
end
local SKIP = {}
for n in ('image caption alt logo signature map module embed width size style color colour footnotes footnote ref refs coordinates coord website url name title native_name label data header above below class id website_title pushpin type bodyclass flag seal shield nickname_link blank'):gmatch('%S+') do SKIP[n] = true end
local function skip(k)
  k = k:lower()
  return SKIP[k] or SKIP[k:gsub('%d+$', '')] or k:match('^image') or k:match('image$') or k:match('^map_') or k:match('_map') or k:match('caption') or k:match('_ref$') or k:match('_note') or k:match('^pushpin')
    or k:match('_size$') or k:match('_link$') or k:match('_alt$') or k:match('^flag') or k:match('_footnotes?$') or k:match('^coor') or k:match('_width$') or k:match('^unit_pref') or k:match('^blank') or k:match('^leader_title') and false or k:match('signature') or k:match('logo')
end

function M.new(E)
  local R = {}
  local D = nil                           -- the article: { title, lang, file, index, nlinks, pics, bysec }
  local seq = 0

  local function add_link(phrase, target)
    if D.nlinks >= MAX_LINKS or #phrase < 2 or #phrase > 80 or target == '' or target == D.title then return end
    local key = bare(phrase:match('^%S+') or '')
    if key == '' then return end
    local l = D.index[key]
    if not l then l = {}; D.index[key] = l end
    for _, x in ipairs(l) do if x.p == phrase then return end end
    l[#l + 1] = { p = phrase, t = target }
    D.nlinks = D.nlinks + 1
  end

  local function free(p) if p.img then pcall(function() p.img:release() end); p.img = nil end; if p.state ~= 'bad' then p.state = nil end end

  -- where the pictures go: by the heading of their section ('' before the first)
  local function by_section()
    D.bysec = {}
    for k, p in ipairs(D.pics) do
      p.k = k
      if p.w then local l = D.bysec[p.sec]; if not l then l = {}; D.bysec[p.sec] = l end; l[#l + 1] = p end
    end
  end
  -- its size in the text
  function R.size(p)
    local f = math.min(1, INLINE_W / p.w, INLINE_H / p.h)
    return math.max(1, math.floor(p.w * f)), math.max(1, math.floor(p.h * f))
  end

  ---------------------------------------------------------------- reading the wikitext

  local function add_pic(name, rest, sec, at)
    if #D.pics >= MAX_PICS then return end
    name = up1(unesc(name))
    local ext = (name:match('%.(%a+)$') or ''):lower()
    if not (ext == 'jpg' or ext == 'jpeg' or ext == 'png' or ext == 'svg' or ext == 'gif' or ext == 'webp' or ext == 'tif' or ext == 'tiff') then return end
    local cap, small = '', false
    if rest then
      rest = plain(unesc(rest))                                          -- inner links lose their bars first
      for piece in (rest .. '|'):gmatch('([^|]*)|') do
        local o = piece:gsub('^%s+', ''):gsub('%s+$', '')
        local px = tonumber(o:match('^(%d+)px$') or o:match('^(%d+)x%d+px$'))
        if px then if px < 100 then small = true end
        elseif o ~= '' and not OPTIONS[o:lower()] and not o:match('^x?%d*px$') and not o:match('^%a+%s*=') then cap = o end
      end
    end
    if small then return end
    for _, p in ipairs(D.pics) do if p.file == name then if p.cap == '' then p.cap = cap end; return end end
    D.pics[#D.pics + 1] = { file = name, cap = cap, sec = sec, at = (at or 0) + #D.pics * 0.001 }      -- one gallery: in its order
  end

  -- the box at the side of the article: its lines as { label, value }
  local function infobox(body, from)
    local s = body:find('{{%s*[Ii]nfobox', from) or body:find('{{%s*[Tt]axobox', from) or body:find('{{[^{}|]- [Bb]ilgi kutusu', from) or body:find('{{[^{}|]-[Bb]ox[^{}|]-|', from)
    if not s or s - from > 30000 then return end
    local i, depth, brk, last, parts = s + 2, 1, 0, s + 2, {}
    for _ = 1, 6000 do
      local a = body:find('[{}%[%]|]', i)
      if not a or a - s > 40000 then break end
      local two = body:sub(a, a + 1)
      if two == '{{' then depth = depth + 1; i = a + 2
      elseif two == '}}' then
        depth = depth - 1; i = a + 2
        if depth == 0 then parts[#parts + 1] = body:sub(last, a - 1); break end
      elseif two == '[[' then brk = brk + 1; i = a + 2
      elseif two == ']]' then brk = math.max(0, brk - 1); i = a + 2
      else
        if body:byte(a) == 124 and depth == 1 and brk == 0 then parts[#parts + 1] = body:sub(last, a - 1); last = a + 1 end
        i = a + 1
      end
    end
    E.extend()
    for k = 2, #parts do
      local key, v = parts[k]:gsub('^%s*\\n', ''):match('^%s*([%w_%- ]-)%s*=(.*)$')
      if key and key ~= '' and #D.facts < 30 and #v < 4000 and not skip(key) then
        v = value(unesc(v))
        if v ~= '' and #v <= 400 and v:find('[%w\128-\255]') and not v:match('^%a+%.%a%a%a%a?$') then
          local l = key:gsub('_', ' '):gsub('%s*%d+$', ''):gsub('^%l', string.upper)
          D.facts[#D.facts + 1] = { l, v }
        end
      end
    end
  end

  local function parse(body)
    local from = body:find('"content"%s*:%s*"')
    if not from then return false end
    -- the headings with their places
    local hp, hn = {}, {}
    for at, eq, name in body:gmatch('()\\n(==+)%s*(.-)%s*==+') do
      if #name < 160 and not name:find('\\n', 1, true) then hp[#hp + 1] = at; hn[#hn + 1] = plain(unesc(name)) end
    end
    local h = 0
    local function section(at)
      while hp[h + 1] and hp[h + 1] < at do h = h + 1 end
      return h == 0 and '' or hn[h]
    end
    E.extend()
    for at, ns, name, stop in body:gmatch('()%[%[%s*(%a+)%s*:%s*([^|%]%[\\]+)()', from) do
      if FILE_NS[ns:lower()] then
        -- to the brackets that close it: a caption holds links of its own
        local depth, i, rest = 1, stop, nil
        for _ = 1, 40 do
          local a = body:find('[%[%]]', i)
          if not a or a - stop > 3000 then break end
          local two = body:sub(a, a + 1)
          if two == '[[' then depth = depth + 1; i = a + 2
          elseif two == ']]' then
            depth = depth - 1; i = a + 2
            if depth == 0 then rest = body:sub(stop, a - 1); break end
          else i = a + 1 end
        end
        if rest then add_pic(name, rest, section(at), at) end
      end
    end
    -- <gallery>: a file on each line, its caption after a bar
    h = 0
    for at, inner in body:gmatch('()<gallery[^>]*>(.-)</gallery>', from) do
      for line in (inner .. '\\n'):gmatch('(.-)\\n') do
        local ns, name, cap = line:match('^%s*(%a+)%s*:%s*([^|]+)|?(.*)$')
        if ns and FILE_NS[ns:lower()] then add_pic(name, cap ~= '' and ('|' .. cap) or nil, section(at), at) end
      end
    end
    table.sort(D.pics, function(a, b) return (a.at or 0) < (b.at or 0) end)
    infobox(body, from)
    E.extend()
    local n = 0
    for target, shown, tail in body:gmatch('%[%[([^%[%]|]+)|?([^%[%]|]*)%]%](%a*)', from) do
      local ns = target:match('^%s*:?%s*(%a[%a%-]*):%S')
      if target:sub(1, 1) ~= ':' and not (ns and (OTHER_NS[ns:lower()] or FILE_NS[ns:lower()])) and not target:find('{{', 1, true) then
        local t = up1(unesc(target):gsub('#.*$', ''))
        add_link(plain(unesc(shown ~= '' and shown or target)) .. tail, t)
      end
      n = n + 1
      if n % 200 == 0 then E.extend() end
    end
    return true
  end

  ---------------------------------------------------------------- kept beside the article

  local function side(file) return 'm' .. file:sub(2) end
  local function pic_name(file, k) return 'p' .. file:sub(2, -5) .. '_' .. k .. '.img' end
  function R.forget(file)
    pcall(function() ctx.storage:remove(side(file)) end)
    for k = 1, KEEP do pcall(function() ctx.storage:remove(pic_name(file, k)) end) end
  end
  local function save()
    if not D.file then return end
    local out = {}
    for _, p in ipairs(D.pics) do
      if p.w then out[#out + 1] = table.concat({ p.lead and 'I' or 'P', esc(p.file), esc(p.cap), esc(p.sec), p.w, p.h, p.ow, p.url }, '\t') end
    end
    for _, x in ipairs(D.facts) do out[#out + 1] = 'F\t' .. esc(x[1]) .. '\t' .. esc(x[2]) end
    for _, l in pairs(D.index) do for _, x in ipairs(l) do out[#out + 1] = 'L\t' .. esc(x.p) .. '\t' .. esc(x.t) end end
    kit.write(side(D.file), 'v1\n' .. table.concat(out, '\n') .. '\n')
  end
  local function load()
    local s = D.file and kit.read(side(D.file))
    if not s or s:sub(1, 3) ~= 'v1\n' then return false end
    for line in s:gmatch('([^\n]+)\n') do
      local p, t = line:match('^L\t([^\t]+)\t([^\t]+)$')
      local fl, fv = line:match('^F\t([^\t]+)\t([^\t]+)$')
      if fl then D.facts[#D.facts + 1] = { fl, fv }
      elseif p then add_link(p, t)
      else
        local kind, f, cap, sec, w, h, ow, url = line:match('^([PI])\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(%d+)\t(%d+)\t(%d+)\t(%S+)$')
        if f then D.pics[#D.pics + 1] = { file = f, cap = cap, sec = sec, w = tonumber(w), h = tonumber(h), ow = tonumber(ow), url = url, lead = kind == 'I' } end
      end
    end
    by_section()
    return true
  end

  ---------------------------------------------------------------- an article comes and goes

  function R.close()
    seq = seq + 1
    if D then for _, p in ipairs(D.pics) do free(p) end; if D.big then free(D.big) end end
    D = nil
  end

  -- lead: the article's own picture { file, url, w, h }, which came with the text
  function R.begin(title, lang, file, lead)
    R.close()
    D = { title = title, lang = lang, file = file, index = {}, nlinks = 0, pics = {}, bysec = {}, facts = {} }
    D.done = load()
    if not D.done and lead then
      D.pics[1] = { file = lead.file, cap = '', sec = '', w = lead.w, h = lead.h, ow = lead.w, url = lead.url, lead = true }
      by_section()
    end
  end

  local function sizes(mine)
    local ask, n, len = {}, 0, 0
    for _, p in ipairs(D.pics) do
      if not p.asked and n < 24 and len < 1500 then ask[#ask + 1] = 'File:' .. p.file; p.asked = true; n = n + 1; len = len + #p.file + 10 end
    end
    local function finish()
      local keep = {}
      for _, p in ipairs(D.pics) do if p.w then keep[#keep + 1] = p end end
      D.pics = keep
      by_section(); save()
      D.done = true
      E.changed()
    end
    if n == 0 then finish(); return end
    E.api({ action = 'query', prop = 'imageinfo', iiprop = 'url|size', iiurlwidth = '330', titles = table.concat(ask, '|') }, function(data)
      if mine ~= seq or not D then return end
      local by = {}
      for _, p in ipairs(D.pics) do by[p.file] = p end
      for _, pg in ipairs(data and data.query and data.query.pages or {}) do
        local ii = type(pg.imageinfo) == 'table' and pg.imageinfo[1]
        local name = tostring(pg.title or ''):gsub('^[^:]*:', '')
        local p = by[up1(name)]
        local w, h, ow = ii and tonumber(ii.thumbwidth), ii and tonumber(ii.thumbheight), ii and tonumber(ii.width)
        -- icons, rules and signatures stay out
        if p and w and h and w >= 100 and h >= 60 and w < h * 6 and type(ii.thumburl) == 'string' then
          p.w, p.h, p.ow, p.url = w, h, ow or w, (ii.thumburl:gsub('%?.*$', ''))
        end
      end
      if data then sizes(mine) else finish() end
    end, D.lang)
  end

  -- ask what the text leaves out
  function R.fetch()
    if not D or D.done or D.asked then return end
    D.asked = true
    local mine = seq
    E.api({ action = 'query', prop = 'revisions', rvprop = 'content', rvslots = 'main', redirects = '1', titles = D.title }, function(data, err, body)
      if mine ~= seq or not D or type(body) ~= 'string' then return end
      if not parse(body) then return end
      local cut = not body:match('}%s*$')
      local function pics()
        if E.pics() then sizes(mine) else D.pics = {}; by_section(); E.changed() end       -- not kept: pictures may be wanted later
      end
      if not cut then pics(); return end
      -- the answer stopped short: the rest of the links by their titles
      E.api({ action = 'query', prop = 'links', plnamespace = '0', pllimit = '500', redirects = '1', titles = D.title }, function(d2)
        if mine ~= seq or not D then return end
        local pg = d2 and d2.query and d2.query.pages and d2.query.pages[1]
        for _, l in ipairs(pg and pg.links or {}) do
          local t = tostring(l.title)
          local shown = t:gsub(' %b()$', '')
          add_link(shown, t); add_link((shown:gsub('^%u', string.lower)), t)
        end
        pics()
      end, D.lang)
    end, D.lang)
  end

  ---------------------------------------------------------------- in the text

  -- the places in the text that lead somewhere: { a, b, t }, each target once
  function R.spans(text)
    local out, used, past, n = {}, {}, 0, 0
    if not D or D.nlinks == 0 then return out end
    for from, para in (text .. '\n'):gmatch('()([^\n]*)\n') do
      if para:sub(1, 1) ~= '=' then
        for at, word in para:gmatch('()([^ \t]+)') do
          local o = from + at - 1
          n = n + 1
          if n % 1500 == 0 then E.extend() end
          if o > past then
            local key, lead = bare(word)
            local l = D.index[key] or D.index[(key:gsub("'s$", ''):gsub('’s$', ''))] or D.index[key:match('^(.-)%-') or '']
            local best
            for _, x in ipairs(l or {}) do
              local a = o + lead
              if not used[x.t] and (not best or #x.p > #best.p) and text:sub(a, a + #x.p - 1) == x.p then
                local nb = text:byte(a + #x.p) or 32
                if not (nb >= 48 and nb <= 57 or nb >= 65 and nb <= 90 or nb >= 97 and nb <= 122 or nb >= 195 and nb < 226) then best = x end
              end
            end
            if best then
              used[best.t] = true
              out[#out + 1] = { a = o + lead, b = o + lead + #best.p - 1, t = best.t }
              past = o + lead + #best.p - 1
            end
          end
        end
      end
    end
    return out
  end

  -- the links on a line, as { x0, x1, t } from the line's left; ln.wo holds each word's place
  function R.on_line(ln, spans, width)
    if ln.lks == spans then return ln.lk end
    ln.lks, ln.lk = spans, {}
    if not ln.wo or #spans == 0 then return ln.lk end
    local first, words = ln.wo[1], {}
    for at, w in ln.s:gmatch('()([^ ]+)') do words[#words + 1] = { at = at, n = #w, o = ln.wo[#words + 1] } end
    local lastw = words[#words]
    if not lastw or not lastw.o then return ln.lk end
    local last = lastw.o + lastw.n - 1
    local lo, hi = 1, #spans + 1
    while lo < hi do local m = (lo + hi) // 2; if spans[m].b < first then lo = m + 1 else hi = m end end
    for k = lo, #spans do
      local sp = spans[k]
      if sp.a > last then break end
      local p0, p1
      for _, w in ipairs(words) do
        if w.o and w.o <= sp.b and w.o + w.n - 1 >= sp.a then
          p0 = p0 or (w.at + math.max(0, sp.a - w.o))
          p1 = w.at + math.min(w.n - 1, sp.b - w.o)
        end
      end
      if p0 then ln.lk[#ln.lk + 1] = { x0 = width(ln.f, ln.s:sub(1, p0 - 1)), x1 = width(ln.f, ln.s:sub(1, p1)), t = sp.t } end
    end
    return ln.lk
  end

  function R.facts() return D and D.facts or {} end
  function R.section(name) return D and E.pics() and D.bysec[name] or nil end
  function R.pics() return D and E.pics() and D.pics or {} end

  ---------------------------------------------------------------- the pictures themselves

  local function decode(bytes, w, h)
    local ok, img = pcall(function() return ctx.image:decode(bytes, { max_w = w, max_h = h }) end)
    return ok and img or nil
  end
  local function sized(p, w)
    if p.ow <= w then return p.url end
    return (p.url:gsub('/%d+px%-', '/' .. w .. 'px-'))
  end

  -- the pictures on the page shown: these are loaded, any other is let go
  function R.show(list)
    if not D then return end
    local on = {}
    for k, p in ipairs(list) do if k <= 6 then on[p] = true end end
    for _, p in ipairs(D.pics) do p.on = on[p]; if not p.on then free(p) end end
    for _, p in ipairs(list) do
      if p.on and not p.state then
        local mine, w, h = seq, R.size(p)
        local kept = D.file and p.k <= KEEP and kit.read(pic_name(D.file, p.k))
        local img = kept and decode(kept, w, h)
        if img then p.img, p.state = img, 'ok'
        else
          p.state = 'wait'
          local file = D.file
          local function got(bytes, small)
            if mine ~= seq then return end
            local im = bytes and p.on and p.state == 'wait' and decode(bytes, w, h)
            if bytes and file and p.k <= KEEP and (im or not p.on) then kit.write(pic_name(file, p.k), bytes) end
            if im then p.img, p.state = im, 'ok'
            elseif not p.on then p.state = nil
            elseif not small and p.ow > 250 then E.get(sized(p, 250), function(b2) got(b2, true) end); return
            else p.state = 'bad' end
            E.refresh()
          end
          E.get(p.url, function(bytes) got(bytes, false) end)
        end
      end
    end
  end
  -- for an article saved unread: its first pictures onto the card, one after another
  function R.keep_pics(done)
    local mine, k = seq, 0
    local function next_pic()
      if mine ~= seq or not D then return end
      k = k + 1
      local p = D.pics[k]
      if not p or k > KEEP then done(); return end
      if not p.url or kit.read(pic_name(D.file, k)) then next_pic(); return end
      E.get(p.url, function(bytes)
        if mine == seq and D and bytes then kit.write(pic_name(D.file, k), bytes) end
        next_pic()
      end)
    end
    next_pic()
  end
  function R.retry(p) p.state = nil end

  -- full screen: the 500-pixel copy, the one in the text until it is there
  function R.big(p, w, h)
    if not D then return nil end
    if D.big and D.big.p == p then return D.big end
    if D.big then free(D.big) end
    for _, x in ipairs(D.pics) do x.on = false; free(x) end
    local b = { p = p }
    D.big = b
    local mine = seq
    local function got(bytes, step)
      if mine ~= seq or D.big ~= b then return end
      b.img = bytes and decode(bytes, w, h)
      if b.img then b.state = 'ok'
      elseif step == 1 then E.get(p.url, function(b2) got(b2, 2) end); return
      else b.state = 'bad' end
      E.refresh()
    end
    b.state = 'wait'
    local kept = D.file and p.k <= KEEP and kit.read(pic_name(D.file, p.k))
    if kept then b.img = decode(kept, w, h) end
    E.get(sized(p, 500), function(bytes)
      if mine ~= seq or D.big ~= b then return end
      if not bytes and b.img then b.state = 'ok'; E.refresh(); return end       -- no Wi-Fi: the kept one
      if b.img then local old = b.img; b.img = nil; pcall(function() old:release() end) end
      got(bytes, 1)
    end)
    return b
  end
  function R.big_close() if D and D.big then free(D.big); D.big = nil end end

  if rawget(_G, '__TEST') then R.doc = function() return D end; R.plain, R.bare = plain, bare end
  return R
end

M.bare = bare
return M
