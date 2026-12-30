-- Case Files (MIT): a mystery told in documents. Read them, then say who, when and why.
-- Two detectives: each reader holds different documents and the two of you talk it through.
local U = require('ui')
local W, H = kit.W, kit.H

-- { title, kind, who holds it with two detectives ('AB', 'A' or 'B'), text }
local DOCS = {
  { 'Mrs Marrow asks for help', 'Letter', 'AB', 'My last chapter is gone.\n\nI finished it on Saturday and read the first page aloud at dinner. At nine o\'clock I locked it in my writing desk in the study and dropped the little key into the blue teapot, as I always do. All four of my guests saw me.\n\nAt seven this morning the desk was locked, the key was in the teapot, and the drawer was empty.\n\nPlease be discreet. One of them is a friend.\n\n- Edith Marrow, Hollowmere House' },
  { 'The guest list', 'Card in the hall', 'AB', 'Saturday supper\n\nTom Marrow, nephew. Staying the night in the blue room.\n\nPriya Sen, editor. Catching the late train.\n\nMr Alder, village librarian. Walks home by the garden path.\n\nNell Harper, housekeeper. Sleeps above the kitchen.' },
  { 'Weather book', 'Kept by the gardener', 'A', 'Saturday\n\n6 p.m. Dry. Ground hard.\n\n11.10 p.m. Heavy rain began.\n\n12.40 a.m. Rain stopped.\n\nNo more rain before morning.' },
  { 'Under the study window', 'Gardener\'s note', 'B', 'Found at 6.30 in the flower bed: prints of a large shoe, going to the window and away again.\n\nThey are deep, so the earth was already soft. Their edges are blurred and there is water standing in them, so rain fell into them afterwards.\n\nThe window catch has been broken since spring. Everyone who visits knows it.' },
  { 'Mr Alder\'s statement', 'Taken Sunday', 'A', 'I said goodnight at a quarter to eleven, collected my umbrella and went home by the garden path. It was a fine night. I was indoors and in bed before a drop fell, and I did not stir again until church.\n\nI thought the first page very fine. I did not hear the rest.' },
  { 'Nell\'s account', 'Told over the washing up', 'B', 'At half past ten Mr Alder\'s umbrella was in the stand, dry as toast. He took it when he left.\n\nHe brought it round this morning. He said he had taken mine by mistake, but it was his own, the one with the duck handle, and the folds were still damp inside.\n\nI washed the teapot last thing, about eleven. The key was in it then.' },
  { 'Tom\'s statement', 'Taken Sunday', 'A', 'I went up at ten and read until I fell asleep. The third stair creaks like a gate and Nell is a light sleeper. Ask her.\n\nYes, I owe money. No, a chapter is no use to me. Aunt Edith\'s books are worth nothing until they are printed.' },
  { 'A letter to Tom', 'Found on the landing', 'B', 'Mr Marrow,\n\nThe sum of four hundred pounds is now two months late. We shall call at your lodgings on the first.\n\nYours, H. Crabbe and Sons' },
  { 'Priya\'s ticket', 'Station stub', 'A', 'HOLLOWMERE to TOWN\nSaturday, single\nClipped 10.52 p.m.\n\nThe guard remembers her. She slept the whole way.' },
  { 'Priya\'s message', 'Sent Saturday', 'B', 'On the train. She read us page one. It\'s the best thing she has done, and the man in it is so clearly someone from the village that I laughed. I\'ll have the whole chapter on Monday, so no need to fuss.' },
  { 'Page one, carbon copy', 'From the desk blotter', 'A', 'Chapter Twenty\n\nThe lender of books was a mild man who smelled of peppermint. For nine years he had stamped dates in other people\'s novels, and for nine years the fines had gone into his own tin box.' },
  { 'From a diary', 'Torn page, peppermint wrapper inside', 'B', 'She looked straight at me as she read it. If the rest is printed the whole parish will know, and the committee will ask to see the box.' },
}
local Q = {
  { 'Who took the chapter?', { 'Tom Marrow', 'Priya Sen', 'Mr Alder', 'Nell Harper' }, 3 },
  { 'When?', { 'Before the rain began', 'While it was raining', 'After the rain stopped' }, 2 },
  { 'Why?', { 'To sell it', 'To print it first', 'To hide what it says about them', 'To spare Mrs Marrow a bad review' }, 3 },
}
local END = 'Mr Alder left dry at a quarter to eleven, as he said. But he did not stay at home. He came back through the rain for the key and the drawer: his umbrella was still damp in the morning, and rain had fallen into his own large footprints.\n\nThe lender of books in Chapter Twenty had a tin box of fines. So did he.\n\nMrs Marrow has agreed to change the peppermints. The box has gone to the committee.'

