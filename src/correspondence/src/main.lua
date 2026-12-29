-- The Correspondence (MIT): seven letters from a lighthouse, and how you choose to answer them.
local U = require('ui')
local T = require('story')
local W, H = kit.W, kit.H
-- open: how a letter begins after each kind of answer (warm, curious, plain); body; the three answers
local L = {
  { body = 'Dear Sir or Madam,\n\nI hope you will forgive a letter from a stranger. Yours is the only address I have. It was written inside the lid of a tea chest that came ashore here on Tuesday, empty, and very little the worse.\n\nI keep the light at Corran Head. There is myself, and a goat. The boat comes once a week if the sea allows, which is to say about twice a month.\n\nDo you want your tea chest back?\n\nYours faithfully,\nH. Marlow',
    { 'Keep it, please. I hope it is useful, and that you and the goat are dry.', 'How did it get there? I sent it to my brother in Canada, full.', 'Please return it when convenient. I enclose the postage.' } },
  { open = { 'Dear Friend (if I may),\n\nThat was a kind answer. The goat sleeps in it. She has never been so proud.', 'Dear Tea Chest,\n\nThen we have a mystery, and I am obliged to you. I have had no mystery since the business of the left boot.', 'Dear Correspondent,\n\nThe postage is received with thanks. The chest is less easily returned, as the goat is in it.' },
    body = 'You ask, or you do not ask but I shall tell you, what it is like here. It is like living inside a clock. Every nine seconds the light goes round, and one gets so used to it that on the mainland I cannot sleep for the dark.\n\nI talk to the ships. They cannot hear me. I say, "That is Corran Head, mind the reef," eleven thousand times a night, in light.\n\nWhat do you do, in the evenings?\n\nH. Marlow',
    { 'I sit by the window, mostly. I shall think of the light now, when I do.', 'I read. Tell me about the left boot.', 'I work late. There is not much to tell.' } },
  { open = { 'My dear Friend,\n\nI went out on the gallery at nine on Sunday and thought: there is a window, somewhere behind all that weather.', 'My dear Reader,\n\nThe left boot came ashore in \'31, laced, polished, and full of plums. The right one never came. I still look.', 'Dear Correspondent,\n\nThere is always something to tell. I used to think there was not, and then I kept a log for nineteen years and it came to forty volumes.' },
    body = 'We had a gale from Monday to Thursday. I did not go to bed. On the third night a pane went in the lantern, and I stood and held a blanket to the gap with my back until it was light. I do not tell you this to be admired. I tell you because on the third night I found that I was composing a letter.\n\nIt has been a long time since I had anyone to describe things to.\n\nI ought to say that the H stands for Harriet. People assume.\n\nHarriet Marlow',
    { 'Dear Harriet: I am so glad you told me. Please sleep. I will hold the blanket.', 'Dear Harriet: how does a woman come to be keeping a light?', 'Dear Miss Marlow: I had assumed. I apologise.' } },
  { open = { 'My dear,\n\nI slept eleven hours. I do not think I had been told to since I was a child.', 'My dear Inquirer,\n\nMy father kept it, and then he was ill and I kept it for him, and then he was dead and I did not mention it to anybody for two years. By then they had got used to the handwriting.', 'Dear Friend,\n\nYou need not apologise. You are the first who ever has.' },
    body = 'I have some news, and I do not know what sort it is. A man came on the boat, with a case and a very clean collar. He measured the lantern room. They are going to put in a machine.\n\nIt will light itself at dusk and put itself out at dawn. It does not need tea. He was quite kind about it. He said I should be glad of the rest.\n\nI showed him the reef, and he wrote it down.\n\nHarriet',
    { 'Oh, Harriet. Come and be angry at my kitchen table. There is always a chair.', 'When? And can a machine see a boat in trouble?', 'It was bound to come. You should ask them for a pension.' } },
  { open = { 'My dear,\n\nI read that you had a chair, and I had to put the letter down and go and see to the goat, who did not need seeing to.', 'My dear,\n\nI asked him exactly that. He looked at his shoes. It cannot. It can only say the one thing.', 'My dear,\n\nI asked, as you said I should. They had not thought of it. They are thinking of it now. I was very stiff with them. You would have been proud.' },
    body = 'The last night will be the thirtieth. After that it will be done without me.\n\nI have been cleaning things that are clean. I have written up the log to the last page. I find I cannot think who I am if I am not the person who does this.\n\nIt is a silly question to put to somebody one has never met. But you know me better than anyone I have, so I ask it. What does one do, after?\n\nHarriet',
    { 'One comes to tea. And then one stays, for as long as one likes.', 'One finds the right boot. I mean it. Go and look for things.', 'One gets up, and has breakfast. After that it gets easier.' } },
  { open = { 'My dear,\n\nI have read your letter to the goat. She has no objection to travelling.', 'My dear,\n\nI laughed out loud, alone, on a rock, in a gale. I had forgotten that one could.', 'My dear,\n\nThat is the most sensible thing that anyone has said to me. I have written it inside the log.' },
    body = 'It is the thirtieth. I am writing this in the lantern room, and it is ten to midnight.\n\nThere was a boat tonight. A little one with no business to be out, going straight for the reef. The machine would have gone on saying its one thing. I put my hand over the glass and took it away again. Long, short, long, until they turned.\n\nThey will never know that it was anybody. But I wanted someone to.\n\nIn ten minutes I shall go down the stairs, all hundred and four. I shall not count them. I have your letters in my coat.\n\nHarriet',
    { 'I know that it was somebody. I always shall. Come down the stairs, my dear.', 'Then put that in the log, and take the log with you. Someone should write it.', 'That was well done. Wrap up warm for the crossing.' } },
}
local E = {
  { 'The kitchen table', 'My dear,\n\nThis is not going by post. I am writing it on the train, so as to have something to do with my hands.\n\nThe goat has eaten a timetable. I have one bag, forty volumes of log, and the tea chest, which I am returning, as I ought to have done in the first place.\n\nYou said there was always a chair. I have been trying to think what I shall say when you open the door, and all that I can think of is: that is Corran Head, mind the reef.\n\nWe get in at ten past four. It is just getting dark.\n\nPut a light in the window.\n\nHarriet' },
  { 'The right boot', 'My dear,\n\nThree months, and I have been to eleven beaches. I have found a bell, a door, a tin of Danish biscuits (excellent), and a wedding ring, which I have returned to a very surprised man in Hull.\n\nA publisher has taken the log. Not all of it! He says that nobody wants to read forty volumes of weather, and I said that he had clearly never been lonely. We have agreed on one volume. You are in it. I have called you The Tea Chest.\n\nYou will not believe what came in this morning at Whitburn, laced, polished, and full of sand.\n\nI am bringing it to show you.\n\nHarriet' },
  { 'Breakfast', 'My dear Friend,\n\nI got up, and had breakfast. You were right. It took about forty breakfasts.\n\nI have two rooms in the harbour, and the pension, thanks to you. From the back one I can see Corran Head. The machine keeps very good time. I used to lie there hating it. Lately I have begun to say good night to it. It is doing its best.\n\nI teach some of the boat children their signals. Long, short, long. One never knows.\n\nWrite when you can. There is always something to tell. You taught me that, or I taught you; I forget which way round it went.\n\nYour friend,\nHarriet' },
}
local sent, day = {}, nil
local function save() local r = { { 'D', day or '' } }; for i, k in ipairs(sent) do r[#r + 1] = { 'S', i, k } end; U.save('letters.txt', r) end
local function load()
  T.load_size(); sent, day = {}, nil
  for _, r in ipairs(U.rows('letters.txt')) do if r[1] == 'D' then day = tonumber(r[2]) elseif r[1] == 'S' then sent[tonumber(r[2])] = tonumber(r[3]) end end
end
local function ending()
  local n = { 0, 0, 0 }
  for _, k in ipairs(sent) do n[k] = n[k] + 1 end
  local b = sent[#sent] or 1
  for k = 1, 3 do if n[k] > n[b] then b = k end end
  return b
end
local function total() return #sent + 1 end                       -- letters that have been written to you
local function arrived() return (day and U.today() <= day) and total() - 1 or total() end
local function letter(i)
  if i > #L then return E[ending()][2] end
  return (L[i].open and L[i].open[sent[i - 1]] .. '\n\n' or '') .. L[i].body
end
local S = {}
function S.home(gg)
  local n = arrived(); local new = n == total() and n <= #L
  U.head(gg, 'The Correspondence', n > #L and 'Complete' or #sent == 0 and 'A letter for you' or U.n(#sent, 'letter') .. ' sent')
  if new or n > #L then
    T.envelope(gg, 40, 120, W - 80, 230, n > #L and 'By hand' or 'From H. Marlow, Corran Head', 'No ' .. n); U.hit(40, 120, W - 80, 230, function() U.page.letter = 1; U.go('letter', n) end)
    U.para(gg, 40, 376, W - 80, n > #L and 'The last of the letters.' or n == 1 and 'The hand is small and upright, and there is salt on the envelope.' or 'The boat got through.', 'medium', 3)
    U.btn(gg, 40, 480, W - 80, 66, 'Read it', function() U.page.letter = 1; U.go('letter', n) end, { on = true })
  else
    T.envelope(gg, 110, 150, W - 220, 170, nil, nil, true)
    U.para(gg, 40, 370, W - 80, 'Your letter is on its way to Corran Head. With luck the boat brings an answer tomorrow.', 'medium', 4)
    U.btn(gg, 40, 500, W - 80, 60, 'A fair wind: bring it now', function() day = nil; save() end)
  end
  U.bar(gg, { { 'Start again', function() U.sure('Start again?', 'The letters are forgotten.', 'Start again', function() sent, day = {}, nil; save() end) end, { off = #sent == 0 } }, { 'All the letters', function() U.page.all = 1; U.go('all') end, { off = #sent == 0 } } })
end
function S.letter(gg, i)
  U.head(gg, i > #L and E[ending()][1] or 'Letter ' .. i, i > #L and '' or 'Corran Head')
  local last = T.page(gg, 'letter', letter(i), { y = 84 })
  local mine = i <= #L and not sent[i]
  U.bar(gg, { { 'Back', U.back }, { 'Aa', T.bigger }, { mine and 'Answer' or 'My answer', function()
    if mine then if last then U.go('answer', i) else U.page.letter = 99 end else U.say('You wrote', L[i][1][sent[i]]) end end, { on = mine, off = i > #L } } })
end
function S.answer(gg, i)
  U.head(gg, 'Your answer', 'Only the heart of it: the rest is weather')
  local y = 100
  for k = 1, 3 do
    local ls = kit.wrap(L[i][1][k], 'medium', W - 80); local h = #ls * 29 + 36
    gg:rect(16, y, W - 32, h, { line_width = 2 })
    for j, l in ipairs(ls) do U.text(gg, 36, y + 18 + (j - 1) * 29, l, 'medium') end
    U.hit(16, y, W - 32, h, function() sent[i] = k; day = U.today(); save(); U.home() end); y = y + h + 18
  end
  U.bar(gg, { { 'Read hers again', U.back } })
end
function S.all(gg)
  U.head(gg, 'All the letters')
  local n = arrived()
  for i = 1, n do
    local y = 80 + (i - 1) * 74
    gg:rect(16, y, W - 32, 66, { line_width = 2 }); U.text(gg, 28, y + 8, i > #L and E[ending()][1] or 'Letter ' .. i, 'medium')
    U.text(gg, 28, y + 38, sent[i] and U.fit('You: ' .. L[i][1][sent[i]], W - 60) or i > #L and 'The last one' or 'Not answered yet')
    U.hit(16, y, W - 32, 66, function() U.page.letter = 1; U.go('letter', i) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
U.run(S, { load = load })
if rawget(_G, '__TEST') then __TEST.api.L = L; __TEST.api.letter = letter; __TEST.api.arrived = arrived; __TEST.api.ending = ending end
