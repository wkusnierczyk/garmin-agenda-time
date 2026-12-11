# Fonts

The time and the events are drawn in **Ubuntu** and the hour labels in **Ubuntu Mono**, the design's
typefaces, converted to bitmap fonts, since a watch face cannot draw a TTF.

## Source and licence

`fonts/` holds [Google Fonts'](https://github.com/google/fonts/tree/main/ufl) files, unchanged, at the
commits the `Makefile` pins; `make font-sources` downloads them again and holds them to their SHA-256.

They are copyright 2011 Canonical Ltd and licensed under the **Ubuntu Font Licence 1.0**, whose text is
beside them, [`fonts/UFL.txt`](../fonts/UFL.txt). The licence counts a change of format as a
modification, keeps a modified version under the same licence, and asks for a name that keeps the
original's and adds the new work's (its condition 2c). So every bitmap font here is named **Ubuntu
derivative Agenda Time** (or Ubuntu Mono derivative Agenda Time) and is under the Ubuntu Font Licence.

## Sizes

The design sizes its text to fit boxes, so a size is worked out for every screen rather than scaled
from one reference ([`design/DESIGN.md`](../design/DESIGN.md), sections 4.2, 5.3, 6.2 and 8.3).
`tools/make-fonts.py` repeats the design's rules and makes each font at its screen's size, in pixels
to the em:

<!-- sizes: start -->
| Text | Typeface | 320 x 360 | 448 x 486 | 360 x 360 | 390 x 390 | 416 x 416 | 454 x 454 | 466 x 466 |
|:--|:--|--:|--:|--:|--:|--:|--:|--:|
| Hours, horizontal | Ubuntu Bold | 51 | 69 | 51 | 56 | 59 | 65 | 66 |
| Hours, vertical | Ubuntu Bold | 57 | 80 | 46 | 51 | 55 | 59 | 61 |
| Hours, gauge | Ubuntu Bold | 43 | 60 | 48 | 52 | 55 | 60 | 62 |
| Hours, vertical, 12-hour | Ubuntu Bold | 45 | 64 | 37 | 41 | 43 | 46 | 48 |
| Minutes, horizontal | Ubuntu Regular | 51 | 69 | 51 | 56 | 59 | 65 | 66 |
| Minutes, vertical | Ubuntu Regular | 57 | 80 | 46 | 51 | 55 | 59 | 61 |
| Minutes, gauge | Ubuntu Regular | 43 | 60 | 48 | 52 | 55 | 60 | 62 |
| Minutes, vertical, 12-hour | Ubuntu Regular | 45 | 64 | 37 | 41 | 43 | 46 | 48 |
| AM and PM, horizontal | Ubuntu Regular | 17 | 23 | 17 | 19 | 20 | 22 | 22 |
| AM and PM, vertical | Ubuntu Regular | 15 | 22 | 13 | 14 | 15 | 16 | 16 |
| AM and PM, gauge | Ubuntu Regular | 15 | 20 | 16 | 18 | 19 | 20 | 21 |
| Event title, horizontal | Ubuntu Medium | 22 | 29 | 21 | 23 | 25 | 27 | 28 |
| Event title, vertical | Ubuntu Medium | 18 | 24 | 17 | 18 | 20 | 21 | 22 |
| Event title, gauge | Ubuntu Medium | 15 | 21 | 17 | 18 | 20 | 21 | 22 |
| Event description and times, horizontal | Ubuntu Regular | 17 | 23 | 17 | 18 | 19 | 21 | 22 |
| Event description and times, vertical | Ubuntu Regular | 14 | 18 | 13 | 14 | 15 | 17 | 17 |
| Event description and times, gauge | Ubuntu Regular | 12 | 16 | 13 | 14 | 15 | 17 | 17 |
| Hour labels | UbuntuMono Regular | 8 | 12 | 10 | 10 | 11 | 12 | 12 |
| Hour labels, gauge | UbuntuMono Regular | 14 | 20 | 16 | 17 | 18 | 20 | 21 |
| Always-on time, horizontal | Ubuntu Light, outlined | 51 | 69 | 51 | 56 | 59 | 65 | 66 |
| Always-on time, vertical | Ubuntu Light, outlined | 57 | 80 | 46 | 51 | 55 | 59 | 61 |
| Always-on time, gauge | Ubuntu Light, outlined | 43 | 60 | 48 | 52 | 55 | 60 | 62 |
| Always-on time, vertical, 12-hour | Ubuntu Light, outlined | 45 | 64 | 37 | 41 | 43 | 46 | 48 |
| Always-on AM and PM, horizontal | Ubuntu Light, outlined | 17 | 23 | 17 | 19 | 20 | 22 | 22 |
| Always-on AM and PM, vertical | Ubuntu Light, outlined | 15 | 22 | 13 | 14 | 15 | 16 | 16 |
| Always-on AM and PM, gauge | Ubuntu Light, outlined | 15 | 20 | 16 | 18 | 19 | 20 | 21 |
<!-- sizes: end -->

The always-on time is an outline 1.2 pixels wide on every screen.

## Characters

An event's title and description can hold Latin (every European language's), Greek and Cyrillic
letters, and common punctuation. Symbols outside those, emoji among them, are left out of the text; a
text in another script is drawn in the watch's own font, if the watch has one for it: that depends on its
language and region, and a watch without one shows a mark in place of each character.

## Regenerating

```sh
make fonts         # the bitmaps, the hashes and the table above
make check-fonts   # that they all agree; no SDK and no font tools needed
```

`make fonts` needs [`ttf2bmp`](https://github.com/wkusnierczyk/ttf2bmp) 0.3.0 or newer on `PATH`; its
releases carry a binary. The family's `garmin-font-scaler` is not used: it derives every screen's sizes
from one reference by a single factor, and these do not follow one.
