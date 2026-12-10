# Agenda Time

A Garmin Connect IQ watch face for glancing at the day's schedule: the time, a timeline of the day's
events, and the details of the current or next event. This file holds only what is specific to this
face. How a face is built, tested, released and tracked is the garmin-playbook's
(`~/dev/garmin/playbook`, `wkusnierczyk/garmin-playbook`): follow it, do not reinvent it.

## State

Design only. No Monkey C yet. The repository holds:

| Path | Contents |
|:--|:--|
| `design/DESIGN.md` | the design specification: authoritative for every value |
| `design/demo/simulator.html` | the interactive simulator: the behavioural reference where the spec is silent |

## Starting the build

Run the playbook's `new-face.md` from step 0, reading each reference file when its step comes up.
Copy from Matrix Time as `copy-kit.md` lists, not from `garmin-time-template`.

Settle these with the owner before step 1; the design does not answer them:

1. **The idea's issue and milestone** in `garmin-watch-faces`.
2. **Display-type policy** (`reference/devices.md`). The owner targets AMOLED first and includes MIP only
   where the face actually works on it. The simulator has MIP presets (64-colour snap), but the dimmed
   elapsed part, the upcoming-event fade and the 0.7 % line were tuned on AMOLED: check them on MIP
   before listing MIP products.
3. **The owner's watch**, for the default `DEVICE` and the font reference resolution.
4. **Editions**: which settings (`design/DESIGN.md` §10) are Premium. Lay out both editions from the
   first commit (`reference/editions.md`).
5. **Fonts**: the face uses Ubuntu (time, info box) and Ubuntu Mono (hour labels). Both are under the
   **Ubuntu Font Licence 1.0**, not the OFL; in `google/fonts` they sit under `ufl/`, not `ofl/`, so the
   playbook's font pipeline and credit wording (`reference/fonts.md`) need checking against that
   licence. Ask whether to keep Ubuntu or switch to an OFL face; the hour-label font is an open
   question anyway (§11).
6. **Calendar data source** (§11): the build's first real decision, since it shapes the architecture.
   A watch face cannot read the phone's calendar; the calendar complication gives only the next
   event's start. Options: a background web request to a calendar feed (an Apps Script proxy
   returning today's and tomorrow's events as compact JSON, within the background exit-data limit,
   at most every 5 minutes), or a companion phone app on the Mobile SDK. Read
   `reference/storage.md` (*The background service*) before choosing.
7. **Layouts to ship**: horizontal and vertical are final. Radial (§14) is a draft: do not build it
   until the owner settles it.

## Face-specific rules

- **Every size is a proportion of the screen**, never pixels (`design/DESIGN.md` §2, and
  `reference/devices.md`, *Designs in proportions of the screen*). Pixel values in the spec are at the
  454 px reference and scale by `min(width, height) / 454`.
- **The time never jitters**: fixed digit cells, as wide as the widest digit in each weight, and the
  time placed by its real width, never blank-padded (§4.1).
- **Text sized to fit a box** (the time in §4.2 and §8.3, the info box in §6.2) means one size per
  resolution, not per frame: compute the sizes once per device and generate the bitmap fonts at those
  sizes, or use vector fonts where the product list allows (`reference/fonts.md`, *Vector fonts* and
  *Bitmap fonts in place of a vector font*: the measures differ from the browser's).
- **Pure arithmetic in `source/utils/`** with tests from the start: the bezel half-width, the shared
  edge (§3.2), the rolling window and the time-to-position mapping, lane assignment (§5.4), the event in
  progress and the next event (§9.2, §9.3), the upcoming fade (§6.4), the info box's row sizes (§6.2),
  the duration text (§6.1).
- **Always-on** is a placeholder (§9.4): design it with the owner, then run the burn-in simulation
  (`reference/defects.md`) before release.
- **Keep the spec and the simulator in step.** A design change goes into `design/DESIGN.md` (bump the
  version, add the decision to §12) and into the simulator in the same change. Show the simulator to
  the owner as the playbook's mocks are shown (`reference/mocks.md`).
