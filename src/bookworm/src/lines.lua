-- What the bookworm says: short lines by situation, filled in with the book it is eating. pick()
-- takes a seed so a line stays put until something changes (a tap, a new day, a new book).
--
-- {title} the book (shortened), {pct} how far, {name} the bookworm, {min} minutes read today,
-- {trait} its character, {other} another name (the moth that left).

local L = {}

L.EGG = {
  'An egg. Something inside is waiting for a good book.',
  'It is warm. Tap it and see.',
  'It wobbled a little when you opened a book.',
}

L.FULL = {
  'Mmm. {title}. Crunchy.',
  '{pct}% of {title} eaten. Saving the ending for later.',
  'Today tasted of {title}. {min} minutes of it.',
  'I nibbled a semicolon. It was worth it.',
  'Full of {title}. Please do not shake the shelf.',
  'That chapter had a lovely aftertaste.',
  'I would rate today\'s pages a solid crunch.',
  'Do not tell me how it ends. I want to eat it myself.',
  'I am made of {min} minutes of reading today. Good minutes.',
  'Commas are my favourite crumbs.',
}

L.PECKISH = {
  'A page or two would be nice.',
  'Peckish. {title} smells good from here.',
  'Yesterday was quiet. Just saying.',
  'I could manage a paragraph. Or ten.',
}

L.HUNGRY = {
  'My tummy is growling in italics.',
  'Even a footnote would do.',
  'Is {title} still open somewhere? I can smell it.',
  'Hungry. Very hungry. Ask any caterpillar.',
  'I ate the margins. They were empty.',
}

L.SULKY = {
  'Hmph.',
  'Oh, you are back. I had not noticed. (I had.)',
  'I have been reading the back of the shampoo bottle. In my mind.',
  'I am not talking to people who do not read.',
  'Fine. I will chew the spine of the dictionary.',
  'Days without a page. Days.',
}

L.HIDING = {
  '(something rustles inside {title})',
  '(a tiny voice from between the pages: read me)',
  '(the bookworm is hiding until you read again)',
}

L.HATCHED = {
  'Hello! Are you my reader? You look like a reader.',
  'Hello! I hatched on {title}.',
  'Out of the egg and straight into {title}.',
}
L.GREW = {
  'I grew! I am {other} now.',
  'Look at me: {other}. All that reading.',
}
L.FINISHED = {
  'We finished {other}! Four crumbs out of five.',
  'The end of {other}. I licked the last full stop.',
  '{other}: done. I would read it again, slowly.',
  'Finished {other}. I need a nap and another book.',
}
L.MOTH = {
  '{other} spun a cocoon and flew off as a moth. I am the new one.',
  'My mother {other} left me this shelf. I will look after it.',
}
L.WOKE = {
  'Oh! I was dreaming of crumbs. What did I miss?',
  'Awake again. Is that a new book?',
}
L.HIDE_NOTE = { '(hiding in a book until you read again)' }

L.TRAIT = {
  owl = { 'Reading by moonlight again? Same.', 'The best pages are after ten.' },
  lark = { 'Morning reading. My favourite breakfast.', 'Up with the sun and straight into a book.' },
  marathon = { 'Such long sittings. I am mostly made of chapters.', 'One more chapter. Always one more.' },
  nibbler = { 'Little bites, every day. I like a light diet.', 'A page here, a page there. Delicious.' },
  steady = { 'Every day, without fail. You are my clock.', 'Another day, another page. I love routine.' },
  butterfly = { 'Three books at once? My tummy is a library.', 'A bit of this, a bit of that. A tasting menu.' },
  loyal = { 'Just {title}, day after day. I respect that.', 'We are very faithful to {title}.' },
  finisher = { 'You finish what you start. I admire that.', 'Another ending. You collect them.' },
  curious = { 'What shall we read next?', 'I wonder what the next book tastes like.' },
}

