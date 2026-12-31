-- Book Club Kit (MIT): the next meeting, whose turn it is, cards with questions for any book, what everyone thought,
-- and the books behind you. club.txt: the meeting, the members, the books and the verdicts; cards.txt: used and kept cards.
local U = require('ui')
local W, H = kit.W, kit.H
local meet = { day = nil, time = '', place = '', title = '', by = '' }
local members, turn, snack = {}, 1, 2                -- names in the order of turns; whose pick; who brings snacks
local shelf = {}                                     -- { id, title, by, day, pick, say = { [name] = { stars, line } }, order }
local used, kept, card, deck = {}, {}, 1, 'new'
local sel, cal = nil, nil

local Q = {                                          -- { kind, question }
  { 'start', 'Describe the book in three words. Which three?' },
  { 'start', 'Where were you when you read most of it, and did that change it?' },
  { 'start', 'How long did it take before the book had you, if it ever did?' },
  { 'start', 'What did you expect from the cover, and what did you get?' },
  { 'start', 'Would you have picked it up on your own?' },
  { 'start', 'Did you read it slowly, or could you not stop? Why?' },
  { 'people', 'Who in the book would you invite to dinner? Who would you seat far away from them?' },
  { 'people', 'Who annoyed you most, and what does that say about you?' },
  { 'people', 'Who did you want to hear more from?' },
  { 'people', 'Which choice would you have made differently?' },
  { 'people', 'Whom did you trust, and were you right to?' },
  { 'people', 'Who changed the most between the first page and the last?' },
  { 'people', 'Did anyone in the book remind you of somebody you know?' },
  { 'people', 'Which two people in the book should have talked to each other much sooner?' },
  { 'place', 'Would you like to spend a week where the book is set? What would you pack?' },
  { 'place', 'What did you learn about a place or a time that was new to you?' },
  { 'place', 'Could the same thing happen today, in your own street?' },
  { 'place', 'Which room, landscape or street can you still see before you?' },
  { 'place', 'What does the book smell and sound like?' },
  { 'writing', 'Read out a sentence you marked. Why that one?' },
  { 'writing', 'What did the writer leave out, and did you miss it?' },
  { 'writing', 'Whose voice is telling this, and what are they not telling us?' },
  { 'writing', 'Was the book the right length? Which part would you cut, or keep going?' },
  { 'writing', 'Is the title a good one? What would you have called it?' },
  { 'writing', 'Did the beginning and the ending belong to each other?' },
  { 'writing', 'What did this writer do that you have not seen anyone else do?' },
  { 'feeling', 'Where did you laugh, or at least smile?' },
  { 'feeling', 'Was there a moment when you had to put the book down?' },
  { 'feeling', 'What made you angry?' },
  { 'feeling', 'Which page would you like to read again for the first time?' },
  { 'feeling', 'Did the book comfort you or trouble you?' },
  { 'feeling', 'At what point did you change your mind about something in it?' },
  { 'idea', 'What question is the book really asking?' },
  { 'idea', 'Do you agree with the book? Does the book agree with itself?' },
  { 'idea', 'Which other book, film or song would you put next to it?' },
  { 'idea', 'Who should read this, and who should be warned?' },
  { 'idea', 'What would somebody from a hundred years ago say about it?' },
  { 'idea', 'Is there something in it you would like to try, cook, visit or look up?' },
  { 'end', 'Would you change the ending? To what?' },
  { 'end', 'What happens the day after the last page?' },
  { 'end', 'What will you still remember in a year?' },
  { 'end', 'If you could ask the writer one thing, what would it be?' },
}
local KIND = {
  start = { 'To begin with', function(d) d.box(24, 8, 44, 82, 3); d.white({ 24, 8, 54, 18, 54, 98, 24, 90 }, 3); d.dot(47, 56, 3) end },
  people = { 'People', function(d) for _, q in ipairs({ { 28, 34 }, { 70, 34 } }) do d.disc(q[1], q[2], 12, 3); d.white({ q[1] - 20, 82, q[1] - 16, 60, q[1] - 6, 52, q[1] + 6, 52, q[1] + 16, 60, q[1] + 20, 82 }, 3) end end },
  place = { 'Time and place', function(d) d.line({ 6, 84, 94, 84 }, 3); d.white({ 12, 84, 12, 48, 32, 30, 52, 48, 52, 84 }, 3); d.fill(26, 62, 12, 22); d.white({ 56, 84, 74, 40, 92, 84 }, 3); d.disc(76, 20, 9, 3) end },
  writing = { 'The writing', function(d) d.white({ 20, 84, 26, 62, 74, 10, 88, 22, 40, 78 }, 3); d.line({ 64, 20, 78, 33 }, 3); d.poly({ 20, 84, 23, 73, 31, 80 }); d.line({ 8, 92, 34, 90, 60, 93, 90, 90 }, 2) end },
  feeling = { 'Feelings', function(d) d.poly({ 50, 88, 14, 50, 12, 32, 24, 18, 40, 20, 50, 34, 60, 20, 76, 18, 88, 32, 86, 50 }) end },
  idea = { 'Ideas', function(d) d.disc(50, 40, 25, 3); d.box(40, 63, 20, 18, 3, 3); d.line({ 41, 72, 59, 72 }, 2); d.line({ 44, 62, 42, 44, 50, 50, 58, 44, 56, 62 }, 2); for _, q in ipairs({ { 50, 2, 50, 9 }, { 12, 40, 19, 40 }, { 81, 40, 88, 40 }, { 22, 14, 28, 19 }, { 78, 14, 72, 19 } }) do d.line(q, 3) end end },
  ['end'] = { 'The last page', function(d) d.white({ 20, 10, 62, 10, 82, 30, 82, 92, 20, 92 }, 3); d.line({ 62, 10, 62, 30, 82, 30 }, 3); for i = 0, 2 do d.line({ 30, 42 + i * 11, 72 - i * 14, 42 + i * 11 }, 2) end; d.poly({ 60, 74, 72, 74, 72, 92, 66, 86, 60, 92 }) end },
}

