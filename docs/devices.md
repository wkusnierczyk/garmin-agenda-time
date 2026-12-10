# Devices

Every AMOLED watch on Connect IQ 5 or newer: 54 products, round and rectangular.

| Screen | Shape | Products | Watches |
|:--|:--|--:|:--|
| 320 x 360 | rectangle | 2 | Venu Sq 2; Venu Sq 2 Music |
| 448 x 486 | rectangle | 1 | Venu X1 |
| 360 x 360 | round | 2 | Forerunner 265s; Venu 2S |
| 390 x 390 | round | 19 | Approach S50; Approach S70 42mm; Descent G2; Descent Mk3 43mm / Mk3i 43mm; epix Pro (Gen 2) 42mm; Forerunner 165; Forerunner 165 Music; Forerunner 170; Forerunner 170 Music; Forerunner 570 42mm; Forerunner 70; Instinct 3 AMOLED 45mm; Instinct Crossover AMOLED; MARQ (Gen 2) Athlete / Adventurer / Captain / Golfer / Carbon Edition / Commander - Carbon Edition; MARQ (Gen 2) Aviator; Venu 3S; Venu 4 41mm; vívoactive 5; vívoactive 6 |
| 416 x 416 | round | 13 | Approach S72 43mm; D2 Air X10; D2 Mach 1; epix (Gen 2) / quatix 7 Sapphire; epix Pro (Gen 2) 47mm / quatix 7 Pro; Forerunner 265; fēnix 8 43mm; fēnix 9 43mm; fēnix 9 Pro 43mm; fēnix E; Instinct 3 AMOLED 50mm; Venu 2; Venu 2 Plus |
| 454 x 454 | round | 16 | Approach S70 47mm; Approach S72 47mm; D2 Mach 2; D2 Mach 2 Pro; Descent Mk3i 51mm; epix Pro (Gen 2) 51mm / D2 Mach 1 Pro / tactix 7 – AMOLED Edition; Forerunner 570 47mm; Forerunner 965; Forerunner 970; fēnix 8 47mm / 51mm / tactix 8 47mm / 51mm / quatix 8 47mm / 51mm; fēnix 8 Pro 47mm / 51mm / MicroLED / quatix 8 Pro 47mm / 51mm; fēnix 9 47mm / 51mm; fēnix 9 Pro 47mm; MARQ (Gen 3) Athlete / Adventurer / Aviator / Commander / Golfer / Diver; Venu 3; Venu 4 45mm / D2 Air X15 |
| 466 x 466 | round | 1 | fēnix 9 Pro 51mm |

## Why these

- **AMOLED first.** The design's dimmed elapsed part, the upcoming event's fade and the 0.7 % line
  were tuned on AMOLED ([`design/DESIGN.md`](../design/DESIGN.md), sections 5 to 7). The spec gives a
  rule for the 64-color MIP screens, but whether the face works there is not settled
  ([#11](https://github.com/wkusnierczyk/garmin-agenda-time/issues/11)), so none is listed.
- **Round and rectangular both.** Every size is a share of the screen's shorter side, and the text
  keeps inside the bezel on a round screen and inside a margin on a rectangular one (section 2).
- **Connect IQ 5 or newer**, the lowest version among the products above, is the manifests'
  `minApiLevel`. It leaves out the first AMOLED watches (Venu, Venu Mercedes-Benz Collection, D2 Air).

## Changing the list

Edit `manifest.xml`, copy the change to `manifest-premium.xml` and `manifest-dev.xml` (`make check-manifests`), and download
the new products' definitions in the SDK manager. A screen not in the table needs its fonts: add it to
`SCREENS` in `tools/make-fonts.py` and run `make fonts`.
