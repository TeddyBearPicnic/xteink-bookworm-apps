-- Margin Ghost (MIT; the printed passages are from Wuthering Heights, in the public domain): an old library book,
-- and somebody still writing in its margins.
local U = require('ui')
local T = require('story')
local W, H = kit.W, kit.H
-- the pencil on each page, then two things you can write back, each with the line that answers it on the next page
local P = {
  { 'What a bad place to put a guest. I would have asked for a different room.\n\n(Pardon the pencil. I know one should not. I have had this book rather a long time.)', { 'Who is this?', 'You can read this! Nobody has ever written back. I had to go and sit down, and then I remembered that I can\'t.' }, { 'You should not write in library books.', 'Quite right. I was a very strict reader once. It wears off. But you wrote back! In ink!' } },
  { 'I like a bed with a door. One could shut the whole world out of it and read until the candle went.\n\nI had a room over the chemist\'s, with a sloping ceiling. I hit my head on it every morning for six years. My name is Agnes.', { 'How long have you had the book?', 'I took it out on a Tuesday. It was raining. King George was not crowned yet, if that helps.' }, { 'Where are you now, Agnes?', 'Between page 24 and page 40, mostly. I get as far as the end papers on a dry day.' } },
  { 'She tries on her names like hats, look. Earnshaw, Heathcliff, Linton. I used to do that.\n\nAgnes Bell. Agnes Marchbanks. Agnes Marchbanks looked very well, but he married somebody in Leeds.', { 'I am sorry about Mr Marchbanks.', 'Oh, don\'t be. He read the last page first. I found out afterwards. One has escapes.' }, { 'Agnes Bell is a good name.', 'Do you think so? Nobody has said it aloud since the war. Would you? Once is enough. Thank you.' } },
  { 'I have done that. Fallen asleep on a page and woken with the words still swarming.\n\nI ought to tell you that I fell asleep over this one, on the Thursday. I had a cough. I was only going to rest my eyes until the end of the chapter.', { 'Agnes, did you die?', 'I believe I must have. Nobody actually said. One minute I was on page 30, and then I was on page 30.' }, { 'Did you finish the chapter?', 'That is just what I keep asking. I get to the end, and then it seems to be the beginning, and it is raining.' } },
  { 'Do you see? She writes in her book too. In the margins, because it was the only paper anyone gave her.\n\nI was so cross with whoever had pencilled in mine, when I first took it out. And then I had something to say and nobody to say it to.', { 'What did you want to say?', 'That the soup was cold, and that I was a little frightened. It looks very small written down. It was not small.' }, { 'I write in the margins too.', 'I knew it. I could tell by the way you hold the page. You people crease the corner and feel guilty.' } },
  { 'Poor little thing. "How little did I dream."\n\nI have been thinking about why I am still here. Other people go, you know. I see them go by at the edge of the page, quite cheerful. I think I have worked it out, and it is so stupid that I am ashamed to tell you.', { 'Tell me anyway.', 'The book is overdue. There. I never took it back. I had not had so much as a late slip in my life.' }, { 'You need not, if you would rather not.', 'That is kind. That is just what makes me want to. It is overdue. The book. I never took it back.' } },
  { 'I do not care for this part at night. But I always read it. That hand on the glass.\n\nI used to think that I was the man in the bed. Lately I am not so sure. Lately I think I am the one tapping.', { 'What would you need, to go?', 'To be brought back to the desk, I suppose, and stamped. And there would be the fine. A penny a week.' }, { 'You can come in, Agnes.', 'You are the first person who ever said so. He never did, you know. He piled the books against her.' } },
  { '"I had lost my way on the moor." It is only one line and it undoes me each time.\n\nI worked it out while you were away. A penny a week, since the spring of 1911. I was always good at sums. I have not got it. They do not put pockets in these.', { 'I will pay it.', 'You would? For a stranger? But we have read a whole chapter together. I suppose we are not strangers.' }, { 'They have stopped charging fines.', 'Stopped! Then what have I been so worried about? All this time! Oh, I could laugh. I am laughing. Look, it has gone all wobbly.' } },
  { 'Twenty years, and she thinks that is a long time to be out in the cold. She should try a hundred and some.\n\nI think I am ready now. There is a stamp at the front of the book, by the little pocket. If you would. Press hard. It is an old stamp.\n\nWhat shall you read next? Do write it down for the next person. In pencil, mind.\n\nYour friend in the margins,\nAgnes Bell' },
}
local at, day, pick, done = 1, nil, {}, false     -- the page, the day it was opened, what was written back
local function save() local r = { { 'P', at, day or '', done and 1 or 0 } }; for i, k in pairs(pick) do r[#r + 1] = { 'W', i, k } end; U.save('margin.txt', r) end
local function load()
  T.load_size(); at, day, pick, done = 1, nil, {}, false
  for _, r in ipairs(U.rows('margin.txt')) do
    if r[1] == 'P' then at, day, done = math.min(#P, tonumber(r[2]) or 1), tonumber(r[3]), r[4] == '1' elseif r[1] == 'W' then pick[tonumber(r[2])] = tonumber(r[3]) end
  end
end
local function wavy(gg, x, y, w) local p = {}; for i = 0, w // 8 do p[#p + 1] = x + i * 8; p[#p + 1] = y + (i % 2) * 3 end; if #p >= 4 then gg:polyline(p, { line_width = 1 }) end end
local S = {}
local function waiting() return pick[at] and day == U.today() end
local function turn() if pick[at] and at < #P then at, day = at + 1, U.today(); U.page.print, U.page.pencil = 1, 1; save() end end
function S.home(gg)
  U.head(gg, 'Margin Ghost', done and 'Returned' or 'Page ' .. (22 + at * 2) .. ' of a borrowed book')
  local x, y, w, h = 130, 96, W - 260, 300
  gg:rect(x, y, w, h, { line_width = 4, radius = 6 }); gg:line(x + 20, y, x + 20, y + h, { line_width = 2 })
  U.center(gg, x + 20, w - 20, y + 60, 'Wuthering', 'medium'); U.center(gg, x + 20, w - 20, y + 88, 'Heights', 'medium')
  gg:rect(x + 60, y + 170, w - 100, 74, { line_width = 1 }); U.center(gg, x + 60, w - 100, y + 180, 'Public'); U.center(gg, x + 60, w - 100, y + 206, 'Library')
  local text = done and 'The margins are quite clean now, except on the last page, where someone has written very lightly: "Thank you. It was a good one."'
    or at == 1 and not pick[1] and 'You found it in a box outside a shop. Somebody has been writing in the margins, and the pencil looks fresh.'
    or waiting() and 'You have written back. She takes her time. Look again tomorrow.' or 'The pencil on this page was not there yesterday.'
  U.para(gg, 40, 424, W - 80, text, 'medium', 5)
  U.btn(gg, 40, 584, W - 80, 66, done and 'Leaf through it' or 'Open the book', function()
    if not done and not waiting() then turn() end; U.page.print, U.page.pencil = 1, 1; U.go('page', done and 1 or at) end, { on = true })
  if done then U.btn(gg, 40, 664, W - 80, 56, 'Find another copy', function() U.sure('Begin again?', nil, 'Begin again', function() at, day, pick, done = 1, nil, {}, false; save() end) end)
  elseif waiting() and at < #P then U.btn(gg, 40, 664, W - 80, 56, 'I cannot wait', function() turn(); U.go('page', at) end)
  else U.text(gg, 40, 700, 'One page a day, if you can bear it.') end
end
function S.page(gg, n)
  U.head(gg, 'Page ' .. (22 + n * 2), 'Wuthering Heights, chapter 3')
  if S.n ~= n then S.n, S.t = n, T.file('p' .. n .. '.txt') end
  T.page(gg, 'print', S.t, { y = 84, bottom = 372, small = true })
  wavy(gg, 24, 384, W - 48)
  local pen = P[n][1]
  if n > 1 and pick[n - 1] then pen = P[n - 1][pick[n - 1] + 1][2] .. '\n\n' .. pen end
  T.page(gg, 'pencil', pen, { y = 398, bottom = pick[n] and 640 or n == #P and 660 or 600 })
  if n == #P then U.btn(gg, 40, 668, W - 80, 58, done and 'Stamped: returned' or 'Stamp it: returned', function() done = true; pick[n] = 1; save(); U.home() end, { on = true, off = done })
  elseif pick[n] then U.text(gg, 24, 650, 'You wrote:'); U.para(gg, 24, 676, W - 48, P[n][pick[n] + 1][1], 'medium', 2)
  else
    for k = 1, 2 do U.btn(gg, 16, 606 + (k - 1) * 62, W - 32, 54, P[n][k + 1][1], function() pick[n] = k; day = U.today(); save(); U.page.pencil = 1; U.say('You write it small, in the margin', 'The answer will be on the next page. She likes a day to think.') end) end
  end
  U.bar(gg, { { 'Shut the book', U.back }, { '< Page', function() U.arg = n - 1; U.page.print, U.page.pencil = 1, 1 end, { off = n == 1 } }, { 'Page >', function() U.arg = n + 1; U.page.print, U.page.pencil = 1, 1 end, { off = n >= (done and #P or at) } } })
end
U.run(S, { load = load })
if rawget(_G, '__TEST') then __TEST.api.state = function() return at, done end end
