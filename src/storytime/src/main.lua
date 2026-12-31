-- Silly Stories (MIT): five picture books for children. The child names the hero and chooses what happens in the middle;
-- the silly bits are made up afresh each time. The pictures are in data/, drawn by art/scenes.py.
local U = require('ui')
local W, H = kit.W, kit.H
-- {N} the hero's name, {F} something made up, {W} a silly noise
local NOISE = { 'KERPLONK', 'BLOOP', 'SPLONG', 'WOBBLEDOBBLE', 'FLUBBERDUB', 'BOING', 'SQUONK', 'PLIPPETY-POP', 'GADOOF', 'WHUMP' }
local B = {
  { id = 'd', who = 'dragon', name = 'Crumpet', title = 'The Dragon Who Sneezed Soup', about = 'Being different',
    f = { 'Banana', 'Jelly bean', 'Spaghetti', 'Purple carrot', 'Cheese and pickle', 'Pancake', 'Popcorn', 'Marshmallow' },
    { 'd1', '{N} was a small dragon with a big problem.\n\nOther dragons breathed fire. {N} sneezed soup.' },
    { 'd2', 'ACHOO! Tomato soup on the curtains.\n\nACHOO! Pea soup on Grandma.\n\n"Lovely," said Grandma. "It needs salt."' },
    { 'd3', 'At dragon school, everyone had to light a candle. {N} held the sneeze in. And in. And IN.\n\nSteam came out of both ears.' },
    ask = '"{W}!" went a tummy. The teacher turned round. What should {N} do?', { 'Hide in the cupboard', 'd5a', '{N} hid in the cupboard.\n\nBut soup is not good at hiding. It came out under the door, and it said hello to the teacher\'s shoes.' }, { 'Hold it in even harder', 'd5b', '{N} held on so hard that {N} blew up like a balloon.\n\n"Is that part of the lesson?" asked somebody at the back.' },
    { 'd6', 'Then... ACHOOOOO!\n\n{F} soup! It filled the school right up to the windows. Everybody went very quiet.' },
    { 'd7', '"It is... delicious," said the teacher.\n\n"Fire only burns the toast. But SOUP! {N}, may I have some more?"' },
    { 'd8', 'Now every Friday is Soup Day. {N} sneezes, and the others keep it warm with their fire.\n\n"Bless you!" they all shout, and hold out their bowls.' },
    lesson = 'The thing that makes you different may be just what everyone needs.', talk = 'What can you do in your own funny way?' },
  { id = 's', who = 'raccoon', name = 'Pockets', title = 'Who Stole the Socks?', about = 'Telling the truth',
    f = { 'cheese', 'pancakes', 'wet dog', 'strawberries', 'old boots', 'peanut butter', 'pickles', 'toast' },
    { 's1', 'On Button Street, the socks were going missing. Only one from every pair.\n\nNobody knew why.' },
    { 's2', '{N} the raccoon knew why.\n\n{N} had forty-one of them under the bed. They were warm, and they smelled of {F}.' },
    { 's3', '"Have you seen my other sock?" asked Mrs Duck. "No," said {N}.\n\n{W}! went the pile of socks. And it grew.' },
    ask = '"Have you seen MINE?" asked Fox. What should {N} say?', { '"It was the wind!"', 's5a', '"The wind took them," said {N}. "What wind?" said Fox.\n\n{W}! The pile grew so big that it lifted the bed up to the ceiling.' }, { '"It was a sock monster!"', 's5b', '"A sock monster?" said Fox. "What does it look like?"\n\n"Sort of... stripy," said {N}.\n\n{W}! went the pile. And it opened its eyes.' },
    { 's6', 'With every fib there were more socks. They came out of the windows. They came out of the chimney.\n\nIn the middle of them was one very small nose.' },
    { 's7', '"IT WAS ME!" shouted {N}. "I took them, and I am sorry!"\n\nPffffff, went the pile, like a balloon. Down it went, until it was only socks.' },
    { 's8', '{N} took every sock back. Mrs Duck was cross, for about a minute.\n\nThen she gave {N} a pair to keep. "These ones," she said, "you may tell everybody about."' },
    lesson = 'A fib gets bigger every time you feed it. The truth makes it small again.', talk = 'Is it ever hard to say "It was me"? What helps?' },
  { id = 'h', who = 'hippo', name = 'Plum', title = 'The Hippo Who Could Not Wait', about = 'Being patient',
    f = { 'jelly beans', 'raisins', 'cornflakes', 'blueberries', 'sprinkles', 'chocolate buttons', 'squashed bananas', 'marshmallows' },
    { 'h1', '{N} the hippo did everything fast. Fast breakfast. Fast bath.\n\nOnce, {N} finished a nap before it had started.' },
    { 'h2', 'It was Grandpa Tortoise\'s birthday, so {N} made a cake. Flour, eggs, and a big handful of {F}.\n\nInto the oven it went!' },
    { 'h3', '"One hour," said the recipe. {N} waited for one minute. Then {N} opened the oven to look.\n\n{W}! The cake sat down.' },
    ask = '{N} made another cake. How could {N} make this one go faster?', { 'Jump up and down', 'h5a', '{N} jumped. The cups jumped. The eggs jumped too, which is a thing eggs should never do.\n\nCake number two was as flat as a hat.' }, { 'Shout at it', 'h5b', '"HURRY UP, CAKE!" shouted {N}.\n\nThe cake got such a fright that it climbed out of the tin and asked to go home.' },
    { 'h6', 'Cake number three. This time {N} sat on both hands.\n\n{N} sang a song. {N} blew up balloons. {N} did not open the oven. Not even a bit.' },
    { 'h7', 'DING!\n\nThe cake was golden. It was gorgeous. It was so tall that it was wearing the lamp.' },
    { 'h8', 'There was a knock at the door. "Sorry I am late," said Grandpa Tortoise. "I set off on Tuesday."\n\n"That is all right," said {N}. "Good things take time."' },
    lesson = 'Some things cannot be hurried. Find something nice to do while you wait.', talk = 'What is the hardest thing to wait for?' },
  { id = 'b', who = 'penguin', name = 'Waddle', title = 'The Worst Band in the World', about = 'Keeping on trying',
    f = { 'a cow in a bathtub', 'a goose with a cold', 'a robot eating soup', 'forty cats on a slide', 'a door that needs oil', 'a very sad balloon', 'a bus full of ducks', 'an elephant on a trampoline' },
    { 'b1', '{N} the penguin found a trumpet in the snow, and blew it.\n\n{W}!\n\nA seal fell off the ice.' },
    { 'b2', '"That was terrible," said the seal, climbing back up. "May I join in?"\n\nThe seal played the saucepans. That was terrible too.' },
    { 'b3', 'Then Bear came, with a triangle. Together they sounded like {F}.\n\nThey were the worst band in the world. Even the snow tried to leave.' },
    ask = 'The big show was on Saturday! Where should {N} practise?', { 'In a cave', 'b5a', 'In the cave, every wrong note came back three times.\n\n"Toot," said {N}. "Toot, toot, toot," said the cave. "Now there are four of us," said {N}.' }, { 'In the bath', 'b5b', 'In the bath, the trumpet blew bubbles.\n\nThe bubbles were in tune. The trumpet was not. But {N} was very, very clean.' },
    { 'b6', 'On Monday they were bad. On Tuesday they were a bit less bad.\n\nOn Wednesday a fish put its head out and said, "Again!" Fish hardly ever say that.' },
    { 'b7', 'Saturday! One, two, three...\n\nIt was good! It was a bit wobbly. In the middle {N} played one enormous {W}, and that got the biggest cheer of all.' },
    { 'b8', '"How did you get so good?" asked a very small penguin.\n\n"First we were very, very bad," said {N}. "You have to do that bit first. Here. Have a go."' },
    lesson = 'Everyone is bad at a thing before they are good at it. Keep going.', talk = 'What was hard for you once, and is easy now?' },
  { id = 'c', who = 'fox', name = 'Ziggy', title = 'The Last Cookie', about = 'Sharing',
    f = { 'chocolate and jam', 'triple chocolate', 'peanut and honey', 'toffee and raisin', 'ginger and sprinkle', 'banana and fudge', 'caramel and crunchy bit', 'cherry and chocolate' },
    { 'c1', '{N} the fox and Badger were best friends.\n\nThen one day there was one cookie left. It was a {F} one. The very best kind.' },
    { 'c2', '"I saw it first," said {N}. "I SMELLED it first," said Badger.\n\nThey both held on. Nobody let go.' },
    { 'c3', 'They held on through lunch. They held on through the rain.\n\nA snail went past. After a while, it came back again.' },
    ask = '"We need a contest," said {N}. "What sort?" said Badger.', { 'A staring contest', 'c5a', 'They stared and they stared, until their eyes went {W}.\n\nNobody won. Well, a fly won. But the fly did not want a cookie.' }, { 'A race', 'c5b', 'They ran to the gate as fast as they could, both holding the cookie.\n\nThey got there at the very same time. Of course they did.' },
    { 'c6', 'It got dark. "I would rather have a friend than a cookie," said {N}.\n\n"Me too," said Badger.\n\nSNAP! They broke it in two.' },
    { 'c7', '"Ooh, lovely, supper!" said Duck, and ate Badger\'s half.\n\nSo {N} broke the other half in half. "Half of a half," said {N}, "is still a cookie."' },
    { 'c8', 'It was the smallest cookie they ever had, and the nicest.\n\nThen Duck came back. "Sorry about that," said Duck. "I have brought you forty more."' },
    lesson = 'Sharing makes a thing smaller, and much nicer.', talk = 'What do you like to share? What is hard to share?' },
}
-- pages: 1-3 the start, 4 the choice, 5 what comes of it, 6-8 the end, 9 the thing to remember
local LAST = 9
local book, page, now = nil, 1, {}                          -- now: { name, f, w, way } for the book that is open
local kept, seen = {}, {}
local function save()
  local r = {}
  for i, k in pairs(kept) do r[#r + 1] = { 'K', i, k.name, k.f, k.w, k.way or 0 } end
  for i in pairs(seen) do r[#r + 1] = { 'S', i } end
  U.save('stories.txt', r)
end
local function load()
  kept, seen = {}, {}
  for _, r in ipairs(U.rows('stories.txt')) do
    local i = tonumber(r[2])
    if i and B[i] then
      if r[1] == 'S' then seen[i] = true
      elseif r[1] == 'K' then local w = tonumber(r[6]); kept[i] = { name = r[3], f = tonumber(r[4]) or 1, w = tonumber(r[5]) or 1, way = w ~= 0 and w or nil } end
    end
  end
end
local turn = 0
local function roll(n, not_this)                            -- a number from 1 to n, not the one of last time
  turn = turn + 1
  local t = (kit.now_ms() or 0) + (tonumber(U.now().local_sec) or 0) * 7 + turn * 7919
  local k = (t * 48271 % 2147483647) % n + 1
  if k == not_this then k = k % n + 1 end
  return math.floor(k)
end

------------------------------------------------------------------ pictures: at most eight at a time
local live = {}
local function pics(gg, list)
  local want = {}
  for _, p in ipairs(list) do want[p[1]] = true end
  for n, im in pairs(live) do if not want[n] then pcall(function() im:release() end); live[n] = nil end end
  for _, p in ipairs(list) do
    if live[p[1]] == nil then
      local got = {}
      pcall(function()
        local r = ctx.package:open_text(p[1] .. '.txt', { max_line_bytes = 2048 })
        for i = 1, 60 do local l = r:read_line(); if not l then break end; got[i] = l end
        r:close()
      end)
      live[p[1]] = U.try(function() return ctx.image:decode(ctx.base64:decode(table.concat(got))) end)
    end
    if live[p[1]] then pcall(function() gg:image(live[p[1]], p[2], p[3]) end) end
  end
end

local function say(s) local b = B[book]; return (s:gsub('{(%u)}', { N = now.name, F = b.f[now.f], W = NOISE[now.w] })) end
-- big letters when they fit, smaller ones when the page is full
local function words(gg, s, y, bottom, x)
  x = x or 22
  for _, f in ipairs({ { 'large', 37, 18 }, { 'medium', 30, 14 }, { 'small', 24, 12 } }) do
    local ls, h = {}, 0
    for p in (s .. '\n\n'):gmatch('(.-)\n\n') do for _, l in ipairs(kit.wrap(p, f[1], W - 2 * x)) do ls[#ls + 1] = { l, h }; h = h + f[2] end; h = h + f[3] end
    h = h - f[3]
    if h <= bottom - y or f[1] == 'small' then
      local top = y + math.max(0, (bottom - y - h) // 2)
      for _, l in ipairs(ls) do U.text(gg, x, top + l[2], l[1], f[1]) end
      return
    end
  end
end

------------------------------------------------------------------ screens
local S = {}
local function open(fresh)
  local b, k = B[book], kept[book]
  if fresh or not k then now = { name = now.name or k and k.name or b.name, f = roll(#b.f, k and k.f), w = roll(#NOISE, k and k.w) }
  else now = { name = now.name or k.name, f = k.f, w = k.w, way = k.way } end
  kept[book] = now; save(); page = 1; U.go('read')
end
function S.home(gg)
  U.head(gg, 'Silly Stories', 'A little different every time')
  local list = {}
  for i, b in ipairs(B) do
    local y = 80 + (i - 1) * 129
    U.btn(gg, 12, y, W - 24, 118, '', function() book = i; now = { name = kept[i] and kept[i].name or b.name }; U.go('start') end)
    list[#list + 1] = { 'f_' .. b.who, 20, y + 5 }
  end
  pics(gg, list)
  for i, b in ipairs(B) do
    local y = 80 + (i - 1) * 129
    local ls = kit.wrap(b.title, 'medium', W - 164)
    for k = 1, math.min(2, #ls) do U.text(gg, 140, y + 18 + (k - 1) * 29, ls[k], 'medium') end
    U.text(gg, 140, y + 84, b.about .. (seen[i] and '  ·  read' or ''))
  end
end
function S.start(gg)
  local b = B[book]
  U.head(gg, b.title)
  pics(gg, { { b.id .. '1', 0, 74 } })
  U.center(gg, 0, W, 462, 'What is the ' .. b.who .. ' called?', 'medium')
  U.btn(gg, 60, 500, W - 120, 60, now.name, function() U.ask('The ' .. b.who .. '\'s name', now.name, function(s) s = s:gsub('[{}]', ''):gsub('^%s+', ''):gsub('%s+$', ''); if s ~= '' then now.name = s end end, 14) end, { font = 'large' })
  U.btn(gg, 60, 584, W - 120, 64, kept[book] and 'Make up a new one' or 'Tell me the story', function() open(true) end, { on = true })
  if kept[book] then U.btn(gg, 60, 662, W - 120, 56, 'The same as last time', function() open(false) end) end
end
local function forward()
  if page == 4 and not now.way then return false end
  if page < LAST then page = page + 1; if page == LAST then seen[book] = true; save() end return true end
  return false
end
local function back() if page > 1 then page = page - 1; return true end return false end
local function choose(k) now.way = k; kept[book] = now; save(); page = 5 end
function S.read(gg)
  local b = B[book]
  if page == 4 then
    pics(gg, { { 'f_' .. b.who, (W - 108) // 2, 60 } })
    words(gg, say(b.ask), 190, 400)
    for k = 1, 2 do U.btn(gg, 30, 430 + (k - 1) * 110, W - 60, 88, b[3 + k][1], function() choose(k) end, { on = false }) end
    U.center(gg, 0, W, 664, 'You choose!')
  elseif page == LAST then
    pics(gg, { { 'f_' .. b.who, (W - 108) // 2, 70 } })
    U.center(gg, 0, W, 200, 'The End', 'large')
    gg:rect(24, 260, W - 48, 176, { line_width = 3, radius = 16 }); words(gg, b.lesson, 272, 424, 46)
    U.center(gg, 0, W, 470, 'Something to talk about')
    words(gg, b.talk, 500, 600)
    U.btn(gg, 60, 640, W - 120, 60, 'Another story', function() U.home() end, { on = true })
  else
    local p = page <= 3 and b[page] or page == 5 and { b[3 + (now.way or 1)][2], b[3 + (now.way or 1)][3] } or b[page]
    pics(gg, { { p[1], 0, 0 } })
    words(gg, say(p[2]), 384, 724)
    U.hit(0, 0, W // 3, 728, back); U.hit(W // 3, 0, W - W // 3, 728, forward)
  end
  U.bar(gg, { { page > 1 and 'Back' or 'Close', function() if not back() then U.back() end end }, { page .. ' of ' .. LAST, function() end, { off = true } }, { 'Next', forward, { on = page ~= 4 and page < LAST, off = page == LAST or page == 4 and not now.way } } })
end
U.run(S, { load = load, turn = function(d) if U.cur ~= 'read' then return false end; if d > 0 then return forward() end return back() end,
  leave = function() for n, im in pairs(live) do pcall(function() im:release() end); live[n] = nil end end })
if rawget(_G, '__TEST') then __TEST.api.B = B; __TEST.api.page = function() return page end; __TEST.api.live = function() local n = 0; for _ in pairs(live) do n = n + 1 end return n end; __TEST.api.kept = function() return kept end end
