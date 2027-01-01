<p align="center"><img src="docs/icons/bookworm.png" width="120" alt="A smiling bookworm in enormous wire glasses, lying on a book"></p>

<h1 align="center">Bookworm &amp; friends</h1>

<p align="center"><b>69 cosy apps for the Xteink X4 Pro, on its own firmware.</b><br>Reading, study, drawing and stories, made to look like one set and to be quick on e-ink.</p>

<p align="center">
<a href="https://github.com/TeddyBearPicnic/xteink-bookworm-apps/releases/latest"><img src="https://img.shields.io/github/v/release/TeddyBearPicnic/xteink-bookworm-apps?label=release&color=26222a" alt="Latest release"></a>
<img src="https://img.shields.io/badge/device-Xteink_X4_Pro-26222a" alt="Device: Xteink X4 Pro">
<img src="https://img.shields.io/badge/apps-69-26222a" alt="69 apps">
<a href="#licences"><img src="https://img.shields.io/badge/licence-MIT,_AGPL,_GPL-26222a" alt="Licences: MIT, AGPL, GPL"></a>
</p>

<p align="center"><a href="#what-this-is">What this is</a> · <a href="#install">Install</a> · <a href="#the-apps">The apps</a> · <a href="#build-it-yourself">Build it yourself</a> · <a href="#licences">Licences</a></p>

![Bookworm](docs/bookworm.png)
![My Library](docs/library-home.png)
![Timekeeper, Wikipedia, Notebook, Notes](docs/main-apps.png)
![Six of the small apps](docs/ten-new.png)
![Twelve more of the small apps](docs/more-apps.png)
![Twelve of the story apps](docs/story-apps.png)
![Silly Stories: five picture books](docs/silly-stories.png)

## What this is

A set of apps for the X4 Pro's stock XTOS Licorice firmware, with a small bookworm living in most of them.

