-- Dracula As It Happens (MIT; Bram Stoker's text is in the public domain): the novel is made of dated diary entries,
-- letters and cuttings. Each one arrives on its own day, from 3 May to 7 November.
local U = require('ui')
local T = require('story')
local items = {}
for _, l in ipairs(T.lines('index.tsv')) do
  local f = T.fields(l)
  if f[7] then
    local date = f[2] .. ' ' .. U.MON[tonumber(f[3])]
    items[#items + 1] = { at = tonumber(f[1]), title = f[4], sub = date .. (f[5] ~= '' and ('  -  part ' .. f[5] .. ' of ' .. f[6]) or ''), mark = date, text = function() return T.file(f[7], tonumber(f[8])) end }
  end
end
local function may() local y = U.civil(U.today()); return U.days(y, 5, 3), 1 end
T.serial({
  title = 'Dracula As It Happens', sub = 'Bram Stoker', items = items, one = 'entry', many = 'entries',
  intro = 'Dracula is told in diaries, letters and newspaper cuttings, and every one has a date. Here they reach you on those dates, in the order they were written.\n\nIt begins on 3 May. Some days bring nothing. Some bring five.',
  starts = { { 'Begin today', function() return U.today(), 1 end, true }, { 'Keep the real dates (from 3 May)', may } },
  waiting = function(n, date) return n <= 1 and 'No word today.\n\nThe next entry comes tomorrow.' or 'No word today.\n\nThe next entry comes on ' .. date .. ', in ' .. n .. ' days.' end,
  finished = 'That is the whole story.\n\nYou can read any part of it again, or start over from the options.',
  about = 'If you begin today, today is 3 May in the book and each later entry comes as many days after it as in the story.\n\nText: Bram Stoker, 1897, in the public domain, from the Standard Ebooks edition.',
})
