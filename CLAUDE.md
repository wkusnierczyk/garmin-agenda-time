# Agenda Time

A Garmin Connect IQ watch face for glancing at the day's schedule: the time, a timeline of the day's
events, and the details of the current or next event. This file holds only what is specific to this
face. How a face is built, tested, released and tracked is the garmin-playbook's
(`~/dev/garmin/playbook`, `wkusnierczyk/garmin-playbook`): follow it, do not reinvent it.

## State

In development on `dev-0.1.0` (scope `release:0.1.0`, milestone `Lite 0.1.0`; board "Agenda Time",
project #57; umbrella `wkusnierczyk/garmin-watch-faces#60`). `design/DESIGN.md` is the design
specification, authoritative for every value; `design/demo/simulator.html` is the interactive
simulator, the behavioural reference where the spec is silent.

## Open decisions

The owner's open questions are listed in issue #6, each with what the build does meanwhile. Do not
treat a provisional answer as settled.

- **Display type**: AMOLED only for now (`docs/devices.md`); MIP is #11.
- **Reference watch**: the epix Pro (Gen 2) 47 mm, `epix2pro47mm`, the `Makefile`'s `DEVICE`.
- **Layouts**: horizontal, vertical and gauge (`design/DESIGN.md` §15, whose values are proposals). Radial (`design/DESIGN.md` §14) is a draft: do not build it
  until the owner settles it (#12).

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
