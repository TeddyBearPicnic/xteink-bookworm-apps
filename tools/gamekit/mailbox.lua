-- The reader's side of the shared mailbox (MIT; the other side is mailbox/worker.js). One request at a time.
-- Settings come from AppFiles/<app>/mailbox.txt (two lines: the address, the invitation) or are typed in.
local U = require('ui')
local M = { url = nil, token = nil, me = nil, people = {}, busy = nil, note = nil }
local job = nil
local function save() U.save('mailbox.txt', { { M.url or '', M.token or '', M.me or '' } }); local p = {}; for i, v in ipairs(M.people) do p[i] = v end; U.save('people.txt', p) end
function M.load()
  local r = U.rows('mailbox.txt')[1]; M.url, M.token, M.me = nil, nil, nil
  if r and r[2] ~= '' then M.url, M.token, M.me = r[1], r[2], r[3] end
  M.people = U.rows('people.txt')
end
function M.joined() return M.token ~= nil end
local function enc(s) return (tostring(s):gsub('[^%w%-%._~]', function(c) return ('%%%02X'):format(c:byte()) end)) end
local function unesc(s) return (s:gsub('\\(.)', function(c) return c == 'n' and '\n' or c == 't' and '\t' or c end)) end
local function parse(body)
  local out = {}
  for l in tostring(body or ''):gmatch('[^\n]+') do local f = {}; for x in (l .. '\t'):gmatch('([^\t]*)\t') do f[#f + 1] = unesc(x) end; out[#out + 1] = f end
  return out
end
-- fn(rows) when it went well, fn(nil, why) when not
function M.ask(path, o, label, fn, url)
  if job then return end
  local b = {}
  if M.token then b[1] = 'token=' .. enc(M.token) end
  for k, v in pairs(o or {}) do b[#b + 1] = k .. '=' .. enc(v) end
  local mine = { at = kit.now_ms() or 0, tries = 0 }
  job, M.busy = mine, label
  local function finish(rows, why) if job ~= mine then return end; job, M.busy = nil, nil; pcall(fn, rows, why); kit.refresh() end
  mine.finish = finish
  local go
  go = function()
    if job ~= mine then return end
    pcall(function() ctx.net:keep_wifi(120000) end)
    local ok, h, why = pcall(function()
      return ctx.net:request({ url = (url or M.url) .. '/api/' .. path, method = 'POST', body = table.concat(b, '&'), timeout_ms = 25000, headers = { ['content-type'] = 'application/x-www-form-urlencoded' } }, function(_, resp)
        local r = parse(type(resp) == 'table' and resp.body or resp and U.try(function() return resp.body end))
        if r[1] and r[1][1] == 'ok' then finish(r) else finish(nil, r[1] and r[1][1] == 'no' and r[1][2] or 'The mailbox did not answer. Is Wi-Fi on?') end
      end)
    end)
    if ok and h then mine.handle = h; return end
    if ok and why == 'busy' and mine.tries < 10 then mine.tries = mine.tries + 1; if pcall(function() return ctx:after(700, go) end) then return end end
    finish(nil, 'The reader could not ask. Is Wi-Fi on?')
  end
  go()
  -- a request that never answers must not lock the app
  pcall(function() ctx:after(40000, function() if job == mine then if mine.handle then pcall(function() mine.handle:cancel() end) end; finish(nil, 'No answer from the mailbox.') end end) end)
  kit.refresh()
end
function M.done() pcall(function() ctx.net:keep_wifi(1) end) end
function M.refresh_people(fn) M.ask('people', {}, 'Asking who is here', function(r, why) if r then M.people = {}; for i = 2, #r do M.people[#M.people + 1] = { r[i][1], r[i][2], r[i][3] or '' } end; save() end; if fn then fn(r, why) end end) end
function M.self() for _, p in ipairs(M.people) do if p[3] == 'me' then return p end end end
local function address(s) s = s:gsub('%s', ''):gsub('/+$', ''); if s ~= '' and not s:match('^https?://') then s = 'https://' .. s end; return s end
local form = { url = '', invite = '', name = '' }
local function from_card()
  local l = {}; for x in (U.fread('mailbox.txt') or ''):gmatch('[^\n]+') do l[#l + 1] = x end
  if l[1] then form.url = address(l[1]) end; if l[2] then form.invite = l[2]:gsub('%s', '') end
  return l[2] ~= nil
end
local looked = false
-- the screen that joins; S.join = M.join_screen(app)
function M.join_screen(app)
  return function(gg)
    if not looked then looked = true; from_card() end
    local W = kit.W
    U.head(gg, 'Join a mailbox', M.busy or 'Once, over Wi-Fi')
    local y = U.para(gg, 24, 84, W - 48, 'Your post goes through a small mailbox that a friend runs. They can give you its address and an invitation, or a file called mailbox.txt to put in ' .. U.folder(app) .. ' on the card.', 'small') + 14
    local function row(label, v, fn) U.text(gg, 24, y, label); U.btn(gg, 24, y + 24, W - 48, 54, v ~= '' and U.fit(v, W - 70, 'small') or 'Tap to type', fn, { font = 'small' }); y = y + 92 end
    row('Address', form.url, function() U.ask('Address of the mailbox', form.url, function(s) form.url = address(s) end, 120) end)
    row('Invitation', form.invite, function() U.ask('Your invitation', form.invite, function(s) form.invite = s:upper() end, 20) end)
    row('Your name, as friends will see it', form.name, function() U.ask('Your name', form.name, function(s) form.name = s end, 24) end)
    U.para(gg, 24, y + 4, W - 48, 'The same invitation works in Pen Pal, Message in a Bottle and Time Capsule Post. Whoever runs the mailbox could read what is waiting in it, so send nothing you would not put on a postcard.', 'small')
    U.bar(gg, { { 'Back', U.back }, { M.busy and 'Joining...' or 'Join', function()
      M.ask('join', { invite = form.invite, name = form.name }, 'Joining...', function(r, why)
        if not r then U.say('Not joined', why); return end
        M.url, M.token, M.me = form.url, r[1][2], r[1][3]; save()
        U.home(); M.refresh_people()
      end, form.url)
    end, { on = true, off = form.url == '' or form.invite == '' or form.name == '' or M.busy ~= nil } } })
  end
end
function M.leave() U.sure('Leave the mailbox?', 'Your name goes, and every letter to or from you that is still waiting is thrown away. Letters already on this reader stay.', 'Leave', function()
  M.ask('leave', {}, 'Leaving...', function(r, why) if r then M.url, M.token, M.me, M.people = nil, nil, nil, {}; save(); U.home() else U.say('Not yet', why) end end) end) end
-- choose a person: fn({ id, name })
function M.pick_screen(title, fn, with_me)
  return function(gg, arg)
    local list = {}; for _, p in ipairs(M.people) do if with_me or p[3] ~= 'me' then list[#list + 1] = p end end
    U.head(gg, title, M.busy or U.n(#list, 'person', 'people'))
    if #list == 0 then U.para(gg, 24, 100, kit.W - 48, 'Nobody else has joined yet. When they have, press "Look again".', 'medium') end
    local a, b = U.pager(gg, 'people', #list, 8, 678)
    for i = a, b do U.btn(gg, 24, 90 + (i - a) * 70, kit.W - 48, 60, list[i][2] .. (list[i][3] == 'me' and ' (me)' or ''), function() fn(list[i], arg) end) end
    U.bar(gg, { { 'Back', U.back }, { 'Look again', function() M.refresh_people(function(r, why) if not r then U.say('Not now', why) end end) end, { off = M.busy ~= nil } } })
  end
end
return M
