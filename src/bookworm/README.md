# Bookworm 2

A rebuild of omer-faruq's Bookworm 1.1.0 (see LICENSE and NOTICE in the repo): a room, crumbs, wishes, hats, new pictures. 2.2: src/extras.lua has the keepsakes, postcards and visits, kept in extras.txt; their pictures are drawn from lines, with no files. My year is saved as AppFiles/bookworm/My YEAR in books.html, whose button makes a PNG.

Pictures: art.py + pack.py make data/pic*.txt (packed into the app since 2.3) and src/atlas.lua. Test: python3 test_bookworm.py ART_DIR SHOT_DIR. Pack: xtpack.py.
