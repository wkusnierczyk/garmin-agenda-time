# Changelog

A `v*` tag is a code release of the repository. Each edition's version is its own manifest's, and
every release carries both editions' bundles, so an edition that did not change keeps its version. A
version reaches its wearers when its bundle is uploaded to the Connect IQ store. Release headings
read `## X.Y.Z -- YYYY-MM-DD`, which `tools/release-notes.py` parses.

## Unreleased

- The project: two editions, Lite and Premium, from one source tree, for every AMOLED watch on
  Connect IQ 5 or newer.
- The face: the time, the timeline with its event bars, and the info box, in the horizontal, the
  vertical and the gauge layout (the day around the bezel, fixed or rotating), with the simulator's always-on scene as a placeholder.
- The development build, with an example day in place of a calendar.
- Settings on the phone and on the watch, in every edition, and an About page.