local mode, seen, ans, tries = '', {}, {}, 0   -- '' not chosen, 'AB' alone, 'A' or 'B'
local function save()
  local r = { { 'M', mode, tries } }
  for i in pairs(seen) do r[#r + 1] = { 'S', i } end
  for q, a in pairs(ans) do r[#r + 1] = { 'A', q, a } end
  U.save('case.txt', r)
end
local function load()
  mode, seen, ans, tries = '', {}, {}, 0
  for _, r in ipairs(U.rows('case.txt')) do
    if r[1] == 'M' then mode, tries = r[2], tonumber(r[3]) or 0
    elseif r[1] == 'S' then seen[tonumber(r[2])] = true
    elseif r[1] == 'A' then ans[tonumber(r[2])] = tonumber(r[3]) end
  end
end
local function mine()
  local out = {}
  for i, d in ipairs(DOCS) do if mode == 'AB' or d[3] == 'AB' or d[3] == mode then out[#out + 1] = i end end
  return out
end

local S = {}
function S.home(gg)
  if mode == '' then
    U.head(gg, 'Case Files', 'The Missing Chapter')
    local d = U.pen(gg, 0, 82, 1)                                  -- a page, and somebody looking closely
    d.white({ 118, 14, 238, 4, 250, 132, 130, 142 }, 3); d.box(150, 8, 120, 132, 3, 2)
    for k = 0, 6 do d.line({ 164, 30 + k * 15, k == 6 and 210 or 256, 30 + k * 15 }, 2) end
    d.line({ 332, 104, 372, 140 }, 16); d.disc(296, 70, 50, 7); d.ring(296, 70, 41, 2)
    for _, r in ipairs({ 6, 14, 22, 30 }) do d.ring(296, 72, r, 3) end
    local y = U.para(gg, 24, 248, W - 48, 'A novelist\'s last chapter has vanished from a locked drawer. Read the evidence and name the culprit.\n\nWith a friend, one of you is Detective A and the other Detective B. You hold different documents, so you have to tell each other what you find.', 'medium')
    local function pick(m) return function() mode = m; save() end end
    U.btn(gg, 40, y + 12, W - 80, 58, 'Solve it alone', pick('AB'), { on = true })
    U.btn(gg, 40, y + 82, W - 80, 58, 'I am Detective A', pick('A'))
    U.btn(gg, 40, y + 152, W - 80, 58, 'I am Detective B', pick('B'))
    return
  end
  local list, unread = mine(), 0
  for _, i in ipairs(list) do if not seen[i] then unread = unread + 1 end end
  U.head(gg, 'Case Files', (mode == 'AB' and '' or 'Detective ' .. mode .. ', ') .. (unread == 0 and 'all read' or unread .. ' still to read'))
  local a, b = U.pager(gg, 'docs', #list, 7, 664)
  for k = a, b do
    local i, y = list[k], 82 + (k - a) * 82
    local d = DOCS[i]
    gg:rect(16, y, W - 32, 72, { line_width = seen[i] and 1 or 3 })
    U.text(gg, 30, y + 10, U.fit(d[1], W - 70, 'medium'), 'medium')
    U.text(gg, 30, y + 42, U.fit(d[2] .. (seen[i] and '' or '  -  new'), W - 70))
    U.hit(16, y, W - 32, 72, function() seen[i] = true; save(); U.page.doc = 1; U.go('doc', i) end)
  end
  U.bar(gg, { { 'Start over', function() U.sure('Start this case again?', 'What you have read and answered is forgotten.', 'Start over', function() mode, seen, ans, tries = '', {}, {}, 0; save() end) end },
    { 'Accuse', function() U.go('accuse') end, { on = true } } })
end
function S.doc(gg, i)
  local d = DOCS[i]
  U.head(gg, d[1], d[2])
  local lines = {}
  for p in (d[4] .. '\n'):gmatch('([^\n]*)\n') do
    for _, l in ipairs(p == '' and { '' } or kit.wrap(p, 'medium', W - 72)) do lines[#lines + 1] = l end
  end
  gg:rect(14, 78, W - 28, 588, { line_width = 2 })
  local a, b = U.pager(gg, 'doc', #lines, 19, 678)
  for k = a, b do U.text(gg, 36, 94 + (k - a) * 29, lines[k], 'medium') end
  U.bar(gg, { { 'Back to the evidence', U.back } })
end
function S.accuse(gg)
  U.head(gg, 'Your accusation', mode == 'AB' and 'Choose one of each' or 'Agree with your partner first')
  local y, all = 80, true
  for q, v in ipairs(Q) do
    U.text(gg, 20, y, v[1], 'medium'); y = y + 34
    for n, o in ipairs(v[2]) do
      U.btn(gg, 20, y, W - 40, 40, o, function() ans[q] = n; save() end, { font = 'small', on = ans[q] == n })
      y = y + 45
    end
    y = y + 10
    all = all and ans[q] ~= nil
  end
  U.bar(gg, { { 'Back', U.back }, { 'That is my answer', function()
    tries = tries + 1; save()
    local right = 0
    for q, v in ipairs(Q) do if ans[q] == v[3] then right = right + 1 end end
    if right == #Q then U.page.solved = 1; U.go('solved') else U.say('Not quite', right .. ' of ' .. #Q .. ' are right. Look at the evidence again.') end
  end, { off = not all, on = all } } })
end
function S.solved(gg)
  U.head(gg, 'Case closed', tries == 1 and 'Solved at the first try' or 'Solved in ' .. tries .. ' tries')
  local lines = {}
  for p in (END .. '\n'):gmatch('([^\n]*)\n') do
    for _, l in ipairs(p == '' and { '' } or kit.wrap(p, 'medium', W - 48)) do lines[#lines + 1] = l end
  end
  local a, b = U.pager(gg, 'solved', #lines, 19, 678)
  for k = a, b do U.text(gg, 24, 90 + (k - a) * 29, lines[k], 'medium') end
  U.bar(gg, { { 'The evidence', function() U.home() end } })
end
U.run(S, { load = load })
if rawget(_G, '__TEST') then __TEST.api.docs = mine; __TEST.api.mode = function() return mode end end
