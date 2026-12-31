# Third-party content

## The apps: `src/` (all but `mylibrary` and the thirty-nine small apps below) and `tools/gamekit/`

From [touch-licorice-apps](https://github.com/omer-faruq-xteink/touch-licorice-apps) by omer-faruq,
MIT License, Copyright (c) 2026 Omer Faruk Inel (see `LICENSE`).

Changed here in December 2026: every app has new icons and the shared look (`look/look.lua`) added to
its `index.lua`; Anki, Dictionary, Highlight Review, Wikipedia, Reading Home and Timekeeper have changes
in their own code; Bookworm is rebuilt with new pictures. Calendar also has today's date marked and free
days named in its week view. TBR Planner is changed only by the icon and the look.

## The thirty-nine small apps

Comic Maker, Sketch Prompts, Pattern Reader, Songbook, Pocket Phrasebook, Plant Diary, Pantry, Guest Book,
House Manual, Letter Desk and the twenty-nine listed after them in the README were made for this repo (MIT), on omer-faruq's `kit.lua`. Their pictures and the
two example patterns are original; the example songs (Amazing Grace, Scarborough Fair, Auld Lang Syne) are in
the public domain, and so is the example poem in Translation Bench (Victor Hugo, 1856).

## Text and pictures from the web

The Wikipedia app shows text from Wikipedia and Wiktionary (CC BY-SA 4.0) and pictures from Wikimedia
Commons, each under its own licence. None of it is in this repository.

## Calendar — `src/calendar/`

A port of [calendar.koplugin](https://github.com/omer-faruq/calendar.koplugin) by the same
author (its iCal reading, repeat rules and views, rewritten for the Lua host). The whole Calendar app is
licensed under the **GNU AGPL v3** (`src/calendar/LICENSE`), not MIT.

## TBR Planner — `src/tbr/`

A port of [tbrplanner.koplugin](https://github.com/omer-faruq/tbrplanner.koplugin) by the same
author (its wishlist, planning and calendar, rewritten for the Lua host and the reader's book list).
The whole TBR Planner app is licensed under the **GNU GPL v3** (`src/tbr/LICENSE`), not MIT.

## Anki built-in deck — `src/anki/data/`

Word choice by frequency from **wordfreq** by Robyn Speer (https://github.com/rspeer/wordfreq),
whose data is licensed CC BY-SA 4.0; senses, example sentences and similar words from **WordNet
3.0**, Princeton University ("WordNet ® Princeton University", licence in
`src/anki/LICENSE-WORDNET.txt`). The deck files are therefore shared under CC BY-SA 4.0 as well.

## Literary Clock quotes — `src/litclock/data/`

Sentences from public-domain novels on [Project Gutenberg](https://www.gutenberg.org) by authors
who died before 1956, translations left out, so they are free in the US and in life+70 countries.
Each quote names its book and author on screen.

## Story apps

The texts in Dracula As It Happens (Bram Stoker), Frankenstein by Post (Mary Shelley) and Margin Ghost (Emily Brontë), and the lines in Book Oracle (Austen, Emily and Charlotte Brontë, Dickens, Mary Shelley, Stoker, Wilde), are in the public domain. They were taken from the [Standard Ebooks](https://standardebooks.org) editions, which are dedicated to the public domain (CC0). Everything else in the story apps was written for them and is MIT.

Most app icons use signs from [Phosphor Icons](https://phosphoricons.com) (fill weight), Copyright (c) 2023 Phosphor
Icons, MIT licence: see `look/glyphs/LICENSE`. The others are drawn in `look/icons.py`.
