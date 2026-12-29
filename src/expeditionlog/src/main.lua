-- Expedition Log (MIT): four over the ice, one decision a day, and a log that keeps itself.
local U = require('ui')
local T = require('story')
local W, H = kit.W, kit.H
local GOAL = 150
local WEATHER = {
  { 'Clear and very cold', 12, 'Clear. Breath freezes and falls with a small sound.' }, { 'Bright, light wind', 13, 'Bright sun, a light wind behind us. Everybody has a long blue shadow.' },
  { 'Overcast', 10, 'Overcast. No shadows. The ice and the sky are the same white, and one walks with one\'s hands out.' }, { 'Soft snow', 7, 'Soft snow to the knee. Hard pulling.' },
  { 'Head wind', 6, 'Wind dead ahead all day. Nobody spoke, or if they did it went past.' }, { 'Fog', 5, 'Fog. We went by compass, roped, and sang so as not to lose each other.' }, { 'Blizzard', 1, 'Blizzard. The tent bangs like a drum.' } }
-- what is met on the way: mile, title, text, two answers { label, food, strength, spirits, text }
local EVENTS = {
  { 12, 'A flag', 'A bamboo pole with a rag of green cloth, bent almost flat. There is no name on it. Someone was here before us and did not come home by the same way.', { 'Dig under it', 4, -1, 1, 'Dug for an hour. A tin box: eleven bars of chocolate and a note, "Help yourself. We did." We did.' }, { 'Salute, and go on', 0, 0, 1, 'Okoro straightened the pole. We all felt better for it.' } },
  { 30, 'The crevasse', 'A blue crack across the whole of our way. You can hear water at the bottom, a long way down. There is a bridge of snow, and it may be thick.', { 'Cross the bridge', 0, -1, 2, 'Crossed on our stomachs, one at a time. Biscuit the dog trotted over as though it were a street.' }, { 'Go round', -3, -1, 0, 'Went round. It took half a day, and we were all very polite about it.' } },
  { 48, 'Voices', 'Lindqvist says that she can hear people singing. After a while we can all hear it. It comes from under the ice.', { 'Stop and listen', 0, 1, 2, 'Seals, Lindqvist thinks, or the tide. We lay with our ears to the ice for an hour, four in a row, like children at a door.' }, { 'Keep moving', 0, 0, -1, 'We did not stop. It followed us until dark. Nobody mentioned it at supper.' } },
  { 66, 'The hut', 'A hut, drifted to the eaves. Inside are a stove, four bunks, a table laid for a meal, and a calendar from thirty years ago.', { 'Sleep here tonight', 2, 4, 2, 'Slept in bunks. Found flour and made pancakes, of which Biscuit had five. We washed up and left the table laid.' }, { 'Take the fuel and go', 5, -1, -1, 'Took paraffin and oats. Pemberton left a letter to say what we had taken. He signed it from all of us.' } },
  { 84, 'Pemberton\'s foot', 'Pemberton has been limping since Tuesday and has said nothing. Tonight he could not get his boot off.', { 'Rest a day for it', -3, 3, 2, 'Rested. Okoro read to us out of the only book, which is a railway timetable. It was extraordinarily moving.' }, { 'Put him on the sledge', 0, -3, 1, 'Put him on the sledge, where he gives orders. He says that he has never seen the country so well.' } },
  { 102, 'Open water', 'The ice has parted. There is a lane of black water, thirty yards across, smoking in the cold. A whale comes up in it, breathes out, and looks at us.', { 'Make a raft of the sledge', 0, -2, 3, 'Floated the sledge over on the empty tins. Wet to the waist and laughing like fools. The whale stayed for the whole thing.' }, { 'Wait for it to freeze', -4, 2, 0, 'Waited two nights. It shut in the dark with a noise like a door.' } },
  { 120, 'The cairn', 'A heap of stones, taller than a man. It is the last thing on the map. Past this, the paper is white.', { 'Leave a note in it', 0, 0, 3, 'Each of us wrote a line and did not show the others. Lindqvist drew the dog.' }, { 'Add a stone each', 0, -1, 2, 'Added four stones, and a small one for Biscuit.' } },
  { 138, 'The light', 'No sleep. All night long the sky moved: green, and then a red that none of us could describe, folding and unfolding without a sound.', { 'Sit up and watch', 0, -1, 4, 'Watched until it stopped. Okoro said, "Well, that\'s that, then," and blew his nose for some time.' }, { 'March by it', 0, -2, 2, 'Marched by it, with green snow and green faces. Eleven miles before breakfast.' } },
}
local g, days = nil, {}                              -- g: day, miles, food, strength, spirits, weather, event, last (the real day), done
local function save()
  local r = {}
  if g then r[1] = { 'G', g.day, g.miles, g.food, g.str, g.spi, g.w, g.ev or 0, g.last, g.done or '' } end
  for _, l in ipairs(days) do r[#r + 1] = { 'L', l[1], l[2], l[3] } end
  U.save('log.txt', r)
end
local function load()
  T.load_size(); g, days = nil, {}; math.randomseed((kit.now_ms() or 1) + U.today())
  for _, r in ipairs(U.rows('log.txt')) do
    if r[1] == 'G' then local n = {}; for i = 2, 9 do n[i] = tonumber(r[i]) or 0 end
      g = { day = n[2], miles = n[3], food = n[4], str = n[5], spi = n[6], w = math.max(1, math.min(#WEATHER, n[7])), ev = EVENTS[n[8]] and n[8] or nil, last = n[9], done = r[10] ~= '' and r[10] or nil }
    elseif r[1] == 'L' then days[#days + 1] = { tonumber(r[2]) or 0, tonumber(r[3]) or 0, r[4] or '' } end
  end
end
local function clamp(v) return math.max(0, math.min(10, v)) end
local function begin() g = { day = 1, miles = 0, food = 48, str = 9, spi = 7, w = 2, last = 0 }; days = {}; save() end
local function waiting() return g and not g.done and g.last == U.today() end
local function finish()
  if g.miles >= GOAL then g.done = 'there' elseif g.food <= 0 then g.done = 'food' elseif g.str <= 0 then g.done = 'tired' end
end
local function close(text) days[#days + 1] = { g.day, g.miles, text }; g.day = g.day + 1; g.w = math.random(#WEATHER); if g.w == 7 and math.random(2) == 1 then g.w = 1 end; g.last = U.today(); finish(); save() end
local function act(kind)
  local w, t = WEATHER[g.w], nil
  local before = g.miles
  if kind == 'march' then
    local m = math.max(1, w[2] + (g.str >= 7 and 2 or g.str <= 3 and -3 or 0) + math.random(0, 2))
    g.miles = math.min(GOAL, g.miles + m); g.food = g.food - 3; g.str = clamp(g.str - (w[2] < 7 and 2 or 1)); g.spi = clamp(g.spi + (m > 11 and 1 or m < 5 and -1 or 0))
    t = w[3] .. ' Made ' .. U.n(m, 'mile') .. '.'
  elseif kind == 'rest' then
    g.food = g.food - 2; g.str = clamp(g.str + 3); g.spi = clamp(g.spi + (g.w == 7 and 0 or 1))
    local R = { 'Stayed in camp. Mended mitts. Pemberton lost at cards and has asked for it to be recorded that the cards were damp.', 'Lay up all day. Lindqvist cut everyone\'s hair. We look like four different prisoners.', 'Rested. Okoro made a pudding out of something. We have agreed not to ask.', 'A day in the bags. Told each other what we would order. Biscuit slept on whoever stopped talking.' }
    t = (g.w == 7 and w[3] .. ' ' or '') .. R[math.random(#R)]
  else
    local n = g.w == 7 and 0 or math.random(0, 9); g.str = clamp(g.str - 1); g.food = g.food - 2 + n; g.spi = clamp(g.spi + (n > 3 and 1 or 0))
    t = (n == 0 and 'Went out with the lines and came back with the lines.' or n < 4 and 'Fished through the ice all day for one fish, who seemed as surprised as we were.' or 'Good fishing. Fresh food for supper, and Biscuit is the shape of a barrel.')
  end
  if g.spi <= 2 then t = t .. ' It was a quiet supper.' elseif g.spi >= 9 then t = t .. ' Much singing.' end
  for i, e in ipairs(EVENTS) do if before < e[1] and g.miles >= e[1] then g.miles = e[1]; g.ev = i; break end end      -- they stop at what they find
  close(t)
  if g.done then g.ev = nil; save() end
end
local function answer(k) local e = EVENTS[g.ev]; local o = e[3 + k]; g.ev = nil; g.food, g.str, g.spi = g.food + o[2], clamp(g.str + o[3]), clamp(g.spi + o[4]); days[#days + 1] = { math.max(1, g.day - 1), g.miles, e[2] .. '. ' .. o[5] }; finish(); save() end
local ENDING = {
  there = { 'Cape Hallow', 'There is no line on the ice to say that you have arrived. Okoro checks it twice, and then a third time, and takes off his hat.\n\nIt is exactly like the rest of it: white, and quiet, and the wind going over. Four people and a dog stand and look.\n\n"Well," says Pemberton. "It was here all the time."\n\nYou put up a flag. It is a tea towel, because no one had liked to say that they forgot the flag. It shows a map of the Isle of Wight.\n\nThen Lindqvist lights the stove, and you have tea at the end of the world, out of tin mugs, in the best company you have ever been in.' },
  food = { 'Turning back', 'You count the bags again, and it comes to the same.\n\nNobody argues. That is what you will remember. Okoro turns the sledge round, and Lindqvist says that she never liked the look of it anyway, and Pemberton makes a mark on the map, very neat, where you stopped.\n\nThe relief party finds you nine days later, thin and cheerful and playing cards.\n\n"Did you get there?" they ask.\n\n"No," you say. "But you should see it."' },
  tired = { 'The long sleep in', 'In the morning no one gets up. It is nothing dreadful. It is only that everyone is waiting for someone else to be first.\n\nYou lie and listen to the wind. "I think," says Okoro in the end, "that we have been as far as we are going."\n\nYou stay for three days, sleeping, until the relief sledges come over the rise with their bells on. You ride home under a heap of furs, with the dog across your feet.\n\nIn the log, under Furthest Point, you write the number down. Then you add: By the four of us, on foot.' },
}
local function gauge(gg, x, y, label, v)
  U.text(gg, x, y, label); for i = 1, 10 do gg:rect(x + 100 + (i - 1) * 30, y + 1, 24, 16, { line_width = 1, fill = i <= v }) end
end
local function map(gg, y)
  local x0, x1 = 40, W - 40
  local function px(m) return x0 + (x1 - x0) * m // GOAL end
  local p = {}; for i = 0, 20 do p[#p + 1] = x0 + (x1 - x0) * i // 20; p[#p + 1] = y + ({ 0, -7, 3, -4, 6, -2, 5 })[i % 7 + 1] end
  gg:polyline(p, { line_width = 1 })
  for i = 0, 4 do local mx = x0 + 34 + i * 72; gg:polyline({ mx - 16, y - 16, mx, y - 44 - i % 2 * 12, mx + 16, y - 16 }, { line_width = 2 }) end
  for _, e in ipairs(EVENTS) do if g and g.miles >= e[1] then gg:circle(px(e[1]), y, 4, { fill = true }) end end
  gg:line(x1, y, x1, y - 40, { line_width = 2 }); gg:polygon({ x1, y - 40, x1 - 24, y - 32, x1, y - 24 }, { fill = true })
  local mx = px(g and g.miles or 0); gg:polygon({ mx - 9, y + 24, mx, y + 8, mx + 9, y + 24 }, { fill = true })
end
local S = {}
function S.home(gg)
  if not g then
    U.head(gg, 'Expedition Log', 'Four, and a dog, to Cape Hallow'); map(gg, 150)
    U.para(gg, 24, 200, W - 48, 'It is ' .. GOAL .. ' miles over the ice, and nobody has done it.\n\nWith you are Okoro, who navigates; Lindqvist, who can mend anything; Pemberton, who has read about it; and a dog called Biscuit.\n\nEach day you decide one thing. The log writes itself up. Nobody dies in this story, but not everybody arrives.', 'medium')
    U.btn(gg, 40, 600, W - 80, 66, 'Set out', begin, { on = true }); return
  end
  if g.done then
    U.head(gg, ENDING[g.done][1], 'Day ' .. g.day .. ', mile ' .. g.miles); T.page(gg, 'ending', ENDING[g.done][2], { y = 90 })
    U.bar(gg, { { 'The log', function() U.page.log = 99; U.go('log') end }, { 'Another expedition', function() U.sure('Set out again?', 'This log is put away for good.', 'Set out again', function() begin() end) end, { on = true } } }); return
  end
  U.head(gg, 'Day ' .. g.day, 'Mile ' .. g.miles .. ' of ' .. GOAL); map(gg, 146)
  gauge(gg, 40, 186, 'Strength', g.str); gauge(gg, 40, 214, 'Spirits', g.spi); U.text(gg, 40, 242, 'Food for ' .. U.n(math.max(0, g.food // 3), 'day'))
  if g.ev then
    local e = EVENTS[g.ev]
    U.text(gg, 24, 284, e[2], 'large'); U.para(gg, 24, 326, W - 48, e[3], 'medium', 8)
    for k = 1, 2 do U.btn(gg, 40, 580 + (k - 1) * 72, W - 80, 62, e[3 + k][1], function() answer(k) end) end
  elseif waiting() then
    U.text(gg, 24, 284, 'In camp', 'large')
    U.para(gg, 24, 326, W - 48, days[#days][3] .. '\n\nThe lamp is out. The next day is tomorrow.', 'medium', 9)
    U.btn(gg, 40, 652, W - 80, 58, 'Strike camp now', function() g.last = 0; save() end)
  else
    U.text(gg, 24, 284, WEATHER[g.w][1], 'large')
    U.para(gg, 24, 326, W - 48, g.w == 7 and 'You cannot see the end of your own arm. It would be possible to march. It would not be sensible.' or g.str <= 3 and 'Everyone is up, but slowly. Lindqvist has put her boots on the wrong feet.' or g.food < 9 and 'Okoro has weighed the food twice. He does not say anything, and he says it quite loudly.' or 'The sledge is packed. They are looking at you.', 'medium', 5)
    U.btn(gg, 40, 508, W - 80, 62, 'March', function() act('march') end, { on = true })
    U.btn(gg, 40, 580, W - 80, 62, 'Rest in camp', function() act('rest') end)
    U.btn(gg, 40, 652, W - 80, 62, 'Fish through the ice', function() act('fish') end)
  end
  U.bar(gg, { { 'The log', function() U.page.log = 99; U.go('log') end, { off = #days == 0 } }, { 'Aa', T.bigger } })
end
function S.log(gg)
  U.head(gg, 'The log', 'Mile ' .. g.miles)
  local o = {}; for _, l in ipairs(days) do o[#o + 1] = 'Day ' .. l[1] .. ', mile ' .. l[2] .. '. ' .. l[3] end
  T.page(gg, 'log', table.concat(o, '\n\n'), { y = 84 }); U.bar(gg, { { 'Back', U.back } })
end
U.run(S, { load = load })
if rawget(_G, '__TEST') then __TEST.api.g = function() return g end; __TEST.api.act = act; __TEST.api.answer = answer end
