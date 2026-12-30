-- Missing Person (MIT): an archive you search by typing words. Every paper you find gives you new words to try.
local U = require('ui')
local T = require('story')
local W, H = kit.W, kit.H
-- { title, date, text, more words that find it }
local D = {
  { 'Police notice', '14 February 1957', 'MISSING from her lodgings in Salter Street since Saturday the 9th: Ida Fenn, aged 27, proofreader at the Harbour Press. Slight, dark hair, ink on right hand. Last seen in a grey coat with one odd button.\n\nMiss Fenn left her purse and spectacles behind. Anyone with information should ask for Sergeant Dow.', 'ida fenn police notice' },
  { 'Statement of the landlady', '12 February 1957', 'Mrs Quill, 8 Salter Street: "She paid on Fridays and never had a visitor but the one, a Mr Lisle, a gentleman with a stammer, who brought her papers from the Press.\n\nOn the Saturday I heard the typewriter until four, and then it stopped in the middle of a line. You could tell. When I went up the window was open and the kettle was still warm. She had taken nothing but the green suitcase."', 'quill landlady salter' },
  { 'Personnel card, Harbour Press', '1954', 'FENN, Ida M. Proofreader. Joined June 1954.\nReferences: Saint Brannock\'s School. Dr A. Verity.\n\nRemarks: Remarkably accurate. Found eleven errors in the tide tables that had stood for nine years. Mr Lisle wishes her kept on.', 'press harbour proofreader card' },
  { 'Interview with Mr Lisle', '13 February 1957', '"I only c-carried the proofs. The last job was the new tide tables, for the pilots and the Observatory. She sent them back on the Friday with a note, and the note upset Mr Garrow very much. He told me to b-burn it.\n\nNo. I did not burn it. I put it where she would have put it: with the mistakes."\n\nAsked what he meant, Mr Lisle said that every press has a box for spoiled pages, and theirs is called the Hell Box.', 'lisle stammer' },
  { 'From the Hell Box', '8 February 1957', 'Mr Garrow,\n\nThis is not a printer\'s error. The figures for Gannet Sound have been altered on the copy, in another hand, after the Observatory signed it. High water is given forty minutes late, on eight nights only, always at the new moon.\n\nA boat that trusted these tables would go on the rocks. I do not think that is an accident. I think it is what they are for.\n\nI shall not pass them.\n\nI. Fenn', 'hell box note spoiled' },
  { 'Mr Garrow, manager', '15 February 1957', '"Miss Fenn was overtired. We are a small press. We print what we are sent.\n\nThe order was paid for by the Meridian Salvage Company, in advance and in cash, and I saw no reason to be difficult about it."', 'garrow manager' },
  { 'Company register', '1956', 'MERIDIAN SALVAGE COMPANY. Registered October 1956. Business: the recovery of wrecks and cargoes, Gannet Sound and adjoining coast.\n\nDirectors: H. Garrow; Captain R. Strake.', 'meridian salvage company' },
  { 'Coastguard log, Gannet Sound', '1956 to 1957', '30 December. Coaster ALMA aground on the Tines, new moon. Crew saved. Cargo taken off by Meridian Salvage.\n\n28 January. DUTCH LADY aground on the Tines, new moon. Two lost. Cargo taken off by Meridian Salvage.\n\n"Both masters were using the same proof sheets of the new tables, given out free in the harbour. - W. Pike, coastguard"', 'gannet sound coastguard tines alma dutch lady wreck pike' },
  { 'Captain Strake', 'Undated clipping', 'Captain Rollo Strake, late of the salvage tug PATIENCE, was fined on Tuesday for removing a buoy. He told the magistrate that he had mistaken it for another buoy.', 'strake captain patience tug buoy' },
  { 'Letter from Dr Verity', '20 February 1957', 'Sergeant,\n\nYou ask what I can tell you about Ida Fenn. I taught her mathematics at Saint Brannock\'s, and I now keep the tide gauge at the Observatory. She was the best pupil I ever had. She could not see a wrong number without a sort of toothache.\n\nI have not seen her. I should say so in any case, and you may make of that what you like.\n\nShe had one friend at school, a Nan Pike, whose people were on the lights.\n\nA. Verity', 'verity doctor observatory mathematics' },
  { 'School photograph', '1947', 'SAINT BRANNOCK\'S, UPPER FIFTH. Back row, third and fourth from the left: Ida Fenn, Nan Pike. They have swapped hats.\n\nOn the back, in pencil: "If ever in trouble: three long, one short. N."', 'brannock school photograph nan hats' },
  { 'Pawnbroker\'s ticket', '9 February 1957', 'One TYPEWRITER, portable, letter e worn. Two pounds ten.\nPledged by: Miss N. Grey.\n\nThe pawnbroker recalls a woman in a grey coat, short-sighted, who bought two things out of the window with the money: a signalling lamp and a pair of gentleman\'s boots.', 'pawn typewriter grey coat' },
  { 'Left luggage, Central Station', '9 February 1957', 'GREEN SUITCASE, small. Deposited 5.20 p.m. Never collected.\n\nOpened by Sergeant Dow on the 18th. Contents: bricks, wrapped in tide tables. A railway ticket to London, not used.\n\nNote by Sgt Dow: "She wanted us to look at the trains."', 'green suitcase luggage station train london' },
  { 'Bus conductor\'s report', '9 February 1957', 'Last bus to Pike\'s Landing, 6.05 p.m. Four passengers. One was a young lad in boots too large for him, who missed the step twice and paid with a two-pound note. He asked if there was a boat out to the Skerry on a Saturday.\n\nTold him only the relief boat, and that not until the lamp wanted oil.', 'bus conductor landing boots lad boat' },
  { 'Lighthouse service list', '1957', 'The Skerry Light, Gannet Sound.\nKeeper: W. Pike (father, retired January).\nActing keeper: Miss N. Pike.\nAssistant: vacant.\n\nAdded in ink: "Assistant now found. A nephew, I. Gray. Quiet lad. Reads everything twice."', 'skerry light lighthouse keeper nephew gray' },
  { 'Coastguard log, Gannet Sound', '28 February 1957', 'New moon. Thick weather.\n\n11.40 p.m. Steamer CORONA, eleven crew, standing in for the harbour on the new tables. Skerry light seen to change: three long, one short, over and over. Not a signal in any book. Corona\'s master slowed to make it out, and so had time to see white water on the Tines.\n\nCorona safe. Tug PATIENCE was lying off the rocks with no lights, and is asked to explain herself.', 'corona steamer signal three long short february' },
  { 'Magistrates\' court', 'April 1957', 'H. Garrow and R. Strake were sent for trial today for the wrecking of the ALMA and the DUTCH LADY. The altered tables were produced, and a proofreader\'s note.\n\nThe court asked where the writer of the note could be found. Sergeant Dow said that inquiries had come to nothing, and that in his opinion they should be let.', 'court trial dow sergeant magistrate' },
  { 'Notice to mariners', 'May 1957', 'Corrected tide tables for Gannet Sound are now issued free of charge.\n\nThe Observatory thanks the assistant keeper of the Skerry Light, who has checked every figure, and has asked for no other payment than a pair of spectacles.', 'tide tables mariners spectacles corrected' },
}
local Q = {
  { 'Where is Ida Fenn?', { 'In London', 'At the Skerry Light', 'With Dr Verity', 'Lost in the Sound' }, 2 },
  { 'Under what name?', { 'Miss N. Grey', 'I. Gray, a nephew', 'Nan Pike', 'W. Pike' }, 2 },
  { 'Whom was she hiding from?', { 'Her landlady', 'Mr Lisle', 'Garrow and Strake', 'The coastguard' }, 3 },
}
local END = 'Sergeant Dow reads your report twice. Then he goes to the window and looks at the harbour for a while.\n\n"The Skerry," he says. "A lad who reads everything twice."\n\nShe had known that nobody would believe a proofreader. So she sent the police to look at the trains, put on a pair of boots, and went to the one place on the coast from which a false table could be put right: the light itself.\n\nThe sergeant takes the file, writes "No trace" across the front, and signs it. He seems very pleased with his handwriting.\n\n"There\'s a relief boat on Saturday," he says. "If you were going that way. Somebody ought to take her spectacles out."'
local found, order, words, ans, tries, solved = {}, {}, {}, {}, 0, false
local query, res = '', nil
local function save()
  local r = { { 'M', tries, solved and 1 or 0 } }
  for _, i in ipairs(order) do r[#r + 1] = { 'F', i, found[i] } end
  for _, w in ipairs(words) do r[#r + 1] = { 'W', w } end
  for q, a in pairs(ans) do r[#r + 1] = { 'A', q, a } end
  U.save('search.txt', r)
end
local function fold(s) return (s:lower():gsub('’', "'"):gsub("'s%f[%W]", ''):gsub('[^%w]+', ' '):gsub('^ ', ''):gsub(' $', '')) end
local INDEX = {}
for i, d in ipairs(D) do INDEX[i] = ' ' .. fold(d[1] .. ' ' .. d[3] .. ' ' .. d[4]) .. ' ' end
local COMMON = {}
for w in ('a an the and of in on to it is was he she i you at by for with not no that this be as'):gmatch('%a+') do COMMON[w] = true end
-- like a real card index: every word must be there, and only the first four cards are brought up
local function search(s)
  query, res = s, { all = 0 }
  local ws = {}
  for w in fold(s):gmatch('%S+') do if not COMMON[w] then ws[#ws + 1] = w end end
  if #ws == 0 then return end
  for i, t in ipairs(INDEX) do
    local ok = true
    for _, w in ipairs(ws) do if not (t:find(' ' .. w .. ' ', 1, true) or (#w > 3 and t:find(' ' .. w, 1, true))) then ok = false end end
    if ok then res.all = res.all + 1; if #res < 4 then res[#res + 1] = i end end
  end
  for k, w in ipairs(words) do if w == s then table.remove(words, k) break end end
  table.insert(words, 1, s); words[13] = nil; save()
end
local function load()
  T.load_size(); found, order, words, ans, tries, solved = {}, {}, {}, {}, 0, false
  for _, r in ipairs(U.rows('search.txt')) do
    if r[1] == 'M' then tries, solved = tonumber(r[2]) or 0, r[3] == '1' elseif r[1] == 'F' then local i = tonumber(r[2]); if D[i] then order[#order + 1] = i; found[i] = r[3] or '' end
    elseif r[1] == 'W' then words[#words + 1] = r[2] elseif r[1] == 'A' then ans[tonumber(r[2])] = tonumber(r[3]) end
  end
end
local function open(i) return function() if not found[i] then found[i] = query; order[#order + 1] = i; save() end; U.page.doc = 1; U.go('doc', i) end end
local function ask() U.ask('Search the archive for', '', function(s) if s ~= '' then search(s); if U.cur == 'home' then U.go('results') end end end, 40) end
local function row(gg, i, y, new)
  gg:rect(16, y, W - 32, 68, { line_width = new and 3 or 1 })
  U.text(gg, 28, y + 8, U.fit(D[i][1], W - 60, 'medium'), 'medium'); U.text(gg, 28, y + 40, D[i][2] .. (new and '  -  new' or ''))
  U.hit(16, y, W - 32, 68, open(i))
end
local S = {}
function S.home(gg)
  U.head(gg, 'Missing Person', solved and 'Case closed' or #order == 0 and 'Harbour town, 1957' or U.n(#order, 'paper') .. ' found of ' .. #D)
  local fresh = #order == 0
  if fresh then                                                  -- the archive: a cabinet, and one drawer open
    local d = U.pen(gg, 0, 80, 1)
    d.box(96, 6, 130, 128, 4, 4); for k = 0, 2 do d.box(106, 16 + k * 38, 110, 32, 3, 3); d.box(146, 22 + k * 38, 30, 9, 2); d.fill(150, 38 + k * 38, 22, 5, 2) end
    d.box(268, 4, 112, 128, 3, 2); d.box(284, 18, 80, 72, 3); d.disc(324, 46, 15, 3); d.white({ 296, 90, 302, 70, 316, 62, 332, 62, 346, 70, 352, 90 }, 3); d.line({ 308, 40, 324, 28, 340, 40 }, 4)
    d.line({ 286, 104, 362, 104 }, 5); d.line({ 296, 118, 352, 118 }, 2); d.line({ 40, 136, 440, 136 }, 4)
  end
  if fresh then U.para(gg, 24, 232, W - 48, 'Ida Fenn, a proofreader, has not been seen since Saturday. The archive has eighteen papers that touch on the case, and no list of them.\n\nSearch for a word, read what comes up, and search again for whatever catches your eye: a name, a place, a thing. The clerk only ever brings four papers at a time, so the more exact the better.\n\nYou could begin with "Ida Fenn".', 'medium', 13)
  else
    U.text(gg, 24, 84, 'Words you have tried', 'medium')
    local x, y = 24, 120
    for _, w in ipairs(words) do
      local ww = math.min(W - 48, kit.width(kit.font('medium'), w) + 28)
      if x + ww > W - 24 then x, y = 24, y + 54 end
      if y > 400 then break end
      U.btn(gg, x, y, ww, 46, U.fit(w, ww - 14, 'medium'), function() search(w); U.go('results') end); x = x + ww + 8
    end
  end
  U.btn(gg, 40, fresh and 610 or 500, W - 80, fresh and 58 or 66, 'Search', ask, { on = true })
  U.btn(gg, 40, fresh and 674 or 582, W - 80, fresh and 54 or 58, 'Papers found so far', function() U.page.found = 1; U.go('found') end, { off = #order == 0 })
  U.bar(gg, { { 'Start over', function() U.sure('Start over?', 'Everything you have found goes back into the archive.', 'Start over', function() found, order, words, ans, tries, solved = {}, {}, {}, {}, 0, false; save() end) end, { off = #order == 0 } },
    { solved and 'The ending' or 'I know where', function() if solved then U.page.solved = 1; U.go('solved') else U.go('answer') end end, { off = #order < 5 } } })
end
function S.results(gg)
  U.head(gg, '"' .. query .. '"', res.all == 0 and 'Nothing under that' or res.all > 4 and res.all .. ' papers. The clerk brings the first four.' or U.n(res.all, 'paper'))
  for k, i in ipairs(res) do row(gg, i, 90 + (k - 1) * 78, not found[i]) end
  if res.all == 0 then U.para(gg, 24, 100, W - 48, 'The clerk shakes his head. Try a name or a thing from the papers you have.', 'medium') end
  U.btn(gg, 40, 470, W - 80, 66, 'Search again', ask, { on = true })
  U.bar(gg, { { 'Back', U.back } })
end
function S.doc(gg, i) U.head(gg, D[i][1], D[i][2]); T.page(gg, 'doc', D[i][3], { y = 94, frame = true }); U.bar(gg, { { 'Back', U.back }, { 'Aa', T.bigger }, { 'Search', function() U.ask('Search the archive for', '', function(s) if s ~= '' then search(s); U.back(); if U.cur ~= 'results' then U.go('results') end end end, 40) end, { on = true } } }) end
function S.found(gg)
  U.head(gg, 'Papers found', #order .. ' of ' .. #D)
  local a, b = U.pager(gg, 'found', #order, 7, 678)
  for k = a, b do row(gg, order[k], 84 + (k - a) * 78) end
  U.bar(gg, { { 'Back', U.back } })
end
function S.answer(gg)
  U.head(gg, 'Your report', 'Choose one of each')
  local y, all = 80, true
  for q, v in ipairs(Q) do
    U.text(gg, 20, y, v[1], 'medium'); y = y + 34
    for n, o in ipairs(v[2]) do U.btn(gg, 20, y, W - 40, 38, o, function() ans[q] = n; save() end, { font = 'small', on = ans[q] == n }); y = y + 43 end
    y = y + 8; all = all and ans[q] ~= nil
  end
  U.bar(gg, { { 'Back', U.back }, { 'Hand it in', function()
    tries = tries + 1; local right = 0
    for q, v in ipairs(Q) do if ans[q] == v[3] then right = right + 1 end end
    if right == #Q then solved = true; save(); U.page.solved = 1; U.home(); U.go('solved') else save(); U.say('The sergeant shakes his head', right .. ' of ' .. #Q .. ' are right. There is more in the archive.') end
  end, { off = not all, on = all } } })
end
function S.solved(gg) U.head(gg, 'Found', tries == 1 and 'At the first try' or 'In ' .. tries .. ' tries'); T.page(gg, 'solved', END, { y = 90 }); U.bar(gg, { { 'Back', U.back } }) end
U.run(S, { load = load })
if rawget(_G, '__TEST') then __TEST.api.D = D; __TEST.api.res = function() return res end; __TEST.api.try = function(s) search(s) return res end; __TEST.api.solved = function() return solved end end
