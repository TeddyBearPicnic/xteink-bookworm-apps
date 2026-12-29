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
  intro = 'Robert Walton is sailing north and writes home to his sister. One day he takes a half-frozen stranger on board, who has a story to tell.\n\nThe whole novel comes to you in ' .. #items .. ' letters, each short enough for one sitting. How often should the post come?',
  starts = { { 'Every day', every(1), true }, { 'Every other day', every(2) }, { 'Once a week', every(7) } },
  waiting = function(n, date) return n <= 1 and 'The next letter comes tomorrow.' or 'The next letter comes on ' .. date .. '.' end,
  finished = 'That was the last letter.\n\nYou can read them all again, or start over from the options.',
  about = 'The complete novel. Chapters longer than one sitting come in two or three letters.\n\nText: Mary Shelley, in the public domain, from the Standard Ebooks edition.',
})
