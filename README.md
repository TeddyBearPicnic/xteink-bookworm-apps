# Bookworm & friends: a cosy look for the Xteink X4 Pro

Twenty-four apps for the **Xteink X4 Pro** e-reader (stock XTOS Licorice firmware), restyled to look like one set and to be quick to use on e-ink. A small bookworm lives in most of them.

![Bookworm](docs/bookworm.png)
![My Library and Reading Home](docs/library-home.png)
![Anki, Dictionary, Highlight Review](docs/study.png)
![Wikipedia, Calendar, Timekeeper, TBR Planner](docs/tools.png)
![The ten new apps](docs/ten-new.png)
![Notebook, Highlight Review, Literary Clock, Word Clock](docs/notes-clocks.png)

**Twelve of these apps, and the original Bookworm, are by [omer-faruq](https://github.com/omer-faruq-xteink/touch-licorice-apps).** This repo adds the new look, rebuilds Bookworm, and adds My Library and ten small apps for making and home. If you like the apps, star the original.

> **Please note:** the screenshots are drawn on a computer from the apps' real code. The apps pass their offline tests and the earlier versions have been tried on a real X4 Pro. **Not yet tried on a reader:** Bookworm 2.2, My Library filling itself, and the ten new apps. If something looks off, please open an issue with a photo.

## Install

No custom firmware. It takes a few minutes.

1. Download the zip from the [latest release](https://github.com/TeddyBearPicnic/xteink-bookworm-apps/releases/latest): it has every app. Or take single ones from [`packages`](packages).
2. Connect the reader in USB mode and copy the `.xtapp` files to the top of its card, not inside a folder.
3. **For Bookworm**, also copy the `XTApps` folder inside [`card`](card) onto the reader's card, merging it with the one there. Those are its pictures.
4. On the reader, open **Files** (called **All Files** on some versions) with the **All** filter, tap a package, then **Install**.

These use the same app IDs as the originals, so each one installs over the original and keeps your data. **Don't uninstall first:** that deletes the app's files. An update from Xteink's app store may bring the original look back; just install the package again.

## The apps

| App | What's different here |
|---|---|
| **Bookworm** | Rebuilt: a room with furniture, hats, treats, daily wishes, an ink octopus, a shelf dragon and a sleep screen. Reading earns the crumbs. Every finished book leaves a **keepsake** that suits it, reading sends **postcards**, **My year** makes a page to share, and pets can **visit** each other with a short code |
| **My Library** | New: a wall of covers, book pages with your pace and finish date, a mood and length picker, a reading calendar, yearly goal and badges |
| **Anki** | **Study today** across all your decks, a progress page with your streak, deck folders (name a deck `Folder::Deck`), centred cards, a faster start with many decks |
| **Dictionary** | A proper search page and review cards. Needs dictionary files: the app shows where to get them |
| **Highlight Review** | Each highlight as a framed quotation |
| **Wikipedia** | Tappable links with Back, pictures (tap for full screen), quick facts, a contents list, word meanings (hold a word), and Save for later (hold a link) to read without Wi-Fi |
| **Reading Home** | Picture buttons and clear, matching icons |
| **TBR Planner, Calendar, Timekeeper, Notebook, Notes, Literary Clock, Word Clock** | The shared look: clear tabs, settings with their values on the right, friendlier empty pages |

Ten new ones, for making things and for the house. They work without Wi-Fi:

| App | What it does |
|---|---|
| **Comic Maker** | Draw a four-panel comic with your finger, with speech bubbles and stamps, or an eight-page zine that prints on one sheet and folds into a little book |
| **Sketch Prompts** | Something to draw: an idea, an object, or a jointed figure in a pose, with a timer |
| **Pattern Reader** | Knitting and crochet patterns one row at a time, with two counters and the abbreviations spelled out |
| **Songbook** | Words with chords over them (ChordPro `.cho` files), moved to any key, with guitar shapes |
| **Pocket Phrasebook** | 53 phrases in French, Spanish, Italian, German and Portuguese, shown big. **Not checked by native speakers:** don't rely on it alone for an allergy |
| **Plant Diary** | Watering days and notes; each plant has a portrait that droops when it is thirsty |
| **Pantry** | What is in the freezer, fridge and cupboard, what to use up, and a shopping list |
| **Guest Book** | Visitors draw, sign and leave a line |
| **House Manual** | The Wi-Fi as a code to scan, and pages for the bins, the heating and the rest |
| **Letter Desk** | Write a letter and seal it until a day you choose |

### Fill My Library with your books

My Library fills itself with the books you've opened on the reader. To see every book at once, with its cover, description, chapters and series, make a list on a computer from your EPUBs:

```
pip install pillow
python tools/make_library.py "D:\Books" E:\XTApps\mylibrary\files
```

The first path is your EPUB folder. The second is on the reader's card (use its drive letter). Run it again when you add books: your ratings, reviews and notes stay.

The mood picker needs moods, which EPUBs don't have. Add them yourself in `books.tsv`, 7th column: `cozy`, `funny`, `sad`, `mind-bending`, `tense` or `learn`, separated by commas. Running the script again rewrites that file, so keep a copy.

## Build it yourself

- `src/` has each app, `look/` has the shared look.
- `python look/build.py` puts them together in `build/`. Add `--xtpack PATH` to make packages, with `xtpack.py` from the [original repo](https://github.com/omer-faruq-xteink/touch-licorice-apps).
- `python look/icons.py` redraws the app icons.
- `python tools/run_tests.py` runs the offline tests (`pip install lupa pillow segno`).

To give another app the same look, put it in `src/` and add a line to `APPS` in `look/build.py`.

## Licences

MIT, except **Calendar** (GNU AGPL v3) and **TBR Planner** (GNU GPL v3). Bundled word lists and quotes have their own terms: see [NOTICE.md](NOTICE.md).

Not made or endorsed by Xteink, Anki or Wikipedia.
