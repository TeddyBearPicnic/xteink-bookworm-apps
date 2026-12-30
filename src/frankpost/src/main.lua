-- Frankenstein by Post (MIT; Mary Shelley's text is in the public domain): the novel in letters of one sitting each,
-- as Robert Walton posts it home to his sister.
local U = require('ui')
local T = require('story')
local items = {}
for i, l in ipairs(T.lines('index.tsv')) do
  local f = T.fields(l)
  if f[2] then items[i] = { at = i - 1, title = f[1], sub = f[2], mark = 'No ' .. i, text = function() return T.file(('f%02d.txt'):format(i)) end } end
end
local function every(n) return function() return U.today(), n end end
T.serial({
  title = 'Frankenstein by Post', sub = 'Mary Shelley', items = items, one = 'letter', many = 'letters',
  scene = function(d)
    d.line({ 240, 8, 240, 108 }, 5); d.line({ 196, 26, 196, 108 }, 4); d.line({ 284, 26, 284, 108 }, 4)
    d.white({ 216, 20, 264, 20, 270, 60, 210, 60 }, 3); d.white({ 176, 38, 216, 38, 220, 72, 172, 72 }, 3); d.white({ 264, 38, 304, 38, 308, 72, 260, 72 }, 3); d.white({ 208, 66, 272, 66, 276, 98, 204, 98 }, 3)
    d.poly({ 240, 8, 262, 13, 240, 19 }); d.poly({ 152, 104, 338, 104, 314, 138, 176, 138 })
    d.white({ 20, 138, 44, 74, 66, 92, 92, 48, 116, 84, 146, 138 }, 3); d.line({ 92, 48, 84, 90, 100, 138 }, 2); d.line({ 44, 74, 52, 138 }, 2)
    d.white({ 338, 138, 362, 82, 388, 100, 414, 58, 462, 138 }, 3); d.line({ 414, 58, 404, 98, 420, 138 }, 2)
    d.line({ 14, 140, 466, 140 }, 3); d.line({ 60, 149, 170, 149 }, 2); d.line({ 230, 149, 300, 149 }, 2); d.line({ 350, 149, 430, 149 }, 2)
  end,
  intro = 'Robert Walton is sailing north and writes home to his sister. One day he takes a half-frozen stranger on board, who has a story to tell.\n\nThe whole novel comes to you in ' .. #items .. ' letters, each short enough for one sitting. How often should the post come?',
  starts = { { 'Every day', every(1), true }, { 'Every other day', every(2) }, { 'Once a week', every(7) } },
  waiting = function(n, date) return n <= 1 and 'The next letter comes tomorrow.' or 'The next letter comes on ' .. date .. '.' end,
  finished = 'That was the last letter.\n\nYou can read them all again, or start over from the options.',
  about = 'The complete novel. Chapters longer than one sitting come in two or three letters.\n\nText: Mary Shelley, in the public domain, from the Standard Ebooks edition.',
})
