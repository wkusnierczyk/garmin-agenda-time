# Agenda Time

A Garmin Connect IQ watch face for glancing at the day's schedule: the time, a timeline of the day's
events, and the details of the event in progress or the next one. Two layouts share the same elements:
horizontal, with the timeline running left to right under the time, and vertical, with the timeline
climbing beside it.

Status: in development; not in the Connect IQ store yet.

## Build

```sh
make build      # AgendaTime.prg, Lite, for the epix Pro (Gen 2) 47 mm
make sideload   # build for the watch connected by USB and copy it over
make help       # every target and variable
```

What these need is in [Development](docs/development.md).

## More

- [Devices](docs/devices.md): every supported watch, by screen, and why the others are left out.
- [Development](docs/development.md): build, sideload, test, the two editions and the layout.
- [Design](design/DESIGN.md), the spec, and its
  [interactive simulator](design/demo/simulator.html), the behavioral reference (open it in a
  browser).
- [Changelog](CHANGELOG.md).
