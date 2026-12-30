-- Which Door (MIT): a house of rooms, each with two or three doors. Every way through ends somewhere.
local U = require('ui')
local T = require('story')
local W, H = kit.W, kit.H
-- id = { title, text, { door, room }, ... }; a room without doors is an ending
local R = {
  hall = { 'The hall', 'You came in out of the rain. That was all. There was a porch, and then a door that was not quite shut, and now there is a hall with a black and white floor and your own wet footprints, which stop about a yard behind you.\n\nThe door you came in by is a painting of a door. It is quite a good one.', { 'A red door, warm to the hand', 'kitchen' }, { 'A narrow door with a brass 9', 'corridor' }, { 'A door so low you must stoop', 'burrow' } },
  kitchen = { 'The kitchen', 'Something is baking. A table is laid for two, and one of the chairs is pulled out for you.\n\nNobody comes. But when you look away and back, there is a slice on your plate, and it is the exact cake you were promised when you were seven and did not get.', { 'The pantry door', 'pantry' }, { 'The door to the yard', 'yard' }, { 'Sit down and wait for the other guest', 'guest' } },
  corridor = { 'The ninth corridor', 'It is a hotel corridor, or it is dreaming of being one. There are shoes outside the rooms, put out for cleaning: a dancer\'s, a diver\'s, one enormous boot.\n\nOutside the last room are your own shoes. You look down. You are in your socks.', { 'Follow your shoes in', 'room' }, { 'The lift, going down', 'lift' }, { 'The door marked STAFF', 'staff' } },
  burrow = { 'Under the stairs', 'You go in on your knees and then the ceiling lifts away. It is a wood at dusk, indoors, with a carpet of real leaves. Far up, someone has painted stars and then, losing patience, simply let some in.\n\nA fox in spectacles is reading a gas bill.\n\n"You\'ll want the way out," it says. "Everybody does, at first."', { 'Ask the fox', 'fox' }, { 'A door in an oak tree', 'oak' }, { 'Follow the sound of water', 'boat' } },
  pantry = { 'The pantry', 'Shelves and shelves of jars, and the labels are in your handwriting. SUMMER, EARLY. THE SMELL OF THE SCHOOL HALL. WHAT I NEARLY SAID.\n\nThe last one is empty, with the lid off. The label says TODAY.', { 'Open WHAT I NEARLY SAID', 'said' }, { 'A hatch behind the flour', 'lift' } },
  yard = { 'The yard', 'A small square yard with washing on the line. It is night here, and snowing, and the washing is all flags.\n\nThree doors stand in the far wall, with a cat asleep across the bottom of each. It is the same cat.', { 'Step over the cat on the left', 'oak' }, { 'Step over the cat in the middle', 'theatre' }, { 'Sit down with the cat on the right', 'cat' } },
  guest = { 'The other guest', 'You wait. The candle burns down by about a thumb.\n\nThen the opposite chair scrapes back, and there across from you, a little out of breath, is yourself, perhaps thirty years older and wearing a rather good scarf.\n\n"Sorry," they say. "Traffic. Now, I am only allowed to answer one thing."', { '"Does it turn out all right?"', 'endright' }, { '"Where did you get the scarf?"', 'endscarf' } },
  room = { 'Room 9', 'Your shoes have been cleaned. They stand beside a bed that has been turned down, with a chocolate on the pillow and a card: WE HOPE YOU HAVE ENJOYED YOUR STAY.\n\nAccording to the calendar you have been here for six years. You feel very well rested.', { 'The wardrobe', 'theatre' }, { 'The window', 'roof' }, { 'Get into bed', 'endsleep' } },
  lift = { 'The lift', 'There are buttons for floors 1 to 4, for 4 again, for THE SEA, and for a floor that is only a small drawing of a bird.\n\nThe lift is patient. It hums something you used to know the words to.', { 'THE SEA', 'boat' }, { 'The bird', 'roof' }, { 'The second 4', 'office' } },
  staff = { 'Staff only', 'A little room with a kettle. On the wall hang rows of uniforms, and a rota. The rota says that the person who opens the doors is off sick, and that you are covering.\n\nThere is a cap in your size.', { 'Put on the cap', 'endstaff' }, { 'Leave quickly, by the back', 'office' } },
  fox = { 'What the fox said', '"There are eleven ways out," says the fox, "and none of them is the way you came in. That is not a riddle. It\'s a fire regulation."\n\nIt folds the gas bill into a very small boat.\n\n"The oak is quicker. The water is prettier. Or you could stay and help me with this, I never can do the sevens."', { 'The oak', 'oak' }, { 'The water', 'boat' }, { 'Help with the sevens', 'endfox' } },
  oak = { 'Inside the oak', 'A spiral stair goes up through the middle of the tree. Each step is a year, and somebody has written on them in chalk: Drought. War. Drought. Beetles. Two people kissed here. Nothing much. Nothing much. Lightning!\n\nYou stop on the step that is the year you were born. It says: Good year.', { 'Climb to the top', 'roof' }, { 'A knot-hole with a light in it', 'office' } },
  boat = { 'The underground sea', 'There is a beach, and it is indoors: you can see the wallpaper on the far side, very faint, blue with small white anchors. A rowing boat is drawn up on the sand.\n\nThe tide comes in with a sound like someone turning over in bed.', { 'Row for the far wall', 'endrow' }, { 'Walk along the shore to the pier', 'theatre' }, { 'Look under the boat', 'under' } },
  under = { 'Under the boat', 'Under the boat there is a trapdoor. Under the trapdoor there is a light, and a smell of baking, and the sound of a chair being pulled out.\n\nIn the sand beside it somebody has drawn an arrow and written: OH, GO ON.', { 'Go on', 'kitchen' }, { 'Shut it again and row', 'endrow' } },
  said = { 'What you nearly said', 'It comes out of the jar like steam. You had forgotten the exact words. They were kinder than you remember, and there were not very many of them.\n\nThey hang in the air by the door, waiting to see what you will do.', { 'Say them now, out loud', 'endsaid' }, { 'Put the lid back and take the jar', 'yard' } },
  theatre = { 'The stage', 'You come through a curtain into a great deal of light. Rows of dark seats go up and back, and you can hear them breathing.\n\nBeside you is a painted tree and a real chair. In the wings a woman with a clipboard is mouthing your line. You cannot make it out.', { 'Say whatever comes', 'endplay' }, { 'Bow, and leave by the trapdoor', 'boat' }, { 'Go and sit in the audience', 'audience' } },
  audience = { 'Row F', 'There is one empty seat, and your coat is already on it. On the stage a person very like you comes through a curtain and stands blinking beside a painted tree.\n\nThey look terrified. They look, in fact, straight at you.', { 'Mouth the line', 'endline' }, { 'Slip out by the fire door', 'roof' } },
  office = { 'The office of doors', 'A clerk sits between two towers of paper. Behind him, thousands of small brass hooks, and on every hook a doorknob.\n\n"Lost, leaving or returning?" he asks without looking up. "If it\'s lost I shall need your last known room."', { '"Lost."', 'corridor' }, { '"Leaving."', 'endform' }, { '"Returning."', 'hall2' } },
  hall2 = { 'The hall, again', 'The black and white floor. The painting of a door. There are more footprints now, a good many, all of them yours and all of them dry.\n\nOnly the painting has changed. In it, the door is a little way open.', { 'Reach into the painting', 'endpaint' }, { 'The red door again', 'kitchen' } },
  cat = { 'The cat', 'You sit down in the snow, which is not cold. The cat climbs onto you and weighs exactly as much as a cat should.\n\nAfter some time you notice that it has gone in through the door behind you without either of you moving, and has taken you along.', { 'Follow it upstairs', 'roof' }, { 'Stay by the fire it has found', 'endcat' } },
  roof = { 'The roof', 'You come out among chimneys. The rain has stopped. From here you can see the whole house, and it goes on: wings and towers and glass, lit windows all the way to the hills, and in every window someone standing at a door with a hand out, deciding.\n\nA ladder leans against the edge. Beside it is a kite big enough to hold on to.', { 'The ladder', 'endladder' }, { 'The kite', 'endkite' } },
  endright = { 'All right', 'They think about it properly, which you appreciate.\n\n"Not all of it," they say. "But you\'ll be surprised which bits."\n\nThen the two of you finish the cake, and when you put down the fork you are in the porch, and the rain is stopping.' },
  endscarf = { 'The scarf', 'They laugh until they have to hold the table.\n\n"Of all the things," they say, and take it off, and put it round your neck.\n\nYou are in the porch. The rain has stopped. The scarf is still there, and you understand that in thirty years you will have to remember to be here, and a little late.' },
  endsleep = { 'A good night', 'The sheets are cool. Somebody turns out the light in the corridor, one lamp after another, coming towards you and then going away.\n\nYou wake in your own bed. It is Sunday. Your shoes, by the door, are extraordinarily clean.' },
  endstaff = { 'Covering', 'It is not difficult work. You hold the doors, and people come through them wet and surprised, and you say "Mind the step."\n\nNow and then one of them is somebody you know. You are not supposed to help. But you have found that if you cough at the right moment, they nearly always choose the red one.' },
  endfox = { 'Seven sevens', 'It takes most of the evening. The fox is hopeless at sevens and very good at eights, so in the end you do it by eights and take a bit off.\n\n"Forty-nine," it says with deep satisfaction, and writes it down, and holds open a door you had taken for a shadow.\n\nHome is on the other side of it. So, you find in your pocket, is a small boat made out of a gas bill.' },
  endrow = { 'The far wall', 'It takes a long time, and is not lonely. When the bow bumps against the wallpaper you find that one of the little white anchors is a doorknob.\n\nYou step out of a cupboard in your own house, wet to the knees. For years afterwards, when you put your ear to that wall, you can hear it going in and out.' },
  endsaid = { 'Out loud', 'You say them. It takes about four seconds.\n\nSomewhere in the house, a long way off, a door that has been stuck for years comes open with a bang.\n\nThen there is the porch, and the wet street, and your telephone in your hand.' },
  endplay = { 'Your line', 'What comes is something about the weather. There is a silence, and then the whole house rises to its feet.\n\nThey throw flowers. Someone is weeping in Row F. The woman with the clipboard mouths something at you, and this time you can make it out. "Every night," she is saying. "You do that every night."\n\nThe curtain comes down between you and the light, and it is a coat, your coat, and you are putting it on to go home.' },
  endline = { 'The prompt', 'You mouth it, as clearly as you can. On the stage the frightened person sees, and straightens up, and says it.\n\nIt is perfect. It is so exactly right that you forget to clap.\n\nWhen the lights come up you are alone in Row F, and the exit is where exits always are, and it opens on the street.' },
  endform = { 'Form 11', '"Leaving," says the clerk. He seems disappointed. He stamps something, unhooks a plain white doorknob, and slides it across the desk.\n\n"Fits anything," he says. "Do shut it after you."\n\nYou try it on the nearest wall. It fits. You are home. You have kept the doorknob in a drawer ever since, and you have not told anyone, and you are not sure why.' },
  endpaint = { 'The painting', 'Your hand goes in up to the wrist, and it is raining on it.\n\nThe frame is a tight fit at the shoulders. Then you are in the porch, on the right side of everything, and when you look back there is only a door, not quite shut, with a line of light round it.\n\nSomeone else is running up the path with a newspaper over their head. You could say something.\n\nYou hold it open for them.' },
  endcat = { 'By the fire', 'There is an armchair and a fire and a book you have been meaning to read. The cat turns round three times.\n\nNobody ever does find out how you got home. You were seen on the stairs on Tuesday. But you did get home, because there is a cat there now, and you never had one before.' },
  endladder = { 'The ladder', 'It is a very ordinary ladder. You go down it backwards, one rung at a time, past lit windows. In one of them a table is laid for two. In one of them a fox looks up and lifts its pen.\n\nAt the bottom is wet grass, and a gate, and the last bus with its doors open, waiting, as if someone had told it to.' },
  endkite = { 'The kite', 'You take hold and run, and there is a moment in which it is a terrible idea.\n\nThen the roof goes away. The house turns under you, every window of it, and you can see that it is built in the shape of something, and you have almost got it, almost, when the wind puts you down on your own front step as gently as a parcel.\n\nYou never do remember what the shape was. You draw it sometimes, on the telephone pad.' },
}
local ENDS = {}
for id, r in pairs(R) do if not r[3] then ENDS[#ENDS + 1] = id end end
table.sort(ENDS, function(a, b) return R[a][1] < R[b][1] end)
local at, been, found, steps = 'hall', {}, {}, 0
local function save()
  local r = { { 'P', at, steps } }
  for k in pairs(found) do r[#r + 1] = { 'E', k } end
  for k in pairs(been) do r[#r + 1] = { 'B', k } end
  U.save('house.txt', r)
end
local function load()
  T.load_size(); at, been, found, steps = 'hall', {}, {}, 0
  for _, r in ipairs(U.rows('house.txt')) do
    if r[1] == 'P' and R[r[2]] then at, steps = r[2], tonumber(r[3]) or 0 elseif r[1] == 'E' then found[r[2]] = true elseif r[1] == 'B' then been[r[2]] = true end
  end
end
local function count(t) local n = 0; for _ in pairs(t) do n = n + 1 end return n end
local function enter(id) at = id; been[id] = true; steps = steps + 1; if not R[id][3] then found[id] = true end; U.page.room = 1; save() end
local function door(gg, x, y, w, h, knob)
  gg:rect(x, y, w, h, { line_width = 3 }); gg:rect(x + 7, y + 7, w - 14, h // 2 - 10, { line_width = 1 }); gg:rect(x + 7, y + h // 2 + 3, w - 14, h // 2 - 10, { line_width = 1 })
  gg:circle(knob and x + 10 or x + w - 10, y + h // 2, 3, { fill = true })
end
local S = {}
function S.home(gg)
  U.head(gg, 'Which Door', count(found) == 0 and 'A house with ' .. #ENDS .. ' ways out' or count(found) .. ' of ' .. #ENDS .. ' ways out found')
  door(gg, 60, 150, 90, 170); door(gg, 195, 130, 90, 190); door(gg, 330, 150, 90, 170, true); gg:line(30, 320, W - 30, 320, { line_width = 3 })
  local mid = at ~= 'hall' and R[at][3]
  U.para(gg, 40, 352, W - 80, mid and ('You are still inside: ' .. R[at][1]:lower() .. '.') or 'It is raining, and there is a porch, and a door that is not quite shut.', 'medium', 4)
  U.btn(gg, 40, 480, W - 80, 66, mid and 'Go on' or 'Go in', function() if not mid then steps = 0; enter('hall') end; U.go('room') end, { on = true })
  if mid then U.btn(gg, 40, 562, W - 80, 58, 'Back to the porch', function() at = 'hall'; save() end) end
  U.bar(gg, { { 'Ways out', function() U.page.ends = 1; U.go('ends') end, { off = count(found) == 0 } }, { 'Aa', T.bigger } })
end
function S.room(gg)
  local r = R[at]
  local n = #r - 2
  U.head(gg, r[1])
  if n == 0 then
    T.page(gg, 'room', r[2], { y = 80 })
    U.bar(gg, { { 'Home', function() at = 'hall'; save(); U.home() end }, { 'In again', function() steps = 0; enter('hall') end, { on = true } } })
    return
  end
  local top = 790 - n * 68
  local last = T.page(gg, 'room', r[2], { y = 78, bottom = top - 8 })
  for k = 1, n do
    local d = r[k + 2]
    U.btn(gg, 16, top + (k - 1) * 68, W - 32, 60, d[1], function() if last then enter(d[2]) else U.page.room = 999 end end)
  end
end
function S.ends(gg)
  U.head(gg, 'Ways out', count(found) .. ' of ' .. #ENDS)
  local a, b = U.pager(gg, 'ends', #ENDS, 9, 678)
  for i = a, b do
    local y, id = 80 + (i - a) * 65, ENDS[i]
    gg:rect(16, y, W - 32, 57, { line_width = found[id] and 2 or 1 }); U.text(gg, 30, y + 16, found[id] and R[id][1] or '. . .', 'medium')
    if found[id] then U.hit(16, y, W - 32, 57, function() U.page['end'] = 1; U.go('one', id) end) end
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.one(gg, id) U.head(gg, R[id][1]); T.page(gg, 'end', R[id][2], { y = 80 }); U.bar(gg, { { 'Back', U.back } }) end
U.run(S, { load = load })
if rawget(_G, '__TEST') then __TEST.api.R = R; __TEST.api.at = function() return at end; __TEST.api.found = function() return count(found) end end
