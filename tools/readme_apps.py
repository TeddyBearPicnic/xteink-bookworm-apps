"""The apps part of README.md, as groups of cards with icons (docs/icons):  python tools/readme_apps.py"""
import glob, os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = [
 ('Everyday', None, [
  ('bookworm', 'Bookworm', 'A pet that lives on your reading, with hats, wishes, keepsakes and postcards'),
  ('mylibrary', 'My Library', 'A wall of covers, your pace, a mood picker, goals and badges'),
  ('inkhome', 'Reading Home', 'A home screen with picture buttons'),
  ('tbr', 'TBR Planner', 'What to read next, by date'),
  ('hlreview', 'Highlight Review', 'Your highlights, each as a framed quotation'),
  ('anki', 'Anki', 'Study today across all your decks, folders, and a page with your streak'),
  ('dict', 'Dictionary', 'Search and review cards. Needs dictionary files: the app shows where to get them'),
  ('wikipedia', 'Wikipedia', 'Links, pictures and quick facts. Hold a word for its meaning, or a link to save it for later'),
  ('calendar', 'Calendar', 'Day, week, month and agenda'),
  ('timekeeper', 'Timekeeper', 'Timers, focus sessions, a stopwatch and counters'),
  ('notebook', 'Notebook', 'Typed notes with folders and tags'),
  ('notes', 'Notes', 'Write and draw with your finger'),
  ('litclock', 'Literary Clock', 'The time, told by a line from a book'),
  ('wordclock', 'Word Clock', 'The time in words')]),
 ('For readers', None, [
  ('buddyread', 'Buddy Read', 'One book, two readers. Notes stay sealed until you get there'),
  ('bookclub', 'Book Club Kit', 'The next meeting, whose pick it is, and questions to ask'),
  ('whoswho', "Who's Who", 'The people in your book and their family tree'),
  ('storymap', 'Story Map', "Draw a book's world and pin what happened where"),
  ('readaloud', 'Read-Aloud', 'Where you stopped, who listened, and the voices you gave'),
  ('lendinglibrary', 'Lending Library', 'Books you have lent, with polite reminders'),
  ('littlelibraries', 'Little Libraries', 'The free book boxes near you'),
  ('bookplate', 'Bookplate Maker', 'Design an Ex Libris label and print a sheet'),
  ('translationbench', 'Translation Bench', 'The original on top, yours underneath')]),
 ('Draw and make', None, [
  ('comicmaker', 'Comic Maker', 'A four-panel comic, or a zine that folds from one sheet'),
  ('sketchprompts', 'Sketch Prompts', 'An idea, an object or a pose, with a timer'),
  ('flipbook', 'Flipbook', 'Draw frames, flip them, print and staple them'),
  ('mandala', 'Mandala', 'Every stroke repeats around the circle'),
  ('patterntile', 'Pattern Tile', 'One square, repeated as wallpaper or cloth'),
  ('blockprint', 'Block Print', 'White on black, printed mirrored and ready to carve'),
  ('lightstudy', 'Light Study', 'Move the light and watch the shadows'),
  ('perspective', 'Perspective Grid', 'Slide the vanishing points and sketch on top'),
  ('lettering', 'Lettering Practice', 'Trace alphabets in several hands'),
  ('foldit', 'Fold It', 'Origami, one fold on each screen'),
  ('patternreader', 'Pattern Reader', 'Knitting and crochet, one row at a time'),
  ('stitchchart', 'Stitch Chart', 'Draw a cross-stitch chart, then follow it'),
  ('quiltplanner', 'Quilt Planner', 'Arrange blocks and see how much fabric to buy'),
  ('songbook', 'Songbook', 'Words and chords (<code>.cho</code> files) in any key'),
  ('wordmagnets', 'Word Magnets', 'Push word tiles around to make a poem')]),
 ('Home and life', None, [
  ('plantdiary', 'Plant Diary', 'Each plant has a portrait that droops when it is thirsty'),
  ('pantry', 'Pantry', 'What is in the house, what to use up, what to buy'),
  ('housemanual', 'House Manual', 'The Wi-Fi as a code to scan, the bins, the heating'),
  ('guestbook', 'Guest Book', 'Visitors draw, sign and leave a line'),
  ('letterdesk', 'Letter Desk', 'Seal a letter until a day you choose'),
  ('worrybox', 'Worry Box', 'Put a worry away at night; it opens in the morning'),
  ('dreamlog', 'Dream Log', 'Written half asleep, and what keeps coming back'),
  ('fieldnotes', 'Field Notes', 'A nature journal that knows when things return'),
  ('cloudspotter', 'Cloud Spotter', 'Match the sky and see the weather it often brings'),
  ('museumnotes', 'Museum Notes', 'A quick sketch, and why you stopped'),
  ('sourdough', 'Sourdough', 'Feedings, bakes, and what to change next time'),
  ('teacupboard', 'Tea Cupboard', 'Steeping times, and what is running low'),
  ('mendingbasket', 'Mending Basket', 'What is broken and the part it needs'),
  ('knotbook', 'Knot Book', 'Useful knots, one step on each screen'),
  ('phrasebook', 'Pocket Phrasebook', '53 phrases in five languages, shown big')]),
 ('Stories, a little each day', 'You can always skip ahead if you would rather not wait.', [
  ('draculadays', 'Dracula As It Happens', 'The whole novel, each letter on its own date'),
  ('frankpost', 'Frankenstein by Post', 'The whole novel in 56 letters'),
  ('inheritance', 'The Inheritance', 'A house, twelve keys, one room a day'),
  ('marginghost', 'Margin Ghost', 'Somebody long gone writes in the margins. Write back'),
  ('correspondence', 'The Correspondence', 'Letters with a lighthouse keeper; your answers decide the end'),
  ('expeditionlog', 'Expedition Log', 'Four people and a dog over the ice')]),
 ('Bedtime and mysteries', None, [
  ('nightlibrary', 'Night Library', 'Opens at eight and lends one short tale a night'),
  ('nightradio', 'Night Radio', 'Sea weather, late callers and a serial'),
  ('whichdoor', 'Which Door', 'A house of 35 rooms with 14 ways out'),
  ('bookoracle', 'Book Oracle', 'Ask a question; an old novel answers'),
  ('casefiles', 'Case Files', 'Solve it from the documents, alone or as two detectives'),
  ('missingperson', 'Missing Person', 'Search an archive, follow the names, find Ida')]),
 ('With friends', 'These go over Wi-Fi, through a small mailbox that one of you runs for free on Cloudflare: see [`mailbox`](mailbox). Without one, Time Capsule Post still works for letters to yourself.', [
  ('penpal', 'Pen Pal', 'Letters that take a day, a week or a fortnight'),
  ('bottle', 'Message in a Bottle', 'Throw one in the sea and see what washes up'),
  ('timecapsule', 'Time Capsule Post', 'Write to someone, and choose the day it opens')])]