-- its taste, from what it has been eating (taste.lua)
L.TASTE = {
  horror = { 'Another haunted house? I am sleeping with the light on.', 'I checked under the bed. Twice.',
             'If that book has a cellar, I am not going down.', 'Every creak is a chapter now. Thanks.' },
  mystery = { 'The butler. It is always the butler.', 'I have a theory about page 212.',
              'Nobody leaves this bookshelf until I find the culprit.', 'Elementary. Mostly.' },
  romance = { 'Will they, won\'t they? They will. They always will.', 'I sighed so hard my glasses fogged up.',
              'Two people, one bed at the inn. I know how this goes.', 'My heart is mostly made of chapter twelve.' },
  fantasy = { 'I would like a dragon. A small one.', 'There is a map at the front. I ate it first.',
              'Book one of nine? Wonderful. Snacks for a year.', 'I am the chosen worm. Obviously.' },
  scifi = { 'I calculated the ship\'s orbit. It is fine. Probably.', 'Space is big. Books about it are bigger.',
            'If the robot is nice in chapter one, it is a trap.', 'Ready for lift-off. Page by page.' },
  adventure = { 'X marks the spot. I marked it with a crumb.', 'I packed a rope. Bookworms always pack a rope.',
                'A storm, a ship, a map. Perfect weather.', 'Onward! (Turn the page.)' },
  classic = { 'This one is older than the shelf. Delicious.', 'A thousand pages. I approve of the effort.',
              'One does not skim a classic. One chews.', 'Everyone in it is unhappy in their own way.' },
  nonfiction = { 'Did you know? I know. I ate the footnotes.', 'I am now an expert. On page 40 of it.',
                 'Facts are crunchy. Figures are chewy.', 'I underlined that. With my teeth.' },
}

-- a review when a book of that kind ends
L.REVIEW = {
  horror = { 'Finished {other}. I will never sleep again. Five crumbs.', '{other}: done. I am hiding behind the dictionary.' },
  mystery = { 'Finished {other}. I knew it all along. (I did not.)', '{other}: solved. Case closed, crumbs out of five: four.' },
  romance = { 'Finished {other}. They kissed! I cried into a margin.', '{other}: done. Happily ever after, my favourite flavour.' },
  fantasy = { 'Finished {other}. When is the next one? Now?', '{other}: done. The dragon was the best part.' },
  scifi = { 'Finished {other}. Back to Earth. It is so small.', '{other}: done. My antennae are still buzzing.' },
  adventure = { 'Finished {other}. Home at last, and covered in sand.', '{other}: done. I would sail with them again.' },
  classic = { 'Finished {other}. I feel taller and slightly sad.', '{other}: done. A classic for a reason.' },
  nonfiction = { 'Finished {other}. I am now unbearable at parties.', '{other}: done. Ask me anything. Anything in it.' },
}

-- the elder grumbles
L.ELDER = {
  'In my day, books had more pages.', 'My glasses need glasses.', 'I remember when this shelf was empty.',
  'Young worms these days. Audiobooks.', 'Back in my larva days, we chewed hardcovers.',
}

L.PET = {
  'Hehe. That tickles.',
  'Pat pat. More pages please.',
  'I purr. Bookworms can purr. Look it up.',
  'Mind the glasses.',
  'Again!',
}

L.DREAM = {
  'dreaming of {title}…',
  'dreaming of page {page}…',
  'dreaming of a library with no closing time…',
  'dreaming of the next chapter…',
}
L.DREAM_HUNGRY = { 'dreaming of snacks…', 'dreaming of a very long book…' }
L.DREAM_EGG = { 'an egg, resting' }

-- the lines of a kind of creature (pet.lua SPECIES): the bookworm's are these, the others' are a
-- module each (lines_<key>.lua), loaded only when that one is awake; anything they lack is the
-- bookworm's
local voices = {}
function L.voice(key)
  if not key or key == 'worm' then return L end
  if not voices[key] then voices[key] = setmetatable(require('lines_' .. key), { __index = L }) end
  return voices[key]