local function save()
  local r = { { 'N', meet.day or '', meet.time, meet.place, meet.title, meet.by }, { 'T', turn, snack } }
  for _, m in ipairs(members) do r[#r + 1] = { 'M', m } end
  for _, b in ipairs(shelf) do
    r[#r + 1] = { 'B', b.id, b.title, b.by, b.day, b.pick }
    for _, n in ipairs(b.order) do r[#r + 1] = { 'V', b.id, n, b.say[n][1], b.say[n][2] } end
  end
  U.save('club.txt', r)
end
local function save_cards()
  local a, b = {}, {}
  for i = 1, #Q do if used[i] then a[#a + 1] = i end; if kept[i] then b[#b + 1] = i end end
  kit.write('cards.txt', 'used=' .. table.concat(a, ' ') .. '\nkept=' .. table.concat(b, ' ') .. '\ncard=' .. card .. '\n')
end
local function name(i) return #members > 0 and members[(i - 1) % #members + 1] or nil end
local function verdict(b, n) if not b.say[n] then b.say[n] = { 0, '' }; b.order[#b.order + 1] = n end return b.say[n] end

------------------------------------------------------------------ pictures

local function star(g, x, y, r, full)
  local p = {}
  for i = 0, 10 do local t, q = i * math.pi / 5, i % 2 == 0 and r or r * 0.45; p[#p + 1] = math.floor(x + math.sin(t) * q + 0.5); p[#p + 1] = math.floor(y - math.cos(t) * q + 0.5) end
  if full then g:polygon(p, { fill = true }) else g:polyline(p, { line_width = 2 }) end
end
local function table_with_books(gg, x, y)            -- a table, two cups, a pile of books and a lamp
  local d = U.pen(gg, x, y, 1)
  d.fill(0, 120, 340, 8, 2); d.line({ 30, 128, 18, 178 }, 4); d.line({ 310, 128, 322, 178 }, 4)
  for i, q in ipairs({ { 116, 98, 112 }, { 124, 76, 92 }, { 112, 54, 106 } }) do d.box(q[1], q[2], q[3], 21, 3, 3); d.line({ q[1] + 12, q[2] + 1, q[1] + 12, q[2] + 20 }, 2); d.fill(q[1] + 26, q[2] + 8, 34 + i * 6, 5) end
  for _, k in ipairs({ 40, 256 }) do d.white({ k, 92, k + 38, 92, k + 34, 119, k + 4, 119 }, 3); d.line({ k + 37, 97, k + 48, 98, k + 46, 109, k + 35, 111 }, 3); d.line({ k + 12, 82, k + 15, 75, k + 11, 68 }, 2); d.line({ k + 25, 82, k + 28, 75, k + 24, 68 }, 2) end
  d.white({ 164, 52, 164, 20, 146, 14, 126, 20, 126, 52, 146, 46 }, 3); d.white({ 164, 52, 164, 20, 182, 14, 202, 20, 202, 52, 182, 46 }, 3)
end

------------------------------------------------------------------ choosing a day

local FULL = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }
local WEEK = { 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday' }
local function long_day(d) return WEEK[(d + 3) % 7 + 1] .. ' ' .. U.date(d) end
local S = {}
function S.day(gg)
  local c = cal
  U.head(gg, c.title, 'Tap a day')
  local function move(n) local k = c.y * 12 + c.m - 1 + n; c.y, c.m = k // 12, k % 12 + 1 end
  U.btn(gg, 12, 90, 80, 56, '<', function() move(-1) end); U.btn(gg, W - 92, 90, 80, 56, '>', function() move(1) end)
  U.center(gg, 0, W, 104, FULL[c.m] .. ' ' .. c.y, 'large')
  for i, n in ipairs(WEEK) do U.center(gg, 12 + (i - 1) * 65, 65, 170, n:sub(1, 2)) end
  local first = U.days(c.y, c.m, 1)
  local n = (c.m == 12 and U.days(c.y + 1, 1, 1) or U.days(c.y, c.m + 1, 1)) - first
  for i = 0, n - 1 do
    local k = i + (first + 3) % 7
    local x, y = 12 + (k % 7) * 65, 200 + (k // 7) * 74
    if first + i == U.today() then gg:circle(x + 32, y + 34, 27, { line_width = 2 }) end
    if first + i == c.day then gg:rect(x + 3, y + 5, 59, 59, { line_width = 4, radius = 10 }) end
    U.center(gg, x, 65, y + 23, tostring(i + 1), 'medium')
    U.hit(x, y, 65, 74, function() U.back(); c.fn(first + i) end)
  end
  U.bar(gg, { { 'Back', U.back }, c.none and { 'Not fixed yet', function() U.back(); c.fn(nil) end } or nil })
end
local function choose_day(title, from, fn, none) local y, m = U.civil(from or U.today()); cal = { title = title, y = y, m = m, day = from, fn = fn, none = none }; U.go('day') end

------------------------------------------------------------------ screens

local function edit_book() U.ask('Which book are you reading?', meet.title, function(s) meet.title = s; save() end, 80) end
function S.home(gg)
  if #members == 0 and meet.title == '' and #shelf == 0 then
    U.head(gg, 'Book Club Kit', 'Everything but the biscuits')
    table_with_books(gg, 70, 130)
    U.para(gg, 40, 370, W - 80, 'Keep the next date, whose turn it is to choose, and what everyone really thought. There are ' .. #Q .. ' questions for when the talk goes quiet.', 'medium')
    U.btn(gg, 40, 560, W - 80, 64, 'Who is in the club?', function() U.go('members') end, { on = true }); U.btn(gg, 40, 636, W - 80, 64, 'What are you reading?', edit_book)
    U.bar(gg, { { 'Just the question cards', function() U.go('cards') end } })
    return
  end
  -- the next meeting, as an invitation
  gg:rect(14, 14, W - 28, 474, { line_width = 3, radius = 16 }); gg:rect(22, 22, W - 44, 458, { line_width = 1, radius = 10 })
  local n = meet.day and meet.day - U.today()
  U.center(gg, 0, W, 38, not n and 'Next meeting' or n == 0 and 'We meet today' or n == 1 and 'We meet tomorrow' or n > 1 and 'We meet in ' .. n .. ' days' or 'We met ' .. U.ago(-n), 'medium')
  local rows = kit.wrap(meet.title ~= '' and meet.title or 'No book chosen yet', 'large', W - 90)
  for i = 1, math.min(2, #rows) do U.center(gg, 0, W, (#rows > 1 and 82 or 100) + (i - 1) * 36, U.fit(i == 2 and table.concat(rows, ' ', 2) or rows[i], W - 80, 'large'), 'large') end
  U.center(gg, 0, W, 162, meet.by ~= '' and U.fit('by ' .. meet.by, W - 90) or 'tap to add the writer')
  U.hit(24, 74, W - 48, 76, edit_book); U.hit(24, 152, W - 48, 44, function() U.ask('Who wrote it?', meet.by, function(s) meet.by = s; save() end, 60) end)
  local function row(y, label, val, fn, draw)
    gg:line(46, y, W - 46, y); draw(U.pen(gg, 44, y + 10, 0.42))
    U.text(gg, 104, y + 8, label); U.text(gg, 104, y + 30, U.fit(val, W - 150, 'medium'), 'medium'); U.hit(24, y, W - 48, 68, fn)
  end
  row(202, 'When', meet.day and long_day(meet.day) .. (meet.time ~= '' and ', ' .. meet.time or '') or 'tap to choose a day', function()
    U.menu('When do you meet?', { { 'Choose the day', function() choose_day('When do you meet?', meet.day, function(d) meet.day = d; save() end, true) end }, { 'Set the time', function() U.ask('What time? Like 7:30 pm', meet.time, function(s) meet.time = s; save() end, 20) end } })
  end, function(d) d.box(8, 14, 84, 78, 5, 8); d.fill(8, 14, 84, 22, 4); d.line({ 28, 4, 28, 20 }, 7); d.line({ 72, 4, 72, 20 }, 7); d.fill(54, 58, 20, 18) end)
  row(270, 'Where', meet.place ~= '' and meet.place or 'tap to write', function() U.ask('Where do you meet?', meet.place, function(s) meet.place = s; save() end, 60) end, function(d) d.box(20, 44, 60, 48, 5); d.white({ 8, 48, 50, 8, 92, 48 }, 5); d.fill(42, 62, 16, 30) end)
  local function pass(who) return function() if #members == 0 then U.go('members') else U.page.who = 1; U.go('who', who) end end end
  row(338, 'Whose pick', name(turn) or 'add the members first', pass('turn'), function(d) d.box(14, 10, 72, 80, 5, 4); d.line({ 30, 12, 30, 88 }, 4); star(gg, 44 + 24, 338 + 10 + 21, 10, true) end)
  row(406, 'Snacks', name(snack) or 'add the members first', pass('snack'), function(d) d.disc(50, 50, 38, 5); for _, q in ipairs({ { 38, 36 }, { 62, 42 }, { 44, 62 }, { 66, 66 } }) do d.dot(q[1], q[2], 6) end end)
  U.btn(gg, 12, 500, 224, 66, 'Question cards', function() U.go('cards') end, { on = n == 0 }); U.btn(gg, 244, 500, 224, 66, 'Members', function() U.go('members') end)
  U.btn(gg, 12, 576, 224, 66, 'The shelf', function() U.page.shelf = 1; U.go('shelf') end); U.btn(gg, 244, 576, 224, 66, 'Invitation', function()
    local t = 'Book club\n\n' .. (meet.title ~= '' and 'We are reading ' .. meet.title .. (meet.by ~= '' and ' by ' .. meet.by or '') .. '.\n' or '') .. (meet.day and 'We meet on ' .. long_day(meet.day) .. (meet.time ~= '' and ' at ' .. meet.time or '') .. (meet.place ~= '' and ', ' .. meet.place or '') .. '.\n' or meet.place ~= '' and 'We meet here: ' .. meet.place .. '.\n' or '')
      .. (name(turn) and 'The book is ' .. name(turn) .. "'s pick.\n" .. (#members > 1 and 'Snacks: ' .. name(snack) .. '.\n' or '') or '')
    if U.fwrite('Next meeting.txt', t) then U.say('Saved', 'Connect the reader to a computer. ' .. U.folder('bookclub') .. '/Next meeting.txt is ready to paste into a message.') else U.say('Not saved', 'The reader did not let the app write the file.') end
  end)
  U.para(gg, 24, 656, W - 48, 'After the meeting the book goes on the shelf, everyone says what they thought, and the turns move on.')
  U.bar(gg, { { 'We met', function()
    U.sure('Did you talk about ' .. U.fit(meet.title, 240, 'medium') .. '?', name(turn) and #members > 1 and 'It goes on the shelf. The next pick is for ' .. name(turn + 1) .. ', the snacks for ' .. name(snack + 1) .. '.' or 'It goes on the shelf.', 'Yes, we met', function()
      local id = 0
      for _, b in ipairs(shelf) do id = math.max(id, b.id) end
      local b = { id = id + 1, title = meet.title, by = meet.by, day = meet.day and meet.day <= U.today() and meet.day or U.today(), pick = name(turn) or '', say = {}, order = {} }
      table.insert(shelf, 1, b)
      if #members > 0 then turn, snack = turn % #members + 1, snack % #members + 1 end
      meet.title, meet.by, meet.day = '', '', nil; save(); sel = b; U.page.say = 1; U.go('book')
    end)
  end, { off = meet.title == '', on = meet.title ~= '' and n ~= nil and n <= 0 } } })
end
function S.who(gg, what)
  U.head(gg, what == 'turn' and 'Whose pick is it?' or 'Who brings the snacks?')
  local a, b = U.pager(gg, 'who', #members, 8, 684)
  for i = a, b do U.btn(gg, 40, 80 + (i - a) * 74, W - 80, 64, U.fit(members[i], 340, 'medium'), function() if what == 'turn' then turn = i else snack = i end; save(); U.back() end, { on = i == (what == 'turn' and turn or snack) }) end
  U.bar(gg, { { 'Back', U.back } })
end
function S.members(gg)
  U.head(gg, 'Members', #members == 0 and 'In the order you take turns' or 'The turn goes down the list and starts again')
  if #members == 0 then
    for i = 0, 6 do local t = i * 2 * math.pi / 7; local d = U.pen(gg, math.floor(240 + math.cos(t) * 120) - 36, math.floor(260 + math.sin(t) * 100) - 34, 0.72); d.disc(50, 30, 18, 3); d.white({ 18, 88, 24, 62, 40, 52, 60, 52, 76, 62, 82, 88 }, 3) end
    U.para(gg, 40, 440, W - 80, 'Add everybody in the order in which you choose the books. You can change the order later.', 'medium')
  end
  local a, b = U.pager(gg, 'mem', #members, 8, 684)
  for i = a, b do
    local y, n = 78 + (i - a) * 75, members[i]
    gg:rect(12, y, W - 24, 67, { line_width = i == turn and 4 or 2, radius = 10 })
    local tag = i == turn and i == snack and 'picks, and snacks' or i == turn and 'picks the book' or i == snack and 'brings snacks' or ''
    U.text(gg, 28, y + 22, i .. '.', 'medium'); U.text(gg, 66, y + 22, U.fit(n, W - 110 - kit.width(kit.font('small'), tag), 'medium'), 'medium'); U.right(gg, W - 28, y + 24, tag)
    U.hit(12, y, W - 24, 67, function()
      local function swap(k) members[i], members[k] = members[k], members[i]; if turn == i then turn = k elseif turn == k then turn = i end; if snack == i then snack = k elseif snack == k then snack = i end; save() end
      local m = { { 'It is their pick now', function() turn = i; save() end } }
      if i > 1 then m[#m + 1] = { 'Earlier in the order', function() swap(i - 1) end } end
      if i < #members then m[#m + 1] = { 'Later in the order', function() swap(i + 1) end } end
      m[#m + 1] = { 'Change the name', function() U.ask('Name', n, function(s)
        if s == '' or s == n then return end
        for _, o in ipairs(members) do if o == s then U.say('There is a ' .. s .. ' already', 'Add a letter, so you can tell them apart.') return end end
        members[i] = s
        for _, q in ipairs(shelf) do
          if q.pick == n then q.pick = s end
          if q.say[n] and not q.say[s] then q.say[s], q.say[n] = q.say[n], nil; for k, o in ipairs(q.order) do if o == n then q.order[k] = s end end end
        end
        save() end, 30) end }
      m[#m + 1] = { 'Leaves the club', function() U.sure(n .. ' leaves the club?', 'What they said about past books stays on the shelf.', 'Leaves', function()
        table.remove(members, i); if turn > i then turn = turn - 1 end; if snack > i then snack = snack - 1 end
        turn, snack = turn > #members and 1 or turn, snack > #members and 1 or snack; save() end) end }
      U.menu(n, m)
    end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Add someone', function() U.ask('Name', '', function(s)
    if s == '' then return end
    for _, o in ipairs(members) do if o == s then U.say('There is a ' .. s .. ' already', 'Add a letter, so you can tell them apart.') return end end
    members[#members + 1] = s; if #members == 2 then snack = turn % 2 + 1 elseif #members == 1 then turn, snack = 1, 1 end; U.page.mem = (#members + 7) // 8; save() end, 30) end, { on = true } } })
end

local function pile() local o = {}; for i = 1, #Q do if deck == 'all' or deck == 'new' and not used[i] or deck == 'kept' and kept[i] then o[#o + 1] = i end end return o end
local function step(d)                               -- the next or the previous card of the pile, in order
  local o = pile()
  if #o == 0 then return end
  if d > 0 then for _, i in ipairs(o) do if i > card then card = i; save_cards(); return end end; card = o[1]
  else for k = #o, 1, -1 do if o[k] < card then card = o[k]; save_cards(); return end end; card = o[#o] end
  save_cards()
end
local function draw_card() local o = pile(); for k = #o, 1, -1 do if o[k] == card then table.remove(o, k) end end; if #o > 0 then card = o[math.random(1, #o)]; save_cards() end end
function S.cards(gg)
  local o = pile()
  for i, t in ipairs({ { 'new', 'Not used yet' }, { 'kept', 'Favourites' }, { 'all', 'All ' .. #Q } }) do
    U.btn(gg, 12 + (i - 1) * 154, 10, 148, 48, t[2], function() deck = t[1]; local p, here = pile(), false; for _, k in ipairs(p) do if k == card then here = true end end; if not here and p[1] then card = p[math.random(1, #p)]; save_cards() end end, { on = deck == t[1], font = 'small' })
  end
  if #o == 0 then
    for i = 0, 2 do gg:rect(120 + i * 14, 170 - i * 12, 200, 260, { fill = true, color = 0, radius = 14 }); gg:rect(120 + i * 14, 170 - i * 12, 200, 260, { line_width = 2, radius = 14 }) end
    star(gg, 248, 276, 44, deck == 'kept')
    U.para(gg, 40, 470, W - 80, deck == 'kept' and 'No favourites yet. When a question gets everyone talking, tap Keep it on the card.' or 'You have used every card. What a lot of talking that was.', 'medium')
    U.bar(gg, { { 'Back', U.back }, deck == 'new' and { 'Shuffle them all in', function() used = {}; save_cards() end, { on = true } } or nil })
    return
  end
  local q = Q[card]
  gg:rect(40, 72, W - 64, 480, { line_width = 2, radius = 20 }); gg:rect(32, 80, W - 64, 480, { fill = true, color = 0, radius = 20 }); gg:rect(32, 80, W - 64, 480, { line_width = 2, radius = 20 })
  gg:rect(22, 90, W - 60, 480, { fill = true, color = 0, radius = 20 }); gg:rect(22, 90, W - 60, 480, { line_width = 4, radius = 20 })
  local cw = W - 60
  KIND[q[1]][2](U.pen(gg, 22 + (cw - 100) // 2, 122, 1)); U.center(gg, 22, cw, 238, KIND[q[1]][1])
  gg:line(180, 270, 22 + cw - 158, 270)
  local rows = kit.wrap(q[2], 'large', cw - 60)
  for i, l in ipairs(rows) do U.center(gg, 22, cw, 390 - #rows * 20 + (i - 1) * 40, l, 'large') end
  if kept[card] then star(gg, 58, 126, 18, true) end
  U.center(gg, 22, cw, 532, used[card] and 'used' or 'card ' .. card)
  U.hit(22, 90, cw // 2, 480, function() step(-1) end); U.hit(22 + cw // 2, 90, cw // 2, 480, function() step(1) end)
  U.btn(gg, 12, 590, 224, 62, used[card] and 'Not used after all' or 'We used it', function() used[card] = not used[card] or nil; save_cards(); if used[card] and deck == 'new' then draw_card() end end)
  U.btn(gg, 244, 590, 224, 62, kept[card] and 'Stop keeping it' or 'Keep it', function() kept[card] = not kept[card] or nil; save_cards(); if deck == 'kept' and not kept[card] then step(1) end end)
  U.center(gg, 0, W, 680, U.n(#o, 'card') .. ' here. Tap it to leaf through.')
  U.bar(gg, { { 'Back', U.back }, { 'Draw a card', draw_card, { on = true, off = #o < 2 } } })
end

local function average(b) local n, s = 0, 0; for _, v in pairs(b.say) do if v[1] > 0 then n = n + 1; s = s + v[1] end end return n > 0 and s / n or nil, n end
local function by_day() table.sort(shelf, function(a, b) if a.day ~= b.day then return a.day > b.day end return a.id > b.id end) end
local function met_on(b) choose_day('When did you meet, more or less?', b.day, function(d) b.day = d; by_day(); save() end) end
local function add_past()
  U.ask('Which book did you read?', '', function(s)
    if s == '' then return end
    local id = 0
    for _, b in ipairs(shelf) do id = math.max(id, b.id) end
    sel = { id = id + 1, title = s, by = '', day = U.today(), pick = '', say = {}, order = {} }
    shelf[#shelf + 1] = sel; by_day(); save(); U.page.say = 1; U.go('book'); met_on(sel)
  end, 80)
end
function S.shelf(gg)
  U.head(gg, 'The shelf', #shelf == 0 and 'The books you have read together' or U.n(#shelf, 'book') .. ' together')
  if #shelf == 0 then table_with_books(gg, 70, 150); U.para(gg, 40, 380, W - 80, 'Nothing here yet. After your meeting tap We met, and the book lands here with everyone\'s verdict. You can also add the ones from before.', 'medium') end
  local a, b = U.pager(gg, 'shelf', #shelf, 8, 684)
  local n = b - a + 1
  if #shelf > 0 then gg:rect(12, 664, W - 24, 7, { fill = true, radius = 2 }) end
  for i = a, b do                                    -- a pile of books: the latest on top
    local q = shelf[i]
    local y, dx, w = 664 - (n - (i - a)) * 71, 20 + (q.id * 13) % 26, 400 - (q.id * 29) % 40
    gg:rect(dx, y + 2, w, 69, { line_width = 3, radius = 8 }); gg:line(dx + 16, y + 4, dx + 16, y + 68, { line_width = 2 }); gg:line(dx + w - 14, y + 4, dx + w - 14, y + 68)
    U.text(gg, dx + 28, y + 12, U.fit(q.title, w - 50, 'medium'), 'medium')
    local v = average(q)
    U.text(gg, dx + 28, y + 42, U.fit(q.by ~= '' and q.by or U.date(q.day, true), w - 180))
    if v then for k = 1, 5 do star(gg, dx + w - 130 + k * 19, y + 51, 8, k <= math.floor(v + 0.5)) end end
    U.hit(0, y, W, 71, function() sel = q; U.page.say = 1; U.go('book') end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ An earlier book', add_past, { on = #shelf == 0 } } })
end
function S.book(gg)
  local b = sel
  U.para(gg, 14, 10, W - 28, U.fit(b.title, W * 2 - 100, 'large'), 'large', 2)
  U.text(gg, 14, 88, U.fit((b.by ~= '' and 'by ' .. b.by .. '. ' or '') .. 'We met ' .. U.date(b.day, true) .. (b.pick ~= '' and ', ' .. b.pick .. "'s pick" or ''), W - 28))
  local v, n = average(b)
  if v then for k = 1, 5 do star(gg, 14 + k * 34 - 16, 138, 15, k <= math.floor(v + 0.5)) end; U.text(gg, 200, 130, ('%.1f from %s'):format(v, U.n(n, 'reader'))) else U.text(gg, 14, 128, 'What did everyone think?', 'medium') end
  local names, seen = {}, {}
  for _, m in ipairs(members) do names[#names + 1] = m; seen[m] = true end
  for _, m in ipairs(b.order) do if not seen[m] then names[#names + 1] = m end end
  if #names == 0 then U.para(gg, 40, 260, W - 80, 'Add the members of the club, and each of them gets a line here.', 'medium'); U.btn(gg, 40, 360, W - 80, 60, 'Members', function() U.go('members') end) end
  local a, z = U.pager(gg, 'say', #names, 4, 684)
  for i = a, z do
    local m, y = names[i], 170 + (i - a) * 127
    local s = b.say[m] or { 0, '' }
    gg:rect(12, y, W - 24, 119, { line_width = 2, radius = 10 })
    U.text(gg, 26, y + 15, U.fit(m, 180, 'medium'), 'medium')
    for k = 1, 5 do star(gg, 222 + k * 44 - 8, y + 27, 16, k <= s[1]); U.hit(192 + k * 44, y + 1, 44, 52, function() local q = verdict(b, m); q[1] = q[1] == k and 0 or k; save() end) end
    if s[2] ~= '' then U.para(gg, 26, y + 60, W - 60, '"' .. s[2] .. '"', 'small', 2) else U.text(gg, 26, y + 68, 'tap to write a one-line verdict') end
    U.hit(12, y + 54, W - 24, 65, function() U.ask(m .. ' says', s[2], function(t) verdict(b, m)[2] = t; save() end, 90) end)
  end
  U.bar(gg, { { 'Back', U.back }, { 'More', function()
    U.menu(U.fit(b.title, 360, 'medium'), {
      { 'Change the title', function() U.ask('Title', b.title, function(s) if s ~= '' then b.title = s; save() end end, 80) end }, { 'Who wrote it', function() U.ask('Who wrote it?', b.by, function(s) b.by = s; save() end, 60) end },
      { 'When we met', function() met_on(b) end },
      { 'Take it off the shelf', function() U.sure('Take it off the shelf?', 'What everyone said goes too. This cannot be undone.', 'Take it off', function() for i, q in ipairs(shelf) do if q == b then table.remove(shelf, i) break end end; save(); U.back() end) end } })
  end } })
end

U.run(S, { load = function()
    members, shelf = {}, {}
    local by = {}
    for _, f in ipairs(U.rows('club.txt')) do
      if f[1] == 'N' then meet = { day = tonumber(f[2]), time = f[3] or '', place = f[4] or '', title = f[5] or '', by = f[6] or '' }
      elseif f[1] == 'T' then turn, snack = tonumber(f[2]) or 1, tonumber(f[3]) or 1
      elseif f[1] == 'M' then members[#members + 1] = f[2]
      elseif f[1] == 'B' then local b = { id = tonumber(f[2]) or 0, title = f[3], by = f[4] or '', day = tonumber(f[5]) or 0, pick = f[6] or '', say = {}, order = {} }; shelf[#shelf + 1] = b; by[b.id] = b
      elseif f[1] == 'V' and by[tonumber(f[2])] then local v = verdict(by[tonumber(f[2])], f[3]); v[1], v[2] = tonumber(f[4]) or 0, f[5] or '' end
    end
    local k = kit.kv(kit.read('cards.txt'))
    used, kept, card = {}, {}, Q[tonumber(k.card)] and tonumber(k.card) or math.random(1, #Q)
    for n in (k.used or ''):gmatch('%d+') do used[tonumber(n)] = true end
    for n in (k.kept or ''):gmatch('%d+') do kept[tonumber(n)] = true end
    if used[card] then local o = pile(); card = o[1] or card end
  end,
  turn = function(d) if U.cur == 'cards' then step(d); return true end end })
if rawget(_G, '__TEST') then
  __TEST.api.state = function() return { turn = turn, snack = snack, members = members, shelf = shelf, card = card, used = used, kept = kept } end
  __TEST.api.count = #Q; __TEST.api.show = function(i) deck, card = 'all', i end
end