NOTE = ("**Good to know.** The phrasebook was not checked by native speakers: don't rely on it alone for an allergy. Knot Book is not for climbing or lifting people; its knots, and the folds in Fold It, "
        "were checked by geometry and reasoning, not against a book. Cloud Spotter, Tea Cupboard and Sourdough give general guidance.")


def icons():
    """the app's own icon with clear corners and a fine rim, so it stands on a light page and on a dark one"""
    os.makedirs(f'{R}/docs/icons', exist_ok=True); n = 384
    for d in glob.glob(f'{R}/src/*/icon.png'):
        g = Image.open(d).convert('L').resize((n, n), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3)); g = np.clip((np.asarray(g).astype(float)-128)*6+128, 0, 255)/255
        m = Image.new('L', (n, n), 0); ImageDraw.Draw(m).rounded_rectangle((4, 4, n-5, n-5), 78, 255); rim = Image.new('L', (n, n), 0); ImageDraw.Draw(rim).rounded_rectangle((4, 4, n-5, n-5), 78, None, 255, 10)
        a, b = np.array((33, 31, 38.)), np.array((255, 252, 244.)); r = np.asarray(rim)[..., None]/255; c = a+(b-a)*g[..., None]; q = np.asarray(m) > 0; e = np.asarray(Image.fromarray((q*255).astype('u1')).filter(ImageFilter.MinFilter(21))) > 0
        c = np.where(e[..., None], c, a); c = c*(1-r)+np.array((128, 122, 138.))*r
        Image.fromarray(np.dstack([c, np.asarray(m)]).astype('u1'), 'RGBA').resize((128, 128), Image.LANCZOS).quantize(48, method=Image.Quantize.FASTOCTREE).save(f'{R}/docs/icons/{d.split(os.sep)[-2]}.png', optimize=True)


def cards(l):
    o = ['<table>']
    for i in range(0, len(l), 3):
        o.append('<tr>')
        for a, n, t in l[i:i+3]: o.append(f'<td width="33%" valign="top"><img src="docs/icons/{a}.png" width="52" align="left" alt=""><b>{n}</b><br><sub>{t}</sub></td>')
        o += ['<td width="33%"></td>']*(3-len(l[i:i+3])); o.append('</tr>')
    return '\n'.join(o+['</table>'])


if __name__ == '__main__':
    icons(); have = {d.split(os.sep)[-2] for d in glob.glob(f'{R}/src/*/manifest.json')}; mine = [a for _, _, l in G for a, _, _ in l]; assert sorted(mine) == sorted(have), have ^ set(mine)
    t = f'## The apps\n\n{len(mine)} apps. All but Wikipedia, Calendar sync and the three under "With friends" work without Wi-Fi.\n\n' + '\n\n'.join(f'### {h}\n\n' + (s+'\n\n' if s else '') + cards(l) for h, s, l in G) + f'\n\n{NOTE}\n\n'
    p = f'{R}/README.md'; s = open(p).read(); a = s.index('## The apps'); b = s.index('### Fill My Library'); open(p, 'w').write(s[:a]+t+s[b:]); print(len(mine), 'apps')