end

-- the lines of version 2: treats, the room, the time of day, dressing up
for k, v in pairs({
  TREAT = {
    'Crumbs! The good kind.', 'For me? You should not have. (You should.)', 'Mmf mmf mmf. Thank you.',
    'I will save half for later. I will not.', 'Best shelf in the whole library, this.', 'Is it my birthday? Let us say yes.' },
  FEAST = { 'A midnight feast! Nobody tell the librarian.', 'I have never been this happy or this round.' },
  POOR = { 'Our crumb jar is a bit empty. Read a page or two?' },
  NIGHT = { 'Zzz... one more page... zzz...', 'Shh. Tap softly.', 'Zzz... the end... of chapter one... zzz...' },
  WOKEN = { 'Mm? Is it morning? Read me something short.', 'I was only resting my eyes.' },
  MORNING = { 'Good morning! What are we reading?', 'Sun is up. Book is open. Perfect.' },
  EVENING = { 'Evening is the best time for a chapter.', 'Tea, blanket, book. In any order.' },
  WISH = { 'You did it! A wish came true.', 'Wish granted. You are very good at this.' },
  WISHES = { 'All three wishes in one day! I am telling everyone.' },
  WEAR = { 'How do I look? Be honest. Be kind.', 'It fits! I feel taller.', 'Very literary. Very me.' },
  ROOM = { 'Oh, I love it there.', 'Now it feels like home.', 'Cosy. Extremely cosy.' },
  WINDOW = { 'I like the weather best from in here.', 'You can see all the way to the last page from here.' },
  SHELF = { 'Every book we finish goes up there.', 'I dust it with my tail.', 'So much room for more.' },
  THINGS = {
    plant = 'The plant says hello. It is a quiet hello.', lamp = 'Good light for small print.',
    telescope = 'I looked for the end of the story. It is far away.', cat = 'Do not wake the cat. The cat is in charge.',
    stack = 'My to-be-read pile. It is holding up the tea.', tea = 'The tea is still warm. It is always still warm.',
    globe = 'I have been to all of these places, by book.', gram = 'It plays one song. It is a good song.',
    stove = 'Toasty. Keep the paperbacks back a bit.', fish = 'The fish has read everything. Twice.',
    lights = 'I turned on the stars.', moon = 'I painted the moon from memory.', clock = 'Is it reading time? It is always reading time.',
    bunting = 'We are celebrating. I forget what. Page one?', map = 'X marks the good bit.' },
  EMPTY = { 'This corner is empty. Decorate has ideas.' },
  GIFT = '{other}, for reading {title}. It suits me.',
}) do L[k] = v end
L.EGG = { 'Something is moving in there. Tap the egg.', 'Tap, tap. It taps back.', 'A crack! Tap it again.' }

local function short(s, n)
  s = tostring(s or '')
  if utf8.len(s) and utf8.len(s) > n then
    local cut = utf8.offset(s, n) or (n + 1)
    return s:sub(1, cut - 1) .. '…'
  end
  return s
end
L.short = short

-- only the lines whose fields are all known (a book has no page number before it is paginated)
function L.known(list, f)
  local out = {}
  for _, s in ipairs(list) do
    local ok = true
    for k in s:gmatch('{(%a+)}') do if f[k] == nil or f[k] == '' then ok = false end end
    if ok then out[#out + 1] = s end
  end
  return #out > 0 and out or list
end

-- one line of list, by seed, with its fields filled in
function L.pick(list, seed, f)
  if not list or #list == 0 then return '' end
  local s = list[(seed % #list) + 1]
  f = f or {}
  return (s:gsub('{(%a+)}', function(k)
    local v = f[k]
    if v == nil or v == '' then
      if k == 'title' then return 'this book' end
      if k == 'pct' then return 'some' end
      return '…'
    end
    return tostring(v)
  end))
end

return L
