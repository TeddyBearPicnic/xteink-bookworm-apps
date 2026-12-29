-- Night Radio (MIT): three small stations. The words come a line at a time, as if someone were saying them.
local U = require('ui')
local T = require('story')
local W, H = kit.W, kit.H
local seed = 1
local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return seed // 65536 % n + 1 end
local function one(t) return t[rnd(#t)] end
local function some(t, n) local c, o = {}, {}; for i, v in ipairs(t) do c[i] = v end; for _ = 1, n do o[#o + 1] = table.remove(c, rnd(#c)) end return o end

local SEAS = { 'North Pillow', 'South Pillow', 'Quilting', 'Lesser Drowse', 'Cape Nod', 'The Eiders', 'Slumber Bank', 'Old Blanket', 'Lullaby Head', 'Inner Yawn', 'Outer Yawn', 'Candle Point', 'The Doldrums, East', 'Long Sigh' }
local WINDS = { 'Westerly, backing gently', 'Light airs', 'Variable, mostly kind', 'South, four, losing interest', 'North-east, five, then thinking better of it', 'Southerly, warm for the time of year', 'Hardly any' }
local SKIES = { 'Rain later. Good on roofs.', 'Fog, with bells.', 'Fair.', 'Showers of small stars.', 'Occasional moon.', 'Drizzle, forgiving.', 'Snow, but only over other people.', 'Clear. Owls.' }
local SIGHT = { 'Good.', 'Moderate, occasionally dreaming.', 'Poor. Keep your lamp in.', 'Good, becoming drowsy.', 'As far as the end of the bed.', 'Excellent, if anyone were up to see it.' }
local BUOYS = { 'The bell at Slumber Bank has been reported ringing by itself. Mariners say to leave it.', 'A chest of drawers has been sighted adrift off Cape Nod. It appears to be managing.', 'Would the owner of a small green boat please note that it has gone home without you.', 'A choir of seals is in session at Old Blanket. Vessels are asked to pass quietly.', 'The lighthouse at Candle Point will be dimmed tonight by request of the moths.' }
local function sea()
  local o = { 'This is the sea weather for all shipping and anyone awake.', 'It is issued by the Office of Tides, who are having a cocoa.' }
  for _, a in ipairs(some(SEAS, 6)) do o[#o + 1] = a .. '.'; o[#o + 1] = one(WINDS) .. '.'; o[#o + 1] = one(SKIES) .. ' ' .. one(SIGHT) end
  o[#o + 1] = 'A notice to mariners.'; o[#o + 1] = one(BUOYS)
  o[#o + 1] = 'That is the end of the sea weather.'; o[#o + 1] = 'If you are at sea, steady as you go.'; o[#o + 1] = 'If you are in bed, the same.'; o[#o + 1] = 'Good night.'
  return o
end

local CALLS = {
  { 'Line one. You are through to Open All Night.', 'Hello. It\'s Maureen. I drive the gritter.', 'Maureen! Where are you?', 'Lay-by. Top of the pass. I\'ve done the whole valley and I\'ve nobody to tell.', 'Tell us, then.', 'Well. It\'s all glittering. Every road there is. And I did that.', 'You did.', 'And in four hours they\'ll all get up and drive on it and never know.', 'We know, Maureen.', 'Yes. Well. That\'s all it was. I\'ve got half a flask left.' },
  { 'And who is this?', 'I\'d rather not say. I\'m in a cupboard.', 'Are you all right?', 'Oh, yes. It\'s hide and seek. My grandson. He\'s five.', 'It is ten to two in the morning.', 'I know. I think he\'s gone to bed.', 'How long have you been in there?', 'Since about seven. It\'s very comfortable. I\'ve had a think about things.', 'Will you come out?', 'I don\'t like to. I\'ve never lasted this long before.' },
  { 'Line two, go ahead.', 'It\'s about the owl.', 'Which owl?', 'There\'s one outside. It keeps asking who.', 'They do.', 'Only I thought about it, and I couldn\'t say. I was a plumber. I\'ve been retired a year.', 'What would you like to tell it?', 'I thought I might say Geoffrey.', 'Try that.', '(a window opens, far away) Geoffrey! ... It\'s stopped.', 'There you are.', 'Well, I\'m blowed.' },
  { 'You\'re on the air.', 'I just want to hear someone say good night. I\'ve moved. There\'s nobody here yet.', 'What\'s it like, the new place?', 'It has a very loud fridge.', 'Give it a name.', 'The fridge?', 'You will be glad of it by Christmas.', '... Kenneth.', 'Good night, then. And good night, Kenneth.', 'He\'s just shuddered. I think that he\'s pleased.' },
  { 'Good morning, just about.', 'I\'m a night nurse. I\'m on my break. I wanted to ask for a song, but you don\'t do songs.', 'We don\'t have any. They took the gramophone.', 'Could you just say one?', 'Which one?', 'Any one with a river in it.', 'There is a river. It goes along at night. It knows the way. It is not worried about you, and it is going past your window now.', '... That\'ll do. That\'s the one. Thank you.' },
  { 'Line four, are you there?', 'I\'ve found a glove.', 'Whereabouts?', 'On the railings by the park. Someone has put it on a spike so that it\'s waving.', 'Left or right?', 'Left. I\'m walking home from the late shift. I waved back. Was that daft?', 'What did it do?', 'Carried on waving.', 'Then I should say it was the right thing to do.' },
  { 'Who have we here?', 'It\'s the lighthouse.', 'The keeper?', 'No. The lighthouse. They took the keeper out in March.', '... How are you finding it?', 'Regular.', 'Is there anything you need?', 'If people could look, now and then. That\'s really all it\'s for.', 'We\'ll pass that on.', 'Thank you. I have to go round now.' },
}
local function calls()
  local o = { 'You are listening to Open All Night.', 'The lines are open. There are two lines.' }
  for i, c in ipairs(some(CALLS, 2)) do if i > 1 then o[#o + 1] = 'Let us see who else is up.' end; for _, l in ipairs(c) do o[#o + 1] = l end end
  o[#o + 1] = 'The kettle is on here.'; o[#o + 1] = 'We are not going anywhere. You can, if you like.'; o[#o + 1] = 'Good night, all of you.'
  return o
end

local SERIAL = {
  { 'The Hotel at the End of the Line', 'Part one: The Booking.', 'The train stopped because there was no more railway.', 'Vera Lunt got down with one suitcase and looked for a town. There was a hotel.', 'It had two hundred windows, and one of them was lit.', '"Miss Lunt," said the man at the desk. "We have been expecting you."', '"I didn\'t book," said Vera. "I fell asleep. I was going to Crewe."', '"Yes," he said. "That is what you said last time."', 'He turned the register round.', 'There was her name, in her own hand, eleven times.', 'The most recent entry was for tomorrow.' },
  { 'The Hotel at the End of the Line', 'Part two: Room 40.', 'Previously: Vera Lunt has never been here, eleven times.', 'Room 40 had a bed, a jug, and a view of the sea. This was odd, because Crewe is not near it.', 'On the pillow lay a note. "Do not have the fish. V."', 'It was her writing.', 'She went down to dinner. There was one other guest, an old man with a chessboard.', '"Your move," he said. "It has been your move since 1938."', 'Vera looked at the board.', 'She did not play chess. But she could see what to do about the bishop.', '"And for madam?" said the waiter. "There is only the fish."' },
  { 'The Hotel at the End of the Line', 'Part three: The Fish.', 'Previously: there is only the fish.', '"I\'ll have toast," said Vera.', 'Every fork in the dining room stopped, though there was only one other fork.', '"Nobody has ever had the toast," whispered the waiter. He sounded hopeful.', 'It came on a silver dish. Under the toast was a key.', 'The old man had gone quite white. "Eleven times," he said. "Eleven times you have had the fish, and gone to sleep, and got on the morning train, and forgotten."', '"What does it open?" said Vera.', '"My dear girl," he said. "It opens the front door. From the inside."', 'Behind the desk, the lift bell rang.' },
  { 'The Hotel at the End of the Line', 'Part four: The Lift.', 'Previously: the toast had a key under it.', 'The lift doors opened and the manager stepped out. He was holding the register, and he looked very tired.', '"You are not supposed to have the toast," he said.', '"What happens to people who have the fish?" said Vera.', '"They have a good night\'s sleep," said the manager. "It is a very good hotel. They wake up on the right train, with the worry gone. They never remember us. It is in none of the guides."', 'He sat down on her suitcase.', '"You keep coming back," he said. "It never works on you. You wake up on the train, and by the next week you are worried again. We were beginning to take it personally."', '"What was I worried about?" said Vera.', 'He looked it up. It took some time. He turned the page towards her.' },
  { 'The Hotel at the End of the Line', 'Part five: Checking Out.', 'Previously: eleven worries, one to a line, in her own hand.', 'Vera read down the list. She remembered every one.', 'The first had never happened. The second had, and had been quite all right. The third she had to read twice, and then she laughed.', '"I thought that these were enormous," she said.', '"They were," said the manager. "They always are, coming in."', 'She took the pen and wrote her name for the twelfth time. Under Reason for Visit she put: Passing.', 'Then she unlocked the front door from the inside. There was the platform, and it was morning.', '"Will you be staying again?" said the manager.', '"I shouldn\'t think so," said Vera. "But keep the room made up. I know some people."', 'The train was for Crewe. She stayed awake the whole way. It is really very pretty.', 'That was the last part of The Hotel at the End of the Line. Next week we begin again, with the fish.' },
}
local ST = { { '88.2', 'Sea Weather', sea }, { '94.6', 'Open All Night', calls }, { '101.4', 'The Late Serial' } }
local PACE = { { 'Slow', 7000 }, { 'Usual', 4500 }, { 'Quick', 2500 } }
local st, pace, ep, on = 1, 2, 1, false
local lines, at, started = {}, 0, 0
local function save() U.save('radio.txt', { { st, pace, ep } }) end
local function load() T.load_size(); local r = U.rows('radio.txt')[1]; if r then st, pace, ep = math.min(3, tonumber(r[1]) or 1), math.min(3, tonumber(r[2]) or 2), math.min(#SERIAL, tonumber(r[3]) or 1) end; seed = (kit.now_ms() or 1) % 100000 + U.today() end
local function tick(yes) pcall(function() ctx:set_tick(yes and PACE[pace][2] or 0) end); pcall(function() ctx.device:keep_awake(yes and 60000 or 0) end) end
local function tune(k) st = k; lines = ST[k][3] and ST[k][3]() or SERIAL[ep]; at = 1; on = true; save(); tick(true) end
local function stop() on = false; tick(false) end
local function step()
  if at < #lines then at = at + 1; if at % 6 == 0 then pcall(function() ctx.device:keep_awake(60000) end) end
  else if st == 3 then ep = ep % #SERIAL + 1; save() end; stop(); return end
end
local function dial(gg, y)
  gg:rect(24, y, W - 48, 70, { line_width = 3, radius = 8 })
  for i = 0, 40 do local x = 44 + i * (W - 88) // 40; gg:line(x, y + 44, x, y + (i % 5 == 0 and 56 or 51), { line_width = 1 }) end
  local pos = { 0.12, 0.45, 0.86 }
  for i, s in ipairs(ST) do U.center(gg, 44 + math.floor((W - 88) * pos[i]) - 40, 80, y + 12, s[1]) end
  local x = 44 + math.floor((W - 88) * pos[st]); gg:rect(x - 2, y + 36, 5, 30, { fill = true })
end
local S = {}
function S.home(gg)
  U.head(gg, 'Night Radio', on and ST[st][2] or 'Off the air')
  dial(gg, 84)
  local y0, bottom = 176, 664
  if #lines == 0 then
    U.para(gg, 40, 230, W - 80, 'Three small stations for the small hours. Choose one, put the reader down where you can see it, and let it talk.\n\n88.2  Sea weather\n94.6  Callers who are also awake\n101.4  A serial, part ' .. ep .. ' of ' .. #SERIAL, 'medium')
  else                                                       -- the newest lines at the bottom, as many as fit
    local lh = T.size == 'large' and 37 or 29
    local shown, room = {}, (bottom - y0) // lh
    for i = at, 1, -1 do
      local ls = kit.wrap(lines[i], T.size, W - 72)
      if #shown + #ls + 1 > room then break end
      table.insert(shown, 1, ''); for k = #ls, 1, -1 do table.insert(shown, 1, ls[k]) end
    end
    for i, l in ipairs(shown) do if l ~= '' then U.text(gg, 36, y0 + 8 + (i - 1) * lh, l, T.size) end end
    if not on and at >= #lines then U.center(gg, 0, W, bottom - 14, '. . .') end
  end
  local w = (W - 40) // 3
  for i, s in ipairs(ST) do U.btn(gg, 12 + (i - 1) * (w + 8), 674, w, 52, s[1], function() tune(i) end, { on = on and st == i }) end
  U.bar(gg, { { PACE[pace][1], function() pace = pace % 3 + 1; save(); if on then tick(true) end end }, { 'Aa', T.bigger }, { on and 'Pause' or 'Play', function() if on then stop() elseif #lines == 0 or at >= #lines then tune(st) else on = true; tick(true) end end, { on = true } } })
end
U.run(S, { load = load, tick = function() if on then step(); kit.refresh() end end, leave = stop })
if rawget(_G, '__TEST') then __TEST.api.step = step; __TEST.api.on = function() return on, at, #lines end; __TEST.api.ep = function() return ep end end