**Twelve of these apps, and the original Bookworm, are by [omer-faruq](https://github.com/omer-faruq-xteink/touch-licorice-apps).** This repo adds the new look, rebuilds Bookworm, and adds My Library, thirty-nine small apps for reading, making and home, and sixteen story apps. If you like the apps, star the original.

> **Please note:** the screenshots are drawn on a computer from the apps' real code. The apps pass their offline tests, and this set has been installed on a real X4 Pro. The newest finger drawing, which now makes curves, and the last touches to six icons have only been tested on a computer. If something looks off, please open an issue with a photo.

## Install

No custom firmware. It takes a few minutes.

1. Download from the [latest release](https://github.com/TeddyBearPicnic/xteink-bookworm-apps/releases/latest): one zip has the main fourteen apps, one the thirty-nine small ones, and one the sixteen story apps. Or take single ones from [`packages`](packages).
2. Connect the reader in USB mode and copy the `.xtapp` files to the top of its card, not inside a folder.
3. On the reader, open **Files** (called **All Files** on some versions) with the **All** filter, tap a package, then **Install**.

These use the same app IDs as the originals, so each one installs over the original and keeps your data. **Don't uninstall first:** that deletes the app's files. An update from Xteink's app store may bring the original look back; just install the package again.

**Older versions** are kept on the [releases page](https://github.com/TeddyBearPicnic/xteink-bookworm-apps/releases), back to 1.0.

## The apps

69 apps. All but Wikipedia, Calendar sync and the three under "With friends" work without Wi-Fi.

### Everyday

<table>
<tr>
<td width="33%" valign="top"><img src="docs/icons/bookworm.png" width="52" align="left" alt=""><b>Bookworm</b><br><sub>A pet that lives on your reading, with hats, wishes, keepsakes and postcards</sub></td>
<td width="33%" valign="top"><img src="docs/icons/mylibrary.png" width="52" align="left" alt=""><b>My Library</b><br><sub>A wall of covers, your pace, a mood picker, goals and badges</sub></td>
<td width="33%" valign="top"><img src="docs/icons/inkhome.png" width="52" align="left" alt=""><b>Reading Home</b><br><sub>A home screen with your book, three apps of your choice, and a Shelf that opens My Library</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/tbr.png" width="52" align="left" alt=""><b>TBR Planner</b><br><sub>What to read next, by date</sub></td>
<td width="33%" valign="top"><img src="docs/icons/hlreview.png" width="52" align="left" alt=""><b>Highlight Review</b><br><sub>Your highlights, each as a framed quotation</sub></td>
<td width="33%" valign="top"><img src="docs/icons/anki.png" width="52" align="left" alt=""><b>Anki</b><br><sub>Study today across all your decks, folders, and a page with your streak</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/dict.png" width="52" align="left" alt=""><b>Dictionary</b><br><sub>Search and review cards. Needs dictionary files: the app shows where to get them</sub></td>
<td width="33%" valign="top"><img src="docs/icons/wikipedia.png" width="52" align="left" alt=""><b>Wikipedia</b><br><sub>Links, pictures and quick facts. Hold a word for its meaning, or a link to save it for later</sub></td>
<td width="33%" valign="top"><img src="docs/icons/calendar.png" width="52" align="left" alt=""><b>Calendar</b><br><sub>Day, week, month and agenda</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/timekeeper.png" width="52" align="left" alt=""><b>Timekeeper</b><br><sub>Timers, focus sessions, a stopwatch and counters</sub></td>
<td width="33%" valign="top"><img src="docs/icons/notebook.png" width="52" align="left" alt=""><b>Notebook</b><br><sub>Typed notes with folders and tags</sub></td>
<td width="33%" valign="top"><img src="docs/icons/notes.png" width="52" align="left" alt=""><b>Notes</b><br><sub>Write and draw with your finger</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/litclock.png" width="52" align="left" alt=""><b>Literary Clock</b><br><sub>The time, told by a line from a book</sub></td>
<td width="33%" valign="top"><img src="docs/icons/wordclock.png" width="52" align="left" alt=""><b>Word Clock</b><br><sub>The time in words</sub></td>
<td width="33%"></td>
</tr>
</table>

### For readers

<table>
<tr>
<td width="33%" valign="top"><img src="docs/icons/buddyread.png" width="52" align="left" alt=""><b>Buddy Read</b><br><sub>One book, two readers. Notes stay sealed until you get there</sub></td>
<td width="33%" valign="top"><img src="docs/icons/bookclub.png" width="52" align="left" alt=""><b>Book Club Kit</b><br><sub>The next meeting, whose pick it is, and questions to ask</sub></td>
<td width="33%" valign="top"><img src="docs/icons/whoswho.png" width="52" align="left" alt=""><b>Who's Who</b><br><sub>The people in your book and their family tree</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/storymap.png" width="52" align="left" alt=""><b>Story Map</b><br><sub>Draw a book's world and pin what happened where</sub></td>
<td width="33%" valign="top"><img src="docs/icons/readaloud.png" width="52" align="left" alt=""><b>Read-Aloud</b><br><sub>Where you stopped, who listened, and the voices you gave</sub></td>
<td width="33%" valign="top"><img src="docs/icons/lendinglibrary.png" width="52" align="left" alt=""><b>Lending Library</b><br><sub>Books you have lent, with polite reminders</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/littlelibraries.png" width="52" align="left" alt=""><b>Little Libraries</b><br><sub>The free book boxes near you</sub></td>
<td width="33%" valign="top"><img src="docs/icons/bookplate.png" width="52" align="left" alt=""><b>Bookplate Maker</b><br><sub>Design an Ex Libris label and print a sheet</sub></td>
<td width="33%" valign="top"><img src="docs/icons/translationbench.png" width="52" align="left" alt=""><b>Translation Bench</b><br><sub>The original on top, yours underneath</sub></td>
</tr>
</table>

### Draw and make

<table>
<tr>
<td width="33%" valign="top"><img src="docs/icons/comicmaker.png" width="52" align="left" alt=""><b>Comic Maker</b><br><sub>A four-panel comic, or a zine that folds from one sheet</sub></td>
<td width="33%" valign="top"><img src="docs/icons/sketchprompts.png" width="52" align="left" alt=""><b>Sketch Prompts</b><br><sub>An idea, an object or a pose, with a timer</sub></td>
<td width="33%" valign="top"><img src="docs/icons/flipbook.png" width="52" align="left" alt=""><b>Flipbook</b><br><sub>Draw frames, flip them, print and staple them</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/mandala.png" width="52" align="left" alt=""><b>Mandala</b><br><sub>Every stroke repeats around the circle</sub></td>
<td width="33%" valign="top"><img src="docs/icons/patterntile.png" width="52" align="left" alt=""><b>Pattern Tile</b><br><sub>One square, repeated as wallpaper or cloth</sub></td>
<td width="33%" valign="top"><img src="docs/icons/blockprint.png" width="52" align="left" alt=""><b>Block Print</b><br><sub>White on black, printed mirrored and ready to carve</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/lightstudy.png" width="52" align="left" alt=""><b>Light Study</b><br><sub>Move the light and watch the shadows</sub></td>
<td width="33%" valign="top"><img src="docs/icons/perspective.png" width="52" align="left" alt=""><b>Perspective Grid</b><br><sub>Slide the vanishing points and sketch on top</sub></td>
<td width="33%" valign="top"><img src="docs/icons/lettering.png" width="52" align="left" alt=""><b>Lettering Practice</b><br><sub>Trace alphabets in several hands</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/foldit.png" width="52" align="left" alt=""><b>Fold It</b><br><sub>Origami, one fold on each screen</sub></td>
<td width="33%" valign="top"><img src="docs/icons/patternreader.png" width="52" align="left" alt=""><b>Pattern Reader</b><br><sub>Knitting and crochet, one row at a time</sub></td>
<td width="33%" valign="top"><img src="docs/icons/stitchchart.png" width="52" align="left" alt=""><b>Stitch Chart</b><br><sub>Draw a cross-stitch chart, then follow it</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/quiltplanner.png" width="52" align="left" alt=""><b>Quilt Planner</b><br><sub>Arrange blocks and see how much fabric to buy</sub></td>
<td width="33%" valign="top"><img src="docs/icons/songbook.png" width="52" align="left" alt=""><b>Songbook</b><br><sub>Words and chords (<code>.cho</code> files) in any key</sub></td>
<td width="33%" valign="top"><img src="docs/icons/wordmagnets.png" width="52" align="left" alt=""><b>Word Magnets</b><br><sub>Push word tiles around to make a poem</sub></td>
</tr>
</table>

### Home and life

<table>
<tr>
<td width="33%" valign="top"><img src="docs/icons/plantdiary.png" width="52" align="left" alt=""><b>Plant Diary</b><br><sub>Each plant has a portrait that droops when it is thirsty</sub></td>
<td width="33%" valign="top"><img src="docs/icons/pantry.png" width="52" align="left" alt=""><b>Pantry</b><br><sub>What is in the house, what to use up, what to buy</sub></td>
<td width="33%" valign="top"><img src="docs/icons/housemanual.png" width="52" align="left" alt=""><b>House Manual</b><br><sub>The Wi-Fi as a code to scan, the bins, the heating</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/guestbook.png" width="52" align="left" alt=""><b>Guest Book</b><br><sub>Visitors draw, sign and leave a line</sub></td>
<td width="33%" valign="top"><img src="docs/icons/letterdesk.png" width="52" align="left" alt=""><b>Letter Desk</b><br><sub>Seal a letter until a day you choose</sub></td>
<td width="33%" valign="top"><img src="docs/icons/worrybox.png" width="52" align="left" alt=""><b>Worry Box</b><br><sub>Put a worry away at night; it opens in the morning</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/dreamlog.png" width="52" align="left" alt=""><b>Dream Log</b><br><sub>Written half asleep, and what keeps coming back</sub></td>
<td width="33%" valign="top"><img src="docs/icons/fieldnotes.png" width="52" align="left" alt=""><b>Field Notes</b><br><sub>A nature journal that knows when things return</sub></td>
<td width="33%" valign="top"><img src="docs/icons/cloudspotter.png" width="52" align="left" alt=""><b>Cloud Spotter</b><br><sub>Match the sky and see the weather it often brings</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/museumnotes.png" width="52" align="left" alt=""><b>Museum Notes</b><br><sub>A quick sketch, and why you stopped</sub></td>
<td width="33%" valign="top"><img src="docs/icons/sourdough.png" width="52" align="left" alt=""><b>Sourdough</b><br><sub>Feedings, bakes, and what to change next time</sub></td>
<td width="33%" valign="top"><img src="docs/icons/teacupboard.png" width="52" align="left" alt=""><b>Tea Cupboard</b><br><sub>Steeping times, and what is running low</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/mendingbasket.png" width="52" align="left" alt=""><b>Mending Basket</b><br><sub>What is broken and the part it needs</sub></td>
<td width="33%" valign="top"><img src="docs/icons/knotbook.png" width="52" align="left" alt=""><b>Knot Book</b><br><sub>Useful knots, one step on each screen</sub></td>
<td width="33%" valign="top"><img src="docs/icons/phrasebook.png" width="52" align="left" alt=""><b>Pocket Phrasebook</b><br><sub>53 phrases in five languages, shown big</sub></td>
</tr>
</table>

### Stories, a little each day

You can always skip ahead if you would rather not wait.

<table>
<tr>
<td width="33%" valign="top"><img src="docs/icons/draculadays.png" width="52" align="left" alt=""><b>Dracula As It Happens</b><br><sub>The whole novel, each letter on its own date</sub></td>
<td width="33%" valign="top"><img src="docs/icons/frankpost.png" width="52" align="left" alt=""><b>Frankenstein by Post</b><br><sub>The whole novel in 56 letters</sub></td>
<td width="33%" valign="top"><img src="docs/icons/inheritance.png" width="52" align="left" alt=""><b>The Inheritance</b><br><sub>A house, twelve keys, one room a day</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/marginghost.png" width="52" align="left" alt=""><b>Margin Ghost</b><br><sub>Somebody long gone writes in the margins. Write back</sub></td>
<td width="33%" valign="top"><img src="docs/icons/correspondence.png" width="52" align="left" alt=""><b>The Correspondence</b><br><sub>Letters with a lighthouse keeper; your answers decide the end</sub></td>
<td width="33%" valign="top"><img src="docs/icons/expeditionlog.png" width="52" align="left" alt=""><b>Expedition Log</b><br><sub>Four people and a dog over the ice</sub></td>
</tr>
</table>

### Bedtime and mysteries

<table>
<tr>
<td width="33%" valign="top"><img src="docs/icons/storytime.png" width="52" align="left" alt=""><b>Silly Stories</b><br><sub>Five funny picture books for children, a little different each time</sub></td>
<td width="33%" valign="top"><img src="docs/icons/nightlibrary.png" width="52" align="left" alt=""><b>Night Library</b><br><sub>Opens at eight and lends one short tale a night</sub></td>
<td width="33%" valign="top"><img src="docs/icons/nightradio.png" width="52" align="left" alt=""><b>Night Radio</b><br><sub>Sea weather, late callers and a serial</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/whichdoor.png" width="52" align="left" alt=""><b>Which Door</b><br><sub>A house of 35 rooms with 14 ways out</sub></td>
<td width="33%" valign="top"><img src="docs/icons/bookoracle.png" width="52" align="left" alt=""><b>Book Oracle</b><br><sub>Ask a question; an old novel answers</sub></td>
<td width="33%" valign="top"><img src="docs/icons/casefiles.png" width="52" align="left" alt=""><b>Case Files</b><br><sub>Solve it from the documents, alone or as two detectives</sub></td>
</tr>
<tr>
<td width="33%" valign="top"><img src="docs/icons/missingperson.png" width="52" align="left" alt=""><b>Missing Person</b><br><sub>Search an archive, follow the names, find Ida</sub></td>
<td width="33%"></td>
<td width="33%"></td>
</tr>
</table>

### With friends

These go over Wi-Fi, through a small mailbox that one of you runs for free on Cloudflare: see [`mailbox`](mailbox). Without one, Time Capsule Post still works for letters to yourself.

<table>
<tr>
<td width="33%" valign="top"><img src="docs/icons/penpal.png" width="52" align="left" alt=""><b>Pen Pal</b><br><sub>Letters that take a day, a week or a fortnight</sub></td>
<td width="33%" valign="top"><img src="docs/icons/bottle.png" width="52" align="left" alt=""><b>Message in a Bottle</b><br><sub>Throw one in the sea and see what washes up</sub></td>
<td width="33%" valign="top"><img src="docs/icons/timecapsule.png" width="52" align="left" alt=""><b>Time Capsule Post</b><br><sub>Write to someone, and choose the day it opens</sub></td>
</tr>
</table>

**Good to know.** The phrasebook was not checked by native speakers: don't rely on it alone for an allergy. Knot Book is not for climbing or lifting people; its knots, and the folds in Fold It, were checked by geometry and reasoning, not against a book. Cloud Spotter, Tea Cupboard and Sourdough give general guidance.

### Fill My Library with your books

My Library fills itself with the books you've opened on the reader. To see every book at once, with its cover, description, chapters and series, make a list on a computer from your EPUBs:

```
pip install pillow
python tools/make_library.py "D:\Books" E:\XTApps\mylibrary\files
```

The first path is your EPUB folder. The second is on the reader's card (use its drive letter). Run it again when you add books: your ratings, reviews and notes stay.

From 2.8, a tap on a cover opens the book, and holding it shows its page. **View** shows 4, 6 or 12 covers a page or a list, **Type** and **Author** narrow the shelf, and **More > Home screen** makes My Library the reader's home screen. Two things to know:

- Run the script again after updating to 2.8, or a page of 12 shows titles in place of most covers.
- The page of 12 covers works on a real X4 Pro. If a book doesn't open from its cover, scroll past it once in the reader's own library, then try again.

For the **Type** filter, write a type such as `Novel` or `Nonfiction` in the 10th column of `books.tsv`.

The mood picker needs moods, which EPUBs don't have. Add them yourself in `books.tsv`, 7th column: `cozy`, `funny`, `sad`, `mind-bending`, `tense` or `learn`, separated by commas. Running the script again rewrites that file, so keep a copy.

## Build it yourself

- `src/` has each app, `look/` has the shared look.
- The pictures are drawn in Python with a brush like that of old cartoon films (`pip install cairocffi scipy`): Bookworm's in `src/bookworm/art`, the other apps' in `look/cels.py`.
- `python look/build.py` puts them together in `build/`. Add `--xtpack PATH` to make packages, with `xtpack.py` from the [original repo](https://github.com/omer-faruq-xteink/touch-licorice-apps).
- `python look/icons.py` redraws the app icons, most of them from [Phosphor](https://phosphoricons.com) signs.
- `python tools/run_tests.py` runs the offline tests (`pip install lupa pillow segno`).

To give another app the same look, put it in `src/` and add a line to `APPS` in `look/build.py`.

## Licences

MIT, except **Calendar** (GNU AGPL v3) and **TBR Planner** (GNU GPL v3). Bundled word lists and quotes have their own terms: see [NOTICE.md](NOTICE.md).

Not made or endorsed by Xteink, Anki or Wikipedia.
