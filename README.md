# Agenda Time

A Garmin Connect IQ watch face for glancing at the day's schedule: the time, a timeline of the day's
events coloured by type or importance, and the title, description and timing of the event in progress
or the next one.

**Status:** design complete for the horizontal and vertical layouts, radial layout in design. No watch
code yet.

## Design

- [`design/DESIGN.md`](design/DESIGN.md): the specification. Every value of the face is recorded
  there.
- [`design/demo/simulator.html`](design/demo/simulator.html): an interactive simulator. Download it and
  open it in a browser to scrub through an example day, switch layouts and devices, and preview
  always-on mode.

## Layouts

| Layout | Arrangement |
|:--|:--|
| Horizontal (default) | time on top, the day running left to right, event details below |
| Vertical | event details at the bottom; above them the time and the day running bottom to top |
| Radial (draft) | the time and event details in the centre, the day around the edge on a dial |
