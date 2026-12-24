-- Wikipedia reader for XTOS Licorice, API 2.33 (uses tools/gamekit). Needs Wi-Fi.
-- Highlights and notes (tools/gamekit/highlights.lua): a long press on a word starts one;
-- every highlight and note also goes to Public/MyClippings.txt.
--
-- Search, a random article, or one read before (kept for offline reading). Articles come as
-- plain text from the MediaWiki API of the chosen language's Wikipedia (the TextExtracts
-- "explaintext" extract: sections marked "== Heading =="), are laid out with the system fonts
-- and paged with taps, swipes or the side buttons; a long article in parts of about 20 KB
-- (Next past a part's last page fetches the next one). Languages: a list of common ones written in
-- Latin script (the reader's fonts may not carry other scripts) and any other code typed in.
--
-- Links and pictures (src/rich.lua) come after the text, from the article's wikitext: a tap on an
-- underlined word opens that article, Back returns to the one before; a tap on a picture shows it large;
-- the page number opens the contents.
--
-- Requests go one at a time (the host answers one at a time) and Wi-Fi is kept up while the app
-- is used, as in the RSS app.
--
-- Offline packs (made on a computer with wiki2pack.py, copied into XTApps/wikipedia/files/):
-- <prefix>_info.txt, <prefix>_shards.tsv ("file<TAB>first title<TAB>last title<TAB>count") and
-- <prefix>_a000.txt ... with "title<TAB>text" lines sorted by title (ASCII letters folded). With a
-- pack on the card the app opens on a list of sources: Online and each pack. Search in a pack
-- goes by the start of the title: the shard list points to the one file to read.

local W, H = kit.W, kit.H
local TOP = 64
local TEXT_MAX = 20000                 -- an article is read in parts this big (the device has ~1 MB for Lua)
local DECODE_MAX = 100000              -- bigger answers are not given to the JSON decoder
local HISTORY_MAX = 30
local UA = 'XteinkLicoriceWikipedia/1.0 (https://github.com/omer-faruq/touch-licorice-apps)'
local LANGS = {
  { 'en', 'English' }, { 'simple', 'Simple English' }, { 'tr', 'Türkçe' }, { 'de', 'Deutsch' },
  { 'fr', 'Français' }, { 'es', 'Español' }, { 'it', 'Italiano' }, { 'nl', 'Nederlands' },
  { 'pt', 'Português' }, { 'pl', 'Polski' }, { 'sv', 'Svenska' },
}
local SIZES = {
  small = { head = 'medium', body = 'small' },
  medium = { head = 'large', body = 'medium' },
  large = { head = 'large', body = 'large' },
}
local SIZE_ORDER = { 'medium', 'large', 'small' }

local cfg = { lang = 'en', size = 'medium', pics = true }
local screen = 'home'                  -- sources | home | results | article | history | saved | toc | pic | facts
local packs = {}                       -- offline packs: { key, name, articles, shards = { { file, lo, hi, count } } }
local source = nil                     -- the pack in use; nil: online
local results, results_q, results_top = {}, '', 1
local art = { title = '', lines = {}, starts = { 1 }, page = 1, pages = 1 }
local HL, HLX = nil, {}                -- highlights: the module and this app's side (defined below)
local history = {}                     -- { { title, lang, file } ... } newest first
local status, loading = nil, nil
local ERR = nil
local RESULT_ROWS = 8
local RICH                             -- links and pictures (rich.lua)
local X = { stack = {}, spans = {}, toc = {}, saved = {} }   -- the articles to go back to, the links and headings of this one

local function short(s, n) return kit.short(tostring(s or ''), n) end
local function refresh() kit.refresh() end
local function HL_fit(v) return kit.short(v, 46) end

------------------------------------------------------------------ settings and storage

local function load_cfg()
  local t = kit.kv(kit.read('settings.txt'))
  if t.lang and t.lang:match('^[a-z%-]+$') then cfg.lang = t.lang end
  if SIZES[t.size or ''] then cfg.size = t.size end
  cfg.pics = t.pics ~= '0'
end
local function save_cfg() kit.write('settings.txt', 'lang=' .. cfg.lang .. '\nsize=' .. cfg.size .. '\npics=' .. (cfg.pics and '1' or '0')) end
local function lang_name(code)
  for _k, l in ipairs(LANGS) do if l[1] == code then return l[2] end end
  return code
end

local function load_history()
  history = {}
  for line in ((kit.read('history.txt') or '') .. '\n'):gmatch('([^\n]*)\n') do
    local lang, file, title = line:match('^([^\t]+)\t([^\t]+)\t(.+)$')
    if lang then history[#history + 1] = { lang = lang, file = file, title = title } end
  end
end
local function save_history()
  local out = {}
  for _k, h in ipairs(history) do out[#out + 1] = h.lang .. '\t' .. h.file .. '\t' .. h.title end
  kit.write('history.txt', table.concat(out, '\n'))
end

-- a file name for an article: its language and two hashes of its title. Every value stays
-- below 2^30: the reader's Lua may have 32-bit numbers (a 2^32 modulus there turned the hash
-- into a float that string.format('%x') refused: "bad argument").
local function article_file(lang, title)
  local h1, h2 = 5381, 7
  for i = 1, #title do
    local b = title:byte(i)
    h1 = (h1 * 33 + b) % 16777213
    h2 = (h2 * 31 + b) % 16777199
  end
  return 'a_' .. (lang:gsub('%-', '')) .. '_' .. string.format('%06x%06x', h1, h2) .. '.txt'
end

-- saved for later: the same files, in a list of their own
function X.load_saved()
  X.saved = {}
  for line in ((kit.read('later.txt') or '') .. '\n'):gmatch('([^\n]*)\n') do
    local lang, file, title = line:match('^([^\t]+)\t([^\t]+)\t(.+)$')
    if lang then X.saved[#X.saved + 1] = { lang = lang, file = file, title = title } end
  end
end
function X.write_saved()
  local out = {}
  for _, h in ipairs(X.saved) do out[#out + 1] = h.lang .. '\t' .. h.file .. '\t' .. h.title end
  kit.write('later.txt', table.concat(out, '\n'))
end
function X.is_saved(file) for k, h in ipairs(X.saved) do if h.file == file then return k end end end
-- an article's files go when neither list has it
function X.drop(file)
  if file:sub(1, 2) ~= 'a_' or X.is_saved(file) then return end
  for _, h in ipairs(history) do if h.file == file then return end end
  pcall(function() ctx.storage:remove(file) end)
  RICH.forget(file)
end

-- an article read from a pack: listed under Read before, read again from the pack
local function remember_offline(pack, title, file)
  for k = #history, 1, -1 do if history[k].title == title and history[k].lang == pack.key then table.remove(history, k) end end
  table.insert(history, 1, { lang = pack.key, file = file, title = title })
  while #history > HISTORY_MAX do
    local old = table.remove(history)
    X.drop(old.file)
  end
  save_history()
end

local function remember(lang, title, text)
  local file = article_file(lang, title)
  kit.write(file, title .. '\n' .. text)
  for k = #history, 1, -1 do if history[k].file == file then table.remove(history, k) end end
  table.insert(history, 1, { lang = lang, file = file, title = title })
  while #history > HISTORY_MAX do
    local old = table.remove(history)
    X.drop(old.file)
  end
  save_history()
end

------------------------------------------------------------------ offline packs

local function sread(name)
  local ok, t = pcall(function() return ctx.storage:read(name) end)
  return (ok and type(t) == 'string') and t or nil
end
-- a pack file from the app's user folder (ctx.files, API 2.9: AppFiles/<app_id>, where the user
-- copies packs), read 64 KB at a time; a host that hands back the whole file at once is fine too
local function fread(name)
  local F = ctx.files
  if not F then return nil end
  local ok, t = pcall(function()
    if not F:exists(name) then return nil end
    local parts, off = {}, 0
    for _i = 1, 64 do
      local piece = F:read(name, off, 65536)
      if type(piece) ~= 'string' or piece == '' then break end
      parts[#parts + 1] = piece
      off = off + #piece
      if #piece ~= 65536 then break end
    end
    return table.concat(parts)
  end)
  return (ok and type(t) == 'string' and t ~= '') and t or nil
end
-- packs live in the user folder; older ones copied into the private files still work
local function pread(name) return fread(name) or sread(name) end
local function pack_names()
  local seen, out = {}, {}
  local okf, files = pcall(function() return ctx.files:list() end)
  for _k, f in ipairs((okf and type(files) == 'table') and files or {}) do
    local n = type(f) == 'table' and f.name or f
    if type(n) == 'string' and not seen[n] then seen[n] = true; out[#out + 1] = n end
  end
  local oks, names = pcall(function() return ctx.storage:list() end)
  for _k, n in ipairs((oks and type(names) == 'table') and names or {}) do
    if type(n) == 'string' and not seen[n] then seen[n] = true; out[#out + 1] = n end
  end
  return out
end
local function unesc(t)
  return (t:gsub('\\(.)', function(ch) if ch == 'n' then return '\n' elseif ch == 't' then return '\t' end return ch end))
end
local function fold(t) return (t:gsub('%u', string.lower)) end   -- ASCII letters only, as wiki2pack.py sorts

local function find_packs()
  packs = {}
  local names = pack_names()
  table.sort(names)
  for _k, n in ipairs(names) do
    local pre = n:match('^(%a+)_shards%.tsv$')
    if pre then
      local info = kit.kv(pread(pre .. '_info.txt'))
      local pack = { key = pre, name = info.name or pre, articles = tonumber(info.articles) or 0, shards = {} }
      for line in ((pread(n) or '') .. '\n'):gmatch('([^\n]*)\n') do
        local file, lo, hi, cnt = line:match('^([^\t]+)\t([^\t]*)\t([^\t]*)\t(%d+)$')
        if file then pack.shards[#pack.shards + 1] = { file = file, lo = fold(unesc(lo)), hi = fold(unesc(hi)), count = tonumber(cnt) } end
      end
      if #pack.shards > 0 then packs[#packs + 1] = pack end
    end
  end
end
local function pack_by_key(key) for _k, p in ipairs(packs) do if p.key == key then return p end end end

-- one pack file in memory at a time (they are at most ~150 KB)
local shard_cache = { file = nil, text = nil }
local function shard_text(file)
  if shard_cache.file ~= file then
    shard_cache.file, shard_cache.text = nil, nil
    shard_cache.text = pread(file)
    shard_cache.file = shard_cache.text and file or nil
  end
  return shard_cache.text
end

-- titles of the pack starting with q (letters folded), at most 24, with the start of their text
local function pack_search(pack, q)
  local key, out = fold(q), {}
  local lo, hi = 1, #pack.shards
  while lo < hi do                                -- the last file whose first title is <= key
    local mid = (lo + hi + 1) // 2
    if pack.shards[mid].lo <= key then lo = mid else hi = mid - 1 end
  end
  for k = lo, math.min(#pack.shards, lo + 1) do
    local file = pack.shards[k].file
    for t, text in (shard_text(file) or ''):gmatch('([^\t\n]+)\t([^\n]*)\n') do
      local f = fold(t)
      if f:sub(1, #key) == key then
        out[#out + 1] = { title = unesc(t), snippet = (unesc(text:sub(1, 120)):gsub('\n', ' ')), file = file }
        if #out >= 24 then return out end
      elseif f > key and #out > 0 then
        return out
      end
    end
  end
  return out
end

-- the text of a title in a pack file
local function pack_article(file, title)
  for t, text in (shard_text(file) or ''):gmatch('([^\t\n]+)\t([^\n]*)\n') do
    if unesc(t) == title then return unesc(text) end
  end
end

------------------------------------------------------------------ network (as in the RSS app)

local WIFI_KEEP_MS = 5 * 60 * 1000
local wifi_kept_at = nil
local function keep_wifi(force)
  local t = kit.now_ms()
  if not force and t and wifi_kept_at and t - wifi_kept_at < 30000 then return end
  wifi_kept_at = t
  pcall(function() ctx.net:keep_wifi(WIFI_KEEP_MS) end)
end

local net_queue, net_active = {}, nil
local net_pump
local function net_finish(job, resp, err)
  if job.done then return end
  job.done = true
  if net_active == job then net_active = nil end
  if not net_active and #net_queue == 0 then loading = nil end
  -- an error while handling the answer (memory, say) is shown instead of closing the app
  local ok, e = pcall(job.on_result, resp, err)
  if not ok then status = 'Error: ' .. short(e, 40) end
  net_pump()
  refresh()
end
net_pump = function()
  if net_queue.waiting then return end
  if net_active or #net_queue == 0 then return end
  local job = table.remove(net_queue, 1)
  net_active, job.since, loading = job, kit.now_ms(), job.label
  local why
  local ok, err = pcall(function()
    local h, w = ctx.net:request(job.opts, function(c, resp) net_finish(job, resp, nil) end)
    job.handle, why = h, w
  end)
  if not ok then net_finish(job, nil, short(err, 60)); return end
  if not job.handle then net_queue.refused(job, why) end
end

-- One request at a time, and a cancelled one holds the host's slot for a second or two (contract
-- section 14): a request started then is "busy". It waits first in the queue and is asked again
-- every 600 ms, up to 15 times; any other refusal fails at once.
net_queue.refused = function(job, why)
  net_active = nil
  if why == 'busy' and (job.tries or 0) < 15 then
    local okt, t = pcall(function()
      return ctx:after(600, function()
        net_queue.waiting = nil
        net_pump()
        refresh()
      end)
    end)
    if okt and t then
      job.tries = (job.tries or 0) + 1
      table.insert(net_queue, 1, job)
      net_queue.waiting = true
      return
    end
  end
  net_finish(job, nil, tostring(why or 'could not ask'))
end
local function busy()
  if net_active then
    local t = kit.now_ms()
    if t and net_active.since and t - net_active.since > net_active.timeout then
      if net_active.handle then pcall(function() net_active.handle:cancel() end) end
      net_finish(net_active, nil, 'no answer within ' .. net_active.timeout // 1000 .. ' s')
    end
  end
  return net_active ~= nil or #net_queue > 0
end

local function urlenc(s)
  return (tostring(s):gsub('[^%w%-%._~]', function(c) return string.format('%%%02X', c:byte()) end))
end

-- GET the API of the chosen Wikipedia with these parameters; on_done(data), or on_done(nil, err)
-- and the raw body when it came but did not decode (see part_from)
local function submit(job)
  local at = #net_queue + 1
  if not job.quiet then for k, j in ipairs(net_queue) do if j.quiet then at = k; break end end end
  table.insert(net_queue, at, job)
  if not job.quiet and net_active and net_active.quiet then loading = job.label end
  net_pump()
end
-- o: lang, quiet (nothing on the screen, asked after the rest), raw (the answer as it came)
local function api(params, label, on_done, o)
  o = o or {}
  local q = { 'format=json', 'formatversion=2', 'utf8=1' }
  for k, v in pairs(params) do q[#q + 1] = k .. '=' .. urlenc(v) end
  table.sort(q)
  local url = 'https://' .. (o.lang or cfg.lang) .. (o.site or '.wikipedia.org') .. '/w/api.php?' .. table.concat(q, '&')
  keep_wifi()
  submit({
    quiet = o.quiet,
    opts = { url = url, method = 'GET', headers = { ['User-Agent'] = UA, ['Api-User-Agent'] = UA }, timeout_ms = 30000 },
    label = label, timeout = 30000,
    on_result = function(resp, err)
      if err then on_done(nil, err); return end
      if type(resp) ~= 'table' then on_done(nil, 'no response'); return end
      local code = tonumber(resp.status) or tonumber(resp.code)
      if code and code >= 400 then on_done(nil, 'HTTP ' .. code); return end
      if type(resp.body) ~= 'string' then on_done(nil, tostring(resp.error or 'empty answer')); return end
      if o.raw then on_done(nil, nil, resp.body); return end
      if #resp.body > DECODE_MAX then on_done(nil, 'too big to decode', resp.body); return end
      local ok, data = pcall(function() return ctx.json:decode(resp.body) end)
      if not ok or type(data) ~= 'table' then on_done(nil, 'not JSON: ' .. short(resp.body, 30), resp.body); return end
      if type(data.error) == 'table' then on_done(nil, tostring(data.error.info or data.error.code)); return end
      on_done(data)
    end,
  })
end
-- a picture's bytes; on_done(nil) when it did not come
local function get_bytes(url, on_done)
  keep_wifi()
  submit({
    quiet = true, timeout = 20000,
    opts = { url = url, method = 'GET', headers = { ['User-Agent'] = UA, ['Accept'] = 'image/jpeg,image/png' }, timeout_ms = 20000 },
    on_result = function(resp)
      local code = type(resp) == 'table' and (tonumber(resp.status) or tonumber(resp.code)) or 0
      on_done(type(resp) == 'table' and code < 400 and type(resp.body) == 'string' and #resp.body > 60 and resp.body or nil)
    end,
  })
end

------------------------------------------------------------------ article layout

-- word widths, remembered while one part is laid out (at most 800 words: memory)
local measure_cache, measure_n = {}, 0
local function measure(font, s)
  local mine = measure_cache[font]
  if not mine then mine = {}; measure_cache[font] = mine end
  local w = mine[s]
  if w then return w end
  w = kit.width(font, s)
  if measure_n > 800 then mine = {}; measure_cache, measure_n = { [font] = mine }, 0 end
  mine[s], measure_n = w, measure_n + 1
  return w
end

-- base (optional): the byte offset of para in the article's text; each line then carries the
-- offset of each of its words (wo) and the document (dk), for highlights
local function wrap_para(out, para, fname, width, base, dk)
  local font = kit.font(fname)
  local lh = kit.line_h(fname)
  local function push(s, wo) out[#out + 1] = { s = s, f = fname, h = lh + 2, wo = wo, dk = wo and dk or nil } end
  local line, lw, wo = '', 0, base and {} or nil
  local space_w = measure(font, ' ')
  for at, word in para:gmatch('()([^ \t]+)') do
    local off = base and (base + at - 1)
    local ww = measure(font, word)
    if ww > width then
      if line ~= '' then push(line, wo); line, lw = '', 0 end
      local piece, pstart = '', off
      for ch in word:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
        if measure(font, piece .. ch) > width then
          push(piece, base and { pstart } or nil)
          pstart = pstart and (pstart + #piece)
          piece = ch
        else piece = piece .. ch end
      end
      line, lw, wo = piece, measure(font, piece), base and { pstart } or nil
    elseif line == '' then line, lw, wo = word, ww, base and { off } or nil
    elseif lw + space_w + ww <= width then
      line, lw = line .. ' ' .. word, lw + space_w + ww
      if wo then wo[#wo + 1] = off end
    else push(line, wo); line, lw, wo = word, ww, base and { off } or nil end
  end
  if line ~= '' then push(line, wo) end
end

-- part: which part of a long article this is (highlights are kept per part)
local function layout(title, text, part)
  measure_cache, measure_n = {}, 0
  local S = SIZES[cfg.size]
  local out = {}
  local where = source and source.key or art.lang or cfg.lang
  local dk = 'w' .. where .. ':' .. title .. ((part or 1) > 1 and ('#' .. part) or '')
  local placed = {}
  local function gap(h) out[#out + 1] = { s = '', f = 'small', h = h } end
  wrap_para(out, title, 'large', W - 24)
  out[#out + 1] = { s = '', f = 'small', h = 10, rule = true }
  gap(6)
  local function figure(p)
    local w, h = RICH.size(p)
    local cap = {}
    if p.cap ~= '' then
      for k, l in ipairs(kit.wrap(p.cap, 'small', W - 64)) do
        if k == 4 then cap[3] = kit.drop_last(cap[3]) .. '…'; break end
        cap[k] = l
      end
    end
    out[#out + 1] = { s = '', f = 'small', h = h + 14 + #cap * 22 + 8, pic = p, pw = w, ph = h, cap = cap }
  end
  local wait = {}                                -- the section's pictures, one after each paragraph
  local function section(name)
    for _, p in ipairs(wait) do figure(p) end
    wait = {}
    if placed[name] then return end
    placed[name] = true
    for _, p in ipairs(RICH.section(name) or {}) do if p.lead then figure(p) else wait[#wait + 1] = p end end
  end
  X.toc = {}
  if (part or 1) == 1 then
    section('')
    if #RICH.facts() > 0 then out[#out + 1] = { s = '', f = 'small', h = 58, facts = true } end
  end
  X.spans = RICH.spans(text)
  for at, para in (text .. '\n'):gmatch('()([^\n]*)\n') do
    local level, head = para:match('^(=+)%s*(.-)%s*=+$')
    if level then
      section(head)
      gap(8)
      X.toc[#X.toc + 1] = { s = head, level = #level, ln = #out + 1 }
      out[#out].head = true
      wrap_para(out, head, #level <= 2 and S.head or S.body, W - 24, at + (para:find(head, 1, true) or 1) - 1, dk)
      if #level > 2 then out[#out].bold = true end
      gap(4)
    elseif para:match('%S') then
      wrap_para(out, para, S.body, W - 24, at, dk)
      gap(8)
      if wait[1] then figure(table.remove(wait, 1)) end
    end
  end
  for _, p in ipairs(wait) do figure(p) end
  if HL then
    local pk = pack_by_key(where)
    HL.doc(dk, { text = text, title = title .. ((part or 1) > 1 and (', part ' .. part) or ''), kind = 'article',
      site = pk and pk.name or ('Wikipedia ' .. where),
      pct = function(o) return #text > 0 and math.floor((o - 1) * 100 / #text) or 0 end })
  end
  art.title, art.lines, art.starts, art.text = title, out, { 1 }, text   -- the text: for the snapshot (RES)
  local avail, used, i = H - TOP - 60, 0, 1
  while i <= #out do
    local ln = out[i]
    if used + ln.h > avail and used > 0 then
      -- a picture that does not fit goes on to the next page: the text after it fills this one
      local n, room = 0, avail - used
      if ln.pic then
        while out[i + n + 1] and not out[i + n + 1].pic and not out[i + n + 1].head and out[i + n + 1].h <= room do n = n + 1; room = room - out[i + n].h end
      end
      if n > 0 then
        table.remove(out, i); table.insert(out, i + n, ln)
        for _, t in ipairs(X.toc) do if t.ln > i and t.ln <= i + n then t.ln = t.ln - 1 end end
        i = i + n
      end
      art.starts[#art.starts + 1] = i; used = 0
    end
    used = used + out[i].h
    i = i + 1
  end
  art.pages, art.page = #art.starts, 1
end

-- the pictures of the page on the screen, and the page a place in the text is on
function X.show()
  local list = {}
  for i = art.starts[art.page] or 1, (art.starts[art.page + 1] or (#art.lines + 1)) - 1 do
    if art.lines[i].pic then list[#list + 1] = art.lines[i].pic end
  end
  RICH.show(list)
end
function X.place()
  for i = art.starts[art.page] or 1, #art.lines do if art.lines[i].wo then return art.lines[i].wo[1] end end
  return 1
end
function X.page_of(off)
  local pg = 1
  for k, i in ipairs(art.starts) do
    local o
    for j = i, (art.starts[k + 1] or (#art.lines + 1)) - 1 do if art.lines[j].wo then o = art.lines[j].wo[1]; break end end
    if o and o > off then break end
    if o then pg = k end
  end
  return pg
end
-- laid out again in the same place: links and pictures have come, or the text size changed
function X.again()
  if screen ~= 'article' and screen ~= 'toc' or type(art.text) ~= 'string' then return end
  if X.panel or HL.selecting() or HL.going() or HL.box() or HL.editing() then X.later = true; return end
  X.later = nil
  local off, first = X.place(), art.page == 1
  layout(art.title, art.text, art.part)
  art.page = first and 1 or X.page_of(off)
  X.show()
end

local function show_article(title, text)
  layout(title, text, 1)
  art.part, art.more, art.offs = 1, false, { 0 }
  screen, status = 'article', nil
  X.show()
end

------------------------------------------------------------------ actions

-- A JSON string value read straight from the text after `"key":"` (from position `from`),
-- unescaped: `skip` bytes are passed over, then at most `max` bytes are kept. For answers the
-- host's JSON decoder gives up on (a long article: tr "Mustafa Kemal Atatürk" is 172 KB) or that
-- arrived cut short. Returns the text and how it ended: 'end' (the closing quote), 'max' (more
-- follows) or 'cut' (the answer stops inside the string).
local function json_string(body, key, from, skip, max)
  local _s, e = body:find('"' .. key .. '"%s*:%s*"', from or 1)          -- keys are plain words
  if not e then return nil end
  skip, max = skip or 0, max or math.huge
  local out, pos, kept, i = {}, 0, 0, e + 1
  local function emit(seg)
    local n = #seg
    if pos + n > skip and kept < max then
      local piece = (pos < skip) and seg:sub(skip - pos + 1) or seg
      if kept + #piece > max then piece = piece:sub(1, max - kept) end     -- never more than max
      out[#out + 1] = piece
      kept = kept + #piece
    end
    pos = pos + n
  end
  while true do
    local j = body:find('[\\"]', i)
    if not j then emit(body:sub(i)); return table.concat(out), 'cut' end
    emit(body:sub(i, j - 1))
    if kept >= max then break end
    if body:byte(j) == 34 then return table.concat(out), 'end' end
    local x = body:sub(j + 1, j + 1)
    if x == 'n' then emit('\n')
    elseif x == 't' then emit(' ')
    elseif x == 'u' then
      local cp, adv = tonumber(body:sub(j + 2, j + 5), 16) or 63, 4
      if cp >= 0xD800 and cp <= 0xDBFF and body:sub(j + 6, j + 7) == '\\u' then
        local lo = tonumber(body:sub(j + 8, j + 11), 16)
        if lo then cp, adv = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00), 10 end
      end
      if cp < 0xD800 or cp > 0xDFFF then emit(utf8.char(cp)) end
      j = j + adv
    elseif x ~= 'r' then emit(x) end                      -- \" \\ \/
    i = j + 2
    if kept >= max then break end
  end
  return table.concat(out), 'max'
end

-- An article is read in parts of about TEXT_MAX bytes, each ending at a paragraph: a long one
-- would not fit the ~1 MB the reader gives Lua once laid out. `skip` is where the part starts in
-- the article's text. Returns the title, the part's text and whether more follows; the part
-- tells when the answer arrived cut short.
local function part_from(data, body, skip)
  local title, text, how
  if data then
    local p = data.query and data.query.pages and data.query.pages[1]
    if not p or p.missing or type(p.extract) ~= 'string' then return nil end
    title, text = p.title, p.extract:sub(skip + 1, skip + TEXT_MAX)
    how = (#p.extract > skip + TEXT_MAX) and 'max' or 'end'
  else
    if type(body) ~= 'string' then return nil end
    local at = body:find('"pages"%s*:%s*%[')
    if not at then return nil end
    title = json_string(body, 'title', at, 0, 300)
    text, how = json_string(body, 'extract', at, skip, TEXT_MAX)
    if not text then return nil end
  end
  if how == 'max' then
    -- end the part at a paragraph, else between words, else at least at a whole UTF-8 character
    local cut = text:match('^(.*\n)')
    if not cut or #cut <= TEXT_MAX // 2 then cut = text:match('^(.* )') end
    if cut and #cut > TEXT_MAX // 2 then text = cut
    else text = text:gsub('[\192-\255][\128-\191]*$', '') end
  end
  if how == 'cut' then text = text .. '\n\n(The rest of the article did not arrive.)' end
  return title, text, how == 'max'
end

local function tidy(t) return (t:gsub('\r', ''):gsub('\n\n\n+', '\n\n')) end

-- show part k of the current article (art.offs[k] is where it starts in the text)
local function show_part(title, text, k, more)
  local note
  if more then note = '\n\n(Part ' .. k .. '. Next: part ' .. (k + 1) .. '.)'
  elseif k > 1 then note = '\n\n(End of the article, part ' .. k .. '.)' end
  layout(title, tidy(text) .. (note or ''), k)
  art.part, art.more = k, more
  art.offs[k + 1] = more and (art.offs[k] + #text) or nil
  screen, status = 'article', nil
  X.show()
end

-- the article's own picture, which comes with its text
function X.lead(data)
  local pg = data and data.query and data.query.pages and data.query.pages[1]
  local th = pg and pg.thumbnail
  if cfg.pics and type(th) == 'table' and type(pg.pageimage) == 'string' and (tonumber(th.width) or 0) >= 100 and (tonumber(th.height) or 0) >= 60 then
    return { file = (pg.pageimage:gsub('_', ' ')), url = tostring(th.source):gsub('%?.*$', ''), w = tonumber(th.width), h = tonumber(th.height) }
  end
end
local function open_answer(data, err, body, fallback, keep)
  local t, text, more = part_from(data, body, 0)
  if not text then status = data and 'No such article.' or ('Could not load: ' .. tostring(err)); return end
  local lang = art.asked or cfg.lang
  art.offs = { 0 }
  art.lang = lang
  if art.from then
    X.stack[#X.stack + 1] = art.from
    if #X.stack > 6 then table.remove(X.stack, 1) end
  else X.stack = {} end
  art.from = nil
  local lead = X.lead(data)
  if keep then remember(lang, t or fallback, tidy(text) .. (more and '\n\n(Only the first part is kept here.)' or '')) end
  RICH.begin(t or fallback, lang, article_file(lang, t or fallback), lead)
  show_part(t or fallback, text, 1, more)
  RICH.fetch()
end

local function open_title(title, file)
  if source and not file then status = 'Links need the online Wikipedia.'; art.from = nil; return end
  if source then
    art.lang = source.key
    local text = file and pack_article(file, title)
    if not text then status = 'Not found in the pack.'; return end
    remember_offline(source, title, file)
    RICH.close()
    show_article(title, text)
    return
  end
  api({ action = 'query', prop = 'extracts|pageimages', piprop = 'thumbnail|name', pithumbsize = '330', explaintext = '1', exsectionformat = 'wiki', redirects = '1', titles = title },
      'Loading ' .. short(title, 30) .. '...', function(data, err, body) open_answer(data, err, body, title, true) end, { lang = art.asked })
end

-- another part of the article on the screen; `last_page` shows its end (paging back)
local function load_part(k, last_page)
  local title, skip = art.title, art.offs and art.offs[k]
  if not skip then return end
  api({ action = 'query', prop = 'extracts', explaintext = '1', exsectionformat = 'wiki', redirects = '1', titles = title },
      'Loading part ' .. k .. '...', function(data, err, body)
    local t, text, more = part_from(data, body, skip)
    if not text then status = 'Could not load: ' .. tostring(err); return end
    show_part(t or title, text, k, more)
    if last_page then art.page = art.pages; X.show() end
  end, { lang = art.lang })
end

-- a link in the text: that article, with this one kept to come back to
function X.follow(title)
  art.from = { title = art.title, text = art.text, lang = art.lang, part = art.part, more = art.more, offs = art.offs, off = X.place() }
  art.asked = art.lang
  open_title(title)
end
function X.back()
  local a = table.remove(X.stack)
  if not a then return false end
  art.lang, art.offs, art.from = a.lang, a.offs, nil
  RICH.begin(a.title, a.lang, article_file(a.lang, a.title))
  layout(a.title, a.text, a.part)
  art.part, art.more, art.page = a.part, a.more, X.page_of(a.off)
  screen, status = 'article', nil
  X.show()
  RICH.fetch()
  return true
end
-- a link kept for later: its text, links, facts and first pictures onto the card, nothing opened
function X.save(title, lang)
  api({ action = 'query', prop = 'extracts|pageimages', piprop = 'thumbnail|name', pithumbsize = '330', explaintext = '1', exsectionformat = 'wiki', redirects = '1', titles = title },
      'Saving ' .. short(title, 30) .. '...', function(data, err, body)
    local t, text, more = part_from(data, body, 0)
    if not text then status = 'Not saved: ' .. tostring(err or 'no such article'); return end
    t = t or title
    local file = article_file(lang, t)
    if X.is_saved(file) then status = 'Already saved: ' .. short(t, 28); return end
    kit.write(file, t .. '\n' .. tidy(text) .. (more and '\n\n(Only the first part is kept here.)' or ''))
    table.insert(X.saved, 1, { lang = lang, file = file, title = t })
    while #X.saved > HISTORY_MAX do X.drop(table.remove(X.saved).file) end
    X.write_saved()
    status = 'Saved for later: ' .. short(t, 28)
    X.rich2.begin(t, lang, file, X.lead(data))
    X.rich2.fetch()
  end, { lang = lang })
end

-- a word's meaning from Wiktionary, in the panel at the foot of the page
X.CLASSES = {}
for n in ('Noun Verb Adjective Adverb Pronoun Preposition Conjunction Interjection Determiner Article Numeral Prefix Suffix Phrase Participle Particle Symbol'):gmatch('%a+') do X.CLASSES[n] = true end
X.CLASSES['Proper noun'] = true
function X.meaning(text, lang)
  local out, class, skip, on, count = {}, nil, false, lang ~= 'en' and lang ~= 'simple', 0
  for line in (text .. '\n'):gmatch('([^\n]*)\n') do
    local level, head = line:match('^(=+)%s*(.-)%s*=+$')
    if level then
      if (lang == 'en' or lang == 'simple') and #level == 2 then on = head == 'English' or lang == 'simple' end
      class, skip, count = X.CLASSES[(head:gsub(' %d+$', ''))] and head or nil, true, 0
    elseif on and line:match('%S') and #out < 7 then
      if lang ~= 'en' and lang ~= 'simple' then out[#out + 1] = line
      elseif class then
        if skip and lang == 'en' then skip = false                                   -- the word with its forms
        elseif count < 3 and not line:match('^%d%d%d%d') and not line:match('^%s*[\"“]') and not line:match('^%a+nyms?:') and not line:match('^Coordinate') and not line:match('^Near%-') then
          out[#out + 1] = (count == 0 and (class:lower() .. ': ') or '') .. line
          count = count + 1
        end
      end
    end
  end
  return out
end
function X.look(x, y)
  local word, link = X.word_at(x, y)
  if not word then return end
  local pn = { word = word, link = link, x = x, y = y, lines = nil }
  X.panel = pn
  local lang = art.lang or cfg.lang
  if source and pack_by_key(lang) then lang = 'en' end
  local low = word:gsub('%u', string.lower)
  local function ask(w, again)
    api({ action = 'query', prop = 'extracts', explaintext = '1', exsectionformat = 'wiki', redirects = '1', titles = w }, nil, function(data, err, body)
      if X.panel ~= pn then return end
      local _, text = part_from(data, body, 0)
      local found = text and X.meaning(text, lang) or {}
      if #found == 0 and again and again ~= w then ask(again); return end
      pn.lines = found
      pn.why = (data or body) and 'No meaning found for this word.' or 'Meanings come from Wiktionary, over Wi-Fi.'
    end, { lang = lang, site = '.wiktionary.org' })
  end
  ask(low, word)
end

-- an article opened from a list: nothing to go back to but the list
X.panel_h = 372
function X.fresh() art.from, art.asked, X.stack = nil, nil, {} end

local function open_random()
  X.fresh()
  if source then
    art.lang = source.key
    local sh = source.shards[math.random(#source.shards)]
    local n, want = 0, math.random(sh.count)
    for t, text in (shard_text(sh.file) or ''):gmatch('([^\t\n]+)\t([^\n]*)\n') do
      n = n + 1
      if n == want then
        remember_offline(source, unesc(t), sh.file)
        RICH.close()
        show_article(unesc(t), unesc(text))
        return
      end
    end
    status = 'Could not read the pack.'
    return
  end
  api({ action = 'query', generator = 'random', grnnamespace = '0', prop = 'extracts|pageimages', piprop = 'thumbnail|name', pithumbsize = '330', explaintext = '1', exsectionformat = 'wiki' },
      'Finding an article...', function(data, err, body) open_answer(data, err, body, '?', true) end)
end

local function search(q)
  results_q = q
  if source then
    results, results_top = pack_search(source, q), 1
    screen, status = 'results', (#results == 0 and 'No title starts with that.' or nil)
    return
  end
  api({ action = 'query', list = 'search', srsearch = q, srlimit = '24', srprop = 'snippet' },
      'Searching ' .. short(q, 24) .. '...', function(data, err)
    if not data then status = 'Search failed: ' .. tostring(err); return end
    results, results_top = {}, 1
    for _k, r in ipairs((data.query and data.query.search) or {}) do
      -- a snippet is a piece of wikitext: tags, entities and reference marks out
      local snip = tostring(r.snippet or ''):gsub('<[^>]+>', ''):gsub('&quot;', '"'):gsub('&amp;', '&'):gsub('&#039;', "'")
      snip = snip:gsub('%^', ''):gsub('%s+', ' '):gsub('^ ', '')
      results[#results + 1] = { title = tostring(r.title), snippet = snip }
    end
    screen, status = 'results', (#results == 0 and 'Nothing found.' or nil)
  end)
end

local function ask_search()
  local where = source and ('titles in ' .. source.name) or ('Wikipedia, ' .. cfg.lang)
  ctx.input:text({ title = 'Search ' .. where, text = results_q, max_bytes = 256 }, function(c, s)
    if s and s:match('%S') then search(s) end
    refresh()
  end)
end

local function open_history(h)
  X.fresh()
  art.lang = h.lang                      -- the language or the pack: the highlights' document
  local pack = pack_by_key(h.lang)
  if pack and h.file:sub(1, 2) ~= 'a_' then
    local text = pack_article(h.file, h.title)
    if not text then status = 'That pack is no longer on the card.'; return end
    RICH.close()
    show_article(h.title, text)
    return
  end
  local s = kit.read(h.file)
  if not s then status = 'That article is no longer saved.'; return end
  local title, text = s:match('^([^\n]*)\n(.*)$')
  RICH.begin(title or h.title, h.lang, h.file)
  show_article(title or h.title, text or '')
  RICH.fetch()
end

local function choose_language()
  local rows, row = {}, {}
  for _k, l in ipairs(LANGS) do
    row[#row + 1] = { l[1], function() kit.close(); cfg.lang = l[1]; save_cfg() end }
    if #row == 4 then rows[#rows + 1] = row; row = {} end
  end
  row[#row + 1] = { 'Other', function()
    kit.close()
    ctx.input:text({ title = 'Wikipedia language code (en, tr, ...)', text = cfg.lang }, function(c, s)
      s = (s or ''):lower():gsub('%s', '')
      if s:match('^[a-z][a-z%-]+$') and #s <= 12 then cfg.lang = s; save_cfg() end
      refresh()
    end)
  end }
  rows[#rows + 1] = row
  kit.show({ title = 'Language', lines = { 'Now: ' .. lang_name(cfg.lang) .. ' (' .. cfg.lang .. ').wikipedia.org' },
             rows = rows, cancel = kit.close })
end

------------------------------------------------------------------ screens

local HOME = {
  { function() return 'Search' end, function() ask_search() end },
  { function() return 'Random article' end, function() art.back = 'home'; open_random() end },
  { function() return 'Read before (' .. #history .. ')' end, function() screen = 'history'; results_top = 1 end },
  { function() return source and 'Online, packs' or ('Language: ' .. lang_name(cfg.lang)) end,
    function() if source then screen = 'sources' else choose_language() end end },
  { function() return 'Text size: ' .. cfg.size end, function()
      local k = 1
      for i, s in ipairs(SIZE_ORDER) do if s == cfg.size then k = i end end
      cfg.size = SIZE_ORDER[k % #SIZE_ORDER + 1]
      save_cfg()
    end },
  { function() return 'Saved (' .. #X.saved .. ')' end, function() screen = 'saved'; results_top = 1 end },
  { function() return 'Pictures: ' .. (cfg.pics and 'on' or 'off') end, function() cfg.pics = not cfg.pics; save_cfg() end },
}
local function home_rect(k)
  if k >= 6 then return 16 + (k - 6) * 229, 414, 219, 52 end
  if k == 1 then return 16, 108, W - 32, 64 end
  return 16 + ((k - 2) % 2) * 229, 190 + ((k - 2) // 2) * 112, 219, 98
end

local function bar(gg, labels)
  local n = #labels
  local bw = (W - 16 - (n - 1) * 6) // n
  for k, l in ipairs(labels) do kit.button(gg, 8 + (k - 1) * (bw + 6), 6, bw, 50, l, { font = 'medium' }) end
end
local function bar_hit(x, y, n)
  if y >= 60 then return nil end
  local bw = (W - 16 - (n - 1) * 6) // n
  local k = (x - 8) // (bw + 6) + 1
  if k >= 1 and k <= n then return k end
end

local function list_rows()
  if screen == 'results' then return results end
  if screen == 'sources' then
    local out = { { title = 'Online: ' .. lang_name(cfg.lang), snippet = cfg.lang .. '.wikipedia.org, needs Wi-Fi', src = 'online' } }
    for _k, p in ipairs(packs) do
      out[#out + 1] = { title = p.name, snippet = 'offline, ' .. p.articles .. ' articles (opening sections)', src = p }
    end
    return out
  end
  local out = {}
  for _k, entry in ipairs(screen == 'saved' and X.saved or history) do
    local pack = pack_by_key(entry.lang)
    out[#out + 1] = { title = entry.title, snippet = pack and pack.name or lang_name(entry.lang), h = entry }
  end
  return out
end
local ROW_H = 76

local function draw_list(gg)
  local rows = list_rows()
  if screen == 'sources' then
    gg:text(16, 16, 'Wikipedia', { font = kit.font('large') })
    gg:text(16, 56, 'Choose where to read', { font = kit.font('small') })
  else
    bar(gg, { 'Back', 'Prev', 'Next', screen == 'results' and 'Search' or 'Clear' })
  end
  for k = results_top, math.min(#rows, results_top + RESULT_ROWS - 1) do
    local r = rows[k]
    local y = TOP + 8 + (k - results_top) * ROW_H
    gg:text(16, y, short(r.title, 38), { font = kit.font('medium') })
    gg:text(16, y + 30, short(r.snippet, 52), { font = kit.font('small') })
    gg:line(16, y + ROW_H - 8, W - 16, y + ROW_H - 8)
  end
  if #rows == 0 and screen == 'saved' then
    for k, l in ipairs(kit.wrap('Hold a link in an article, then tap Save for later. It is kept here with its pictures, to read without Wi-Fi.', 'small', W - 60)) do gg:text(16, TOP + 64 + (k - 1) * 24, l, { font = kit.font('small') }) end
  end
  if #rows == 0 then gg:text(16, TOP + 30, screen == 'results' and 'Nothing found.' or screen == 'saved' and 'Nothing saved yet.' or 'Nothing read yet.', { font = kit.font('medium') }) end
end

-- a small picture of a picture: hills and a sun in a frame
function X.landscape(gg, cx, cy)
  gg:rect(cx - 16, cy - 12, 32, 24, { line_width = 2, radius = 3 })
  gg:circle(cx + 7, cy - 4, 3, { fill = true })
  gg:polygon({ cx - 13, cy + 9, cx - 4, cy - 4, cx + 3, cy + 4, cx + 7, cy + 1, cx + 13, cy + 9 }, { fill = true })
end
function X.figure(gg, ln, y)
  local p, x = ln.pic, (W - ln.pw) // 2
  y = y + 6
  if p.img then gg:image(p.img, x, y, { w = ln.pw, h = ln.ph })
  else
    X.landscape(gg, W // 2, y + ln.ph // 2 - 10)
    if p.state == 'bad' then
      local t = 'Tap to try again'
      gg:text((W - kit.width(kit.font('small'), t)) // 2, y + ln.ph // 2 + 12, t, { font = kit.font('small') })
    end
  end
  gg:rect(x - 1, y - 1, ln.pw + 2, ln.ph + 2, { line_width = 1, radius = 2 })
  for k, l in ipairs(ln.cap) do
    gg:text((W - kit.width(kit.font('small'), l)) // 2, y + ln.ph + 8 + (k - 1) * 22, l, { font = kit.font('small') })
  end
end
function X.width(f, v) return measure(kit.font(f), v) end

-- the contents: the headings of the part on the screen with their pages, and the pictures
X.TOC_H, X.TOC_N = 52, 12
function X.toc_rows()
  local rows = {}
  if #RICH.pics() > 0 then rows[1] = { s = 'Pictures (' .. #RICH.pics() .. ')', level = 2, pics = true } end
  if #RICH.facts() > 0 and (art.part or 1) == 1 then rows[#rows + 1] = { s = 'Quick facts', level = 2, facts = true } end
  rows[#rows + 1] = { s = 'Start', level = 2, page = 1 }
  for _, t in ipairs(X.toc) do
    local pg = 1
    for k, i in ipairs(art.starts) do if i <= t.ln then pg = k end end
    rows[#rows + 1] = { s = t.s, level = t.level, page = pg }
  end
  if art.more then rows[#rows + 1] = { s = 'More: part ' .. (art.part + 1), level = 2, part = art.part + 1 } end
  return rows
end
function X.draw_toc(gg)
  bar(gg, { 'Back', 'Prev', 'Next', 'Close' })
  local rows, here = X.toc_rows(), nil
  for k, r in ipairs(rows) do if r.page and r.page <= art.page then here = k end end
  for k = X.top, math.min(#rows, X.top + X.TOC_N - 1) do
    local r, y = rows[k], TOP + 8 + (k - X.top) * X.TOC_H
    local x = 20 + (r.level - 2) * 24
    if k == here then gg:rect(8, y + 12, 5, 26, { fill = true }) end
    gg:text(x, y + 13, short(r.s, 34 - (r.level - 2) * 2), { font = kit.font(r.level == 2 and 'medium' or 'small') })
    if r.page then
      local v = tostring(r.page)
      gg:text(W - 20 - kit.width(kit.font('small'), v), y + 16, v, { font = kit.font('small') })
    end
    gg:line(16, y + X.TOC_H - 1, W - 16, y + X.TOC_H - 1)
  end
end
function X.close_big() RICH.big_close(); screen = 'article'; X.show() end
function X.draw_pic(gg)
  local pics = RICH.pics()
  local p = pics[X.pic]
  if not p then X.close_big(); return end
  bar(gg, { 'Back', 'Prev', 'Next', X.pic .. '/' .. #pics })
  local lines = kit.wrap(p.cap ~= '' and p.cap or p.file:gsub('%.%a+$', ''), 'medium', W - 40)
  local n = math.min(5, #lines)
  local room = H - TOP - 30 - n * 28 - 50
  local b = RICH.big(p, W - 16, room)
  local f = math.min((W - 16) / p.w, room / p.h)
  local w, h = math.floor(p.w * f), math.floor(p.h * f)
  local x, y = (W - w) // 2, TOP + 10 + (room - h) // 2
  if b and b.img then gg:image(b.img, x, y, { w = w, h = h })
  else
    X.landscape(gg, W // 2, y + h // 2)
    if b and b.state == 'bad' then gg:text(W // 2 - 92, y + h // 2 + 26, 'This picture did not come.', { font = kit.font('small') }) end
  end
  gg:rect(x - 1, y - 1, w + 2, h + 2, { line_width = 1, radius = 2 })
  for k = 1, n do gg:text(20, TOP + 26 + room + (k - 1) * 28, lines[k] .. (k == n and #lines > n and '…' or ''), { font = kit.font('medium') }) end
  gg:text(20, H - 32, short('Wikimedia Commons: ' .. p.file, 50), { font = kit.font('small') })
end

-- the facts of the box at the article's side: a name and what it says on each row
function X.fact_pages()
  local pages, y, cur = {}, 0, nil
  for _, f in ipairs(RICH.facts()) do
    local l = kit.wrap(f[2], 'medium', W - 40)
    if #l > 4 then l[4] = l[4] .. ' …' end
    local n = math.min(4, #l)
    local h = 34 + n * 28 + 10
    if not cur or y + h > H - TOP - 70 then cur = {}; pages[#pages + 1] = cur; y = 0 end
    cur[#cur + 1] = { f[1], l, n, h }
    y = y + h
  end
  return pages
end
function X.draw_facts(gg)
  local pages = X.fact_pages()
  X.top = math.max(1, math.min(#pages, X.top))
  bar(gg, { 'Back', 'Prev', 'Next', X.top .. '/' .. #pages })
  gg:text(16, TOP + 8, short(art.title, 34), { font = kit.font('large') })
  local y = TOP + 52
  gg:line(12, y - 4, W - 12, y - 4, { line_width = 2 })
  for _, f in ipairs(pages[X.top] or {}) do
    gg:text(20, y + 6, f[1], { font = kit.font('small') })
    for k = 1, f[3] do gg:text(20, y + 30 + (k - 1) * 28, f[2][k], { font = kit.font('medium') }) end
    y = y + f[4]
    gg:line(16, y - 2, W - 16, y - 2)
  end
end

-- the panel for a word: what it means, and what can be done with it
function X.panel_buttons()
  local pn = X.panel
  if pn.link then return { { 'Open', 'open' }, { 'Save for later', 'save' }, { 'Highlight', 'mark' }, { 'Close', 'close' } } end
  return { { 'Search', 'search' }, { 'Highlight', 'mark' }, { 'Close', 'close' } }
end
function X.panel_rect(k, n)
  local widths = n == 4 and { 84, 152, 114, 90 } or { 146, 146, 146 }
  local x = 14
  for i = 1, k - 1 do x = x + widths[i] + 4 end
  return x, H - 70, widths[k], 54
end
function X.draw_panel(gg)
  local pn = X.panel
  local top = H - X.panel_h
  gg:rect(4, top, W - 8, X.panel_h - 6, { fill = true, color = 0, radius = 16 })
  gg:rect(4, top, W - 8, X.panel_h - 6, { line_width = 3, radius = 16 })
  gg:text(20, top + 14, short(pn.word, 28), { font = kit.font('large') })
  local y = top + 54
  if pn.link then gg:text(20, y, short('Link to ' .. pn.link, 46), { font = kit.font('small') }); y = y + 28 end
  gg:line(20, y, W - 20, y)
  y = y + 10
  if not pn.lines then gg:text(20, y, 'Looking it up…', { font = kit.font('small') })
  elseif #pn.lines == 0 then gg:text(20, y, pn.why, { font = kit.font('small') })
  else
    for _, l in ipairs(pn.lines) do
      for k, t in ipairs(kit.wrap(l, 'small', W - 48)) do
        if y > H - 100 or k > 3 then break end
        gg:text(k == 1 and 20 or 32, y, t, { font = kit.font('small') })
        y = y + 23
      end
      y = y + 5
    end
  end
  local bs = X.panel_buttons()
  for k, b in ipairs(bs) do local x, by, w, h = X.panel_rect(k, #bs); kit.button(gg, x, by, w, h, b[1], { font = 'small' }) end
end
function X.panel_tap(x, y)
  local pn, bs = X.panel, X.panel_buttons()
  if y < H - X.panel_h then X.panel = nil; return end
  for k, b in ipairs(bs) do
    local bx, by, w, h = X.panel_rect(k, #bs)
    if x >= bx and x < bx + w and y >= by - 6 and y < by + h + 6 then
      X.panel = nil
      if b[2] == 'open' then X.follow(pn.link)
      elseif b[2] == 'save' then X.save(pn.link, art.lang or cfg.lang)
      elseif b[2] == 'mark' then
        HL.hold(pn.x, pn.y, HLX.rows())
        if HL.selecting() then HLX.after(HL.up(pn.x, pn.y, HLX.rows())) end
      elseif b[2] == 'search' then RICH.close(); search(pn.word); results_q = pn.word end
      return
    end
  end
end

local function draw_article(gg)
  bar(gg, { 'Back', 'Prev', 'Next', art.page .. '/' .. art.pages })
  gg:polyline({ W - 30, 28, W - 25, 34, W - 20, 28 }, { line_width = 2 })        -- the page number opens the contents
  local first = art.starts[art.page] or 1
  local last = (art.starts[art.page + 1] or (#art.lines + 1)) - 1
  local y = TOP + 6
  for i = first, last do
    local ln = art.lines[i]
    if ln.rule then gg:line(12, y + 4, W - 12, y + 4); gg:line(12, y + 5, W - 12, y + 5)
    elseif ln.pic then X.figure(gg, ln, y)
    elseif ln.facts then
      gg:rect(12, y + 4, W - 24, 44, { line_width = 2, radius = 12 })
      for k = 0, 2 do gg:circle(32, y + 16 + k * 10, 2, { fill = true }); gg:line(38, y + 16 + k * 10, 52, y + 16 + k * 10, { line_width = 2 }) end
      gg:text(66, y + 14, 'Quick facts', { font = kit.font('medium') })
      gg:polyline({ W - 36, y + 18, W - 28, y + 26, W - 36, y + 34 }, { line_width = 2 })
    elseif ln.s ~= '' then
      gg:text(12, y, ln.s, { font = kit.font(ln.f) })
      if ln.bold then gg:text(13, y, ln.s, { font = kit.font(ln.f) }) end
      for _, l in ipairs(RICH.on_line(ln, X.spans, X.width)) do gg:line(12 + l.x0, y + ln.h - 3, 12 + l.x1, y + ln.h - 3) end
      if ln.wo then HLX.mark(gg, ln, y) end
    end
    y = y + ln.h
  end
end

local function draw_home(gg)
  gg:text(16, 16, 'Wikipedia', { font = kit.font('large') })
  gg:text(16, 56, short(source and (source.name .. '    offline') or (cfg.lang .. '.wikipedia.org    needs Wi-Fi'), 48), { font = kit.font('small') })
  gg:line(0, 90, W, 90)
  for k, b in ipairs(HOME) do
    local x, y, w, h = home_rect(k)
    if k == 1 then                                   -- the search bar
      gg:rect(x, y, w, h, { line_width = 3, radius = 32 })
      gg:circle(x + 34, y + 29, 10, { line_width = 3 }); gg:line(x + 42, y + 37, x + 50, y + 45, { line_width = 4 })
      gg:text(x + 66, y + 20, b[1](), { font = kit.font('medium') })
    elseif k == 6 then                               -- saved for later: a bookmark
      gg:rect(x, y, w, h, { line_width = 2, radius = 14 })
      gg:polygon({ x + 20, y + 13, x + 38, y + 13, x + 38, y + 39, x + 29, y + 31, x + 20, y + 39 }, { fill = true })
      gg:text(x + 58, y + 15, b[1](), { font = kit.font('medium') })
    elseif k == 7 then                               -- pictures, on or off
      gg:rect(x, y, w, h, { line_width = 2, radius = 14 })
      X.landscape(gg, x + 30, y + 26)
      gg:text(x + 58, y + 15, b[1](), { font = kit.font('medium') })
    else
      gg:rect(x, y, w, h, { line_width = 2, radius = 14 })
      local cx, cy = x + 30, y + 28
      if k == 2 then                                 -- a die
        gg:rect(cx - 13, cy - 13, 27, 27, { line_width = 2, radius = 6 })
        for _, p in ipairs({ { -6, -6 }, { 7, -6 }, { 0, 0 }, { -6, 7 }, { 7, 7 } }) do gg:circle(cx + p[1], cy + p[2], 2, { fill = true }) end
      elseif k == 3 then                             -- a clock
        gg:circle(cx, cy, 14, { line_width = 2 }); gg:line(cx, cy, cx, cy - 9, { line_width = 2 }); gg:line(cx, cy, cx + 7, cy + 3, { line_width = 2 })
      elseif k == 4 then                             -- a globe
        gg:circle(cx, cy, 14, { line_width = 2 }); gg:line(cx - 14, cy, cx + 14, cy); gg:line(cx, cy - 14, cx, cy + 14)
        gg:polyline({ cx, cy - 14, cx - 6, cy - 7, cx - 7, cy, cx - 6, cy + 7, cx, cy + 14, cx + 6, cy + 7, cx + 7, cy, cx + 6, cy - 7, cx, cy - 14 })
      else gg:text(cx - 13, cy - 7, 'A', { font = kit.font('small') }); gg:text(cx + 2, cy - 15, 'A', { font = kit.font('large') }) end
      for i, l in ipairs(kit.wrap(b[1](), 'medium', w - 28)) do
        if i <= 2 then gg:text(x + 16, y + 52 + (i - 1) * 22, l, { font = kit.font('medium') }) end
      end
    end
  end
  -- where offline packs go (the folder the host shows the user)
  if #packs == 0 and not source then
    local okp, path = pcall(function() return ctx.files.path end)
    if okp and type(path) == 'string' and path ~= '' then
      gg:text(24, 700, 'Offline packs (wiki2pack.py) go in', { font = kit.font('small') })
      gg:text(24, 726, short(path, 44), { font = kit.font('small') })
    end
  end
end

------------------------------------------------------------------ links and pictures (rich.lua)

RICH = require('rich').new({
  api = function(params, on_done, lang)
    api(params, nil, on_done, { quiet = true, lang = lang, raw = params.prop == 'revisions' })
  end,
  get = get_bytes, changed = function() X.again(); refresh() end, refresh = function() refresh() end,
  extend = function() pcall(function() ctx.budget:extend() end) end,
  pics = function() return cfg.pics end,
})
X.bare = require('rich').bare
X.rich2 = require('rich').new({
  api = function(params, on_done, lang)
    api(params, nil, on_done, { quiet = true, lang = lang, raw = params.prop == 'revisions' })
  end,
  get = get_bytes, changed = function() X.rich2.keep_pics(function() X.rich2.close(); refresh() end) end, refresh = function() refresh() end,
  extend = function() pcall(function() ctx.budget:extend() end) end,
  pics = function() return cfg.pics end,
})

------------------------------------------------------------------ highlights (highlights.lua)

HL = require('highlights').new({
  read = function(n) return kit.read(n) end, write = function(n, v) kit.write(n, v) end,
  public = function() local ok, f = pcall(function() return ctx.files:folder('Public') end); return ok and f or nil end,
  now = function() local ok, t = pcall(function() return ctx.clock:now() end); return ok and type(t) == 'table' and t or {} end,
  measure = function(f, v) return measure(kit.font(f), v) end,
  note = function(v) status = v end, refresh = function() refresh() end,
  fit = function(v, font, w)
    if kit.width(font, v) <= w then return v end
    while #v > 1 and kit.width(font, v .. '…') > w do v = v:sub(1, -2):gsub('[\192-\255][\128-\191]*$', '') end
    return v .. '…'
  end,
  dims = function() return W, H end,
  has_next = function() return art.page < art.pages end,
})

-- the text lines on the page shown, where draw_article puts them
function X.link_at(x, y)
  local best, how
  for _, r in ipairs(HLX.rows()) do
    for _, l in ipairs(RICH.on_line(r.ln, X.spans, X.width)) do
      local d = math.abs(y - (r.y + r.ln.h // 2))
      if x >= r.x + l.x0 - 8 and x <= r.x + l.x1 + 8 and d <= r.ln.h // 2 + 6 and (not how or d < how) then best, how = l.t, d end
    end
  end
  return best
end
function X.word_at(x, y)
  for _, r in ipairs(HLX.rows()) do
    if y >= r.y - 2 and y < r.y + r.ln.h then
      for at, w in r.ln.s:gmatch('()([^ ]+)') do
        local x0 = r.x + X.width(r.ln.f, r.ln.s:sub(1, at - 1))
        if x >= x0 - 4 and x <= x0 + X.width(r.ln.f, w) + 4 then
          local b = X.bare(w)
          return b:match('%w') and (b:gsub("'s$", ''):gsub('’s$', '')) or b, X.link_at(x, y)
        end
      end
    end
  end
end
function X.pic_at(x, y)
  local yy = TOP + 6
  for i = art.starts[art.page] or 1, (art.starts[art.page + 1] or (#art.lines + 1)) - 1 do
    local ln = art.lines[i]
    if ln.facts and y >= yy and y < yy + ln.h then return 'facts' end
    if ln.pic and y >= yy and y < yy + ln.h and x >= (W - ln.pw) // 2 - 10 and x <= (W + ln.pw) // 2 + 10 then return ln.pic end
    yy = yy + ln.h
  end
end

function HLX.rows()
  local rows, y = {}, TOP + 6
  local first = art.starts[art.page] or 1
  local last = (art.starts[art.page + 1] or (#art.lines + 1)) - 1
  for i = first, last do
    local ln = art.lines[i]
    if ln.wo then rows[#rows + 1] = { ln = ln, x = 12, y = y } end
    y = y + ln.h
  end
  return rows
end

-- a line's marks: the words being selected framed, highlighted ones underlined
function HLX.mark(gg, ln, y)
  for _, m in ipairs(HL.marks({ ln = ln, x = 12, y = y })) do
    if m.sel then gg:rect(m.x1 - 3, y - 2, m.x2 - m.x1 + 6, ln.h + 2, { line_width = 2 })
    else gg:rect(m.x1, y + ln.h - 4, m.x2 - m.x1, 2, { fill = true }) end
    if m.note then gg:rect(m.x2 + 3, y + 4, 6, 6, { fill = true }) end   -- it has a note
  end
end

-- over the bar while a highlight goes on to the next page; its box; the note screen
function HLX.overlay(gg)
  local b = HL.banner()
  if b then
    local cut = b:find('%. ') or #b
    gg:rect(0, 0, W, TOP - 4, { fill = true, color = 0 })
    gg:text(8, 8, HL_fit(b:sub(1, cut)), { font = kit.font('small') })
    gg:text(8, 32, HL_fit(b:sub(cut + 2)), { font = kit.font('small') })
    gg:line(0, TOP - 4, W, TOP - 4)
  end
  if HL.box() then HL.box_draw(gg) end
  HL.note_draw(gg)
end

-- a long press on a word starts a highlight (on a highlight: its box), the drag extends it, the
-- lift ends it or goes on to the next page; while it goes on, a tap or drag there ends it
function HLX.after(r)
  if r == 'continue' then art.page = math.min(art.pages, art.page + 1); HL.next_page(HLX.rows()); X.show() end
end
function HLX.pointer(ev)
  local x, y, ph = ev.x or 0, ev.y or 0, ev.phase
  if X.panel then
    if ph == 'up' and not tostring(ev.gesture or ''):match('^swipe') then X.panel_tap(x, y) end
    return true
  end
  if HL.editing() then return true end             -- the keyboard's text area has the screen
  if HL.box() then
    if HLX.skip_up then if ph == 'up' then HLX.skip_up = nil end; return true end
    if ph == 'up' and not tostring(ev.gesture or ''):match('^swipe') then HL.box_tap(x, y) end
    return true
  end
  if HL.selecting() then
    local h = HLX.at
    if ph == 'move' and h and math.abs(x - h[1]) + math.abs(y - h[2]) > 14 then HLX.at = nil end
    if h and HLX.at and not HL.going() then             -- a press that stays on its word: what it means
      if ph == 'up' then HLX.at = nil; HL.cancel(); X.look(h[1], h[2]) end
      return true
    end
    if ph == 'move' then HL.move(x, y, HLX.rows())
    elseif ph == 'up' then HLX.after(HL.up(x, y, HLX.rows())) end
    return true
  end
  if ph == 'hold' and y >= TOP then
    local r = HL.hold(x, y, HLX.rows())
    if r == 'box' then HLX.skip_up = true end
    HLX.at = r == 'select' and { x, y } or nil
    if r then return true end
  end
  return false
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    busy()
    gg:clear(0)
    if kit.modal() then
      gg:text(16, 16, 'Wikipedia', { font = kit.font('large') })
      gg:line(0, 90, W, 90)
      kit.draw_modal(gg)
      return
    end
    if screen == 'home' then draw_home(gg)
    elseif screen == 'article' then draw_article(gg)
    elseif screen == 'toc' then X.draw_toc(gg)
    elseif screen == 'pic' then X.draw_pic(gg)
    elseif screen == 'facts' then X.draw_facts(gg)
    else draw_list(gg) end
    local line = loading or status or ERR
    if line then
      gg:rect(0, H - 40, W, 40, { line_width = 1 })
      gg:text(12, H - 32, short(line, 48), { font = kit.font('small') })
    end
    if screen == 'article' then HLX.overlay(gg); if X.panel then X.draw_panel(gg) end end
  end)
  if not ok then pcall(function() gg:text(8, H - 60, short('draw ERR ' .. tostring(e), 46)) end) end
end

------------------------------------------------------------------ input

local function page(delta)
  if screen == 'article' then status = nil end
  if screen == 'article' then
    -- past the last page: the article's next part; before the first: the part before
    if delta > 0 and art.page >= art.pages and art.more then load_part(art.part + 1); return end
    if delta < 0 and art.page <= 1 and (art.part or 1) > 1 then load_part(art.part - 1, true); return end
    art.page = math.max(1, math.min(art.pages, art.page + delta))
    if X.later then X.again() else X.show() end
    RICH.fetch()
  elseif screen == 'toc' then
    local n = #X.toc_rows()
    X.top = math.max(1, math.min(X.top + delta * X.TOC_N, n - (n - 1) % X.TOC_N))
  elseif screen == 'pic' then
    X.pic = math.max(1, math.min(#RICH.pics(), X.pic + delta))
  elseif screen == 'facts' then X.top = X.top + delta
  elseif screen == 'results' or screen == 'history' or screen == 'saved' then
    local n = #list_rows()
    results_top = math.max(1, math.min(results_top + delta * RESULT_ROWS, math.max(1, n - (n - 1) % RESULT_ROWS)))
  end
end

local function tap(x, y)
  if kit.tap_modal(x, y) then return end
  if screen == 'home' then
    for k, b in ipairs(HOME) do
      local bx, by, bw, bh = home_rect(k)
      if x >= bx and x < bx + bw and y >= by and y < by + bh then status = nil; b[2](); return end
    end
    return
  end
  if screen == 'sources' then
    local rows = list_rows()
    local r = y > TOP and rows[(y - TOP - 8) // ROW_H + 1]
    if r then
      source = r.src ~= 'online' and r.src or nil
      results, results_q, screen, status = {}, '', 'home', nil
      kit.write('source.txt', source and source.key or 'online')
    end
    return
  end
  local k = bar_hit(x, y, 4)
  if screen == 'toc' and k ~= 2 and k ~= 3 then
    local r = not k and y > TOP and X.toc_rows()[X.top + (y - TOP - 8) // X.TOC_H]
    if r and r.pics then X.pic, screen = 1, 'pic'; return end
    if r and r.facts then screen, X.top = 'facts', 1; return end
    if r and r.part then screen = 'article'; load_part(r.part); return end
    if r and r.page then art.page = r.page end
    if r or k then screen = 'article'; X.show() end
    return
  end
  if screen == 'facts' and k ~= 2 and k ~= 3 then screen = 'article'; X.show(); return end
  if screen == 'pic' and k ~= 2 and k ~= 3 then X.close_big(); return end
  if screen == 'article' then status = nil end
  if screen == 'article' and k == 1 and X.back() then return end
  if k == 1 then
    -- an article goes back to where it was opened: the results, the list read before, home
    if screen == 'article' then RICH.close(); screen = art.back or 'home' else screen = 'home' end
    status = nil
    return
  elseif k == 2 then page(-1); return
  elseif k == 3 then page(1); return
  elseif k == 4 then
    if screen == 'article' then X.top, screen = 1, 'toc'; return end
    if screen == 'results' then ask_search()
    elseif screen == 'saved' then
      kit.show({ title = 'Remove the saved articles?', lines = { 'Those you have read stay under Read before.' },
                 rows = { { { 'Remove', function()
                              kit.close()
                              local gone = X.saved
                              X.saved = {}
                              for _i, h in ipairs(gone) do X.drop(h.file) end
                              X.write_saved()
                            end }, { 'Cancel', kit.close } } }, cancel = kit.close })
    elseif screen == 'history' then
      kit.show({ title = 'Forget the articles read?', lines = { 'They are no longer kept for offline reading.' },
                 rows = { { { 'Forget', function()
                              kit.close()
                              local gone = history
                              history = {}
                              for _i, h in ipairs(gone) do X.drop(h.file) end
                              save_history()
                            end }, { 'Cancel', kit.close } } }, cancel = kit.close })
    end
    return
  end
  if screen == 'article' then
    local p, l = X.pic_at(x, y), X.link_at(x, y)
    if p == 'facts' then screen, X.top = 'facts', 1; return end
    if p and p.state == 'bad' then RICH.retry(p); X.show(); return end
    if p then
      for k2, q in ipairs(RICH.pics()) do if q == p then X.pic, screen = k2, 'pic'; return end end
    end
    if l then X.follow(l); return end
    page(x < W // 3 and -1 or 1)
  else
    local rows = list_rows()
    local i = results_top + (y - TOP - 8) // ROW_H
    local r = y > TOP and rows[i]
    if r then
      art.back = screen
      X.fresh()
      if r.h then open_history(r.h) else open_title(r.title, r.file) end
    end
  end
end

function on_input(c, ev)
  ERR = nil
  local handled = true
  local ok, e = pcall(function()
    if type(ev) ~= 'table' then return end
    keep_wifi()
    if ev.type == 'pointer' and screen == 'article' and not kit.modal() and HLX.pointer(ev) then return end
    if ev.type == 'pointer' and ev.phase == 'up' then
      if ev.gesture == 'swipe_left' or ev.gesture == 'swipe_up' then page(1)
      elseif ev.gesture == 'swipe_right' or ev.gesture == 'swipe_down' then page(-1)
      else tap(ev.x or 0, ev.y or 0) end
    elseif ev.type == 'key' and ev.key == 'back' then
      -- Back acts on its release (the host reads only the up event's answer)
      if ev.phase ~= 'up' and ev.phase ~= nil then return end
      if X.panel then X.panel = nil; return end
      if HL.editing() then HL.note_back(); return end   -- the note screen, a highlight's box, one going on
      if HL.box() then HL.box_back(); return end
      if HL.going() then HL.finish(); return end
      -- it closes a box, goes home, from home to the sources (with packs); the outermost of those
      -- (the sources, or home without packs) leaves it to the host, which offers to exit
      if kit.modal() then
        if kit.modal().cancel then kit.modal().cancel() end
      elseif screen == 'sources' or (screen == 'home' and #packs == 0) then handled = false
      elseif screen == 'toc' or screen == 'facts' then screen = 'article'; X.show()
      elseif screen == 'pic' then X.close_big()
      elseif screen == 'article' and X.back() then handled = true
      elseif screen ~= 'home' then
        if screen == 'article' then RICH.close() end
        screen = 'home'
      else screen = 'sources' end
    elseif ev.type == 'key' and kit.key_accepted(ev) then
      if kit.modal() or HL.editing() or HL.box() or X.panel then return end
      if HL.going() then HL.finish() end            -- a page key ends it at the end of the page before
      if ev.key == 'down' or ev.key == 'right' then page(1)
      elseif ev.key == 'up' or ev.key == 'left' then page(-1) end
    end
  end)
  if not ok then ERR = tostring(e) end
  refresh()
  return handled
end

------------------------------------------------------------------ coming back where it was left

-- The lock screen, the Home key or power-off end the session, and the host opens the app again
-- as a new one (contract section 15, "Power key"). on_leave keeps a snapshot in resume.txt: the
-- screen, the source, the results with their position, and the article with the text it was laid
-- out from, its part, page and where Back goes. on_load puts it back without asking the network.
-- Boxes and the keyboard over a screen come back as that screen. Left more than an hour ago: the
-- start as before. Without a valid clock on either side the time away is unknown, and it comes back.
local RES = { FILE = 'resume.txt', SEC = 3600 }
function RES.epoch()
  local ok, t = pcall(function() return ctx.clock:now() end)
  if ok and type(t) == 'table' and t.valid ~= false then return tonumber(t.epoch_sec) end
  return nil
end
-- the start without a snapshot: with packs on the card, the source chosen last, else the list of sources
function RES.start()
  local last = kit.read('source.txt')
  source = last and pack_by_key(last) or nil
  screen = (#packs > 0 and not source and last ~= 'online') and 'sources' or 'home'
end
function RES.snapshot()
  local s = screen
  if s == 'toc' or s == 'pic' or s == 'facts' then s = 'article' end
  if s == 'article' and type(art.text) ~= 'string' then s = art.back or 'home' end
  if s ~= 'home' and s ~= 'sources' and s ~= 'results' and s ~= 'history' and s ~= 'article' then s = 'home' end
  local below = s == 'article' and art.back or s
  local d = { v = 1, t = RES.epoch(), screen = s, src = source and source.key or nil, q = results_q, top = results_top }
  if below == 'results' then d.results = results end
  if s == 'article' then
    d.art = { title = art.title, text = art.text, lang = art.lang, part = art.part, more = art.more and true or false,
              offs = art.offs, page = art.page, pages = art.pages, back = art.back }
  end
  local function enc() local ok, j = pcall(function() return ctx.json:encode(d) end); return ok and type(j) == 'string' and j or nil end
  local j = enc()
  if not j and d.art then                               -- too big: the list it was opened from
    d.art, d.screen = nil, (below == 'results' or below == 'history') and below or 'home'
    j = enc()
  end
  if j then kit.write(RES.FILE, j) else pcall(function() ctx.storage:remove(RES.FILE) end) end
end
function RES.resume()
  local raw = kit.read(RES.FILE)
  if not raw then return end
  local ok, d = pcall(function() return ctx.json:decode(raw) end)
  if not ok or type(d) ~= 'table' or d.v ~= 1 or type(d.screen) ~= 'string' then return end
  local now, t = RES.epoch(), tonumber(d.t)
  if now and t and (now - t > RES.SEC or now < t) then return end
  local s, a = d.screen, d.art
  if s == 'article' and (type(a) ~= 'table' or type(a.text) ~= 'string') then return end
  if d.src ~= nil then
    source = pack_by_key(tostring(d.src))
    if not source then RES.start(); return end            -- the pack is gone: the start
  else source = nil end
  results_q = type(d.q) == 'string' and d.q or ''
  results_top = math.max(1, math.floor(tonumber(d.top) or 1))
  if type(d.results) == 'table' then
    results = {}
    for _k, r in ipairs(d.results) do
      if type(r) == 'table' and r.title ~= nil then
        results[#results + 1] = { title = tostring(r.title), snippet = tostring(r.snippet or ''), file = type(r.file) == 'string' and r.file or nil }
      end
    end
  end
  if s == 'home' or s == 'history' or s == 'results' then screen = s
  elseif s == 'sources' then screen = #packs > 0 and 'sources' or 'home'
  elseif s == 'article' then
    pcall(function() ctx.budget:extend() end)
    local part = math.max(1, math.floor(tonumber(a.part) or 1))
    art.lang = type(a.lang) == 'string' and a.lang or nil
    if not pack_by_key(art.lang or '') and art.lang then RICH.begin(tostring(a.title or ''), art.lang, article_file(art.lang, tostring(a.title or ''))) end
    layout(tostring(a.title or ''), a.text, part)
    art.part, art.more, art.offs = part, a.more == true, {}
    for k, o in ipairs(type(a.offs) == 'table' and a.offs or {}) do art.offs[k] = tonumber(o) end
    if not art.offs[1] then art.offs = { 0 } end
    art.back = (a.back == 'results' or a.back == 'history') and a.back or 'home'
    local p, n = tonumber(a.page) or 1, tonumber(a.pages) or 1
    if n ~= art.pages then p = math.floor((p - 1) / math.max(1, n) * art.pages + 0.5) + 1 end   -- laid out at another size
    art.page = math.max(1, math.min(art.pages, math.floor(p)))
    screen, status = 'article', nil
    X.show()                              -- what is not on the card yet is asked at the next page turn
  end
end

function on_load(c)
  math.randomseed(kit.now_ms() or 1)
  load_cfg()
  load_history()
  X.load_saved()
  find_packs()
  RES.start()
  keep_wifi(true)
  local ok, e = pcall(RES.resume)
  if not ok then
    results, results_q, results_top = {}, '', 1
    RES.start()
    ERR = tostring(e)
  end
end
function on_leave()
  pcall(RES.snapshot)
  pcall(RICH.close)
  pcall(function() ctx.net:keep_wifi(1) end)
end

if rawget(_G, '__TEST') then
  __TEST.api = { screen = function() return screen end, art = function() return art end, cfg = cfg,
                 results = function() return results end, history = function() return history end,
                 status = function() return status end, packs = function() return packs end,
                 source = function() return source end, rich = RICH, x = X }
end
