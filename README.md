# Agenda Time

A Garmin Connect IQ watch face for glancing at the day's schedule: the time, a timeline of the day's
events, and the details of the event in progress or the next one. Three layouts share the same elements:
horizontal, with the timeline running left to right under the time; vertical, with the timeline
climbing beside it; and gauge, with the day around the bezel, either fixed, a hand moving through it,
or rotating, with now held at 12.

Status: in development; not in the Connect IQ store yet.

## Build

```sh
make build                     # the development build, with an example day, for the epix Pro (Gen 2) 47 mm
make build EDITION=lite        # AgendaTime.prg, Lite
make sideload                  # build for the watch connected by USB and copy it over
make help                      # every target and variable
```

What these need is in [Development](docs/development.md).

## More

- [Devices](docs/devices.md): every supported watch, by screen, and why the others are left out.
- [Your calendar on the watch](docs/calendar.md): how the face gets your events.
- [Settings](docs/settings.md): what can be changed, on the phone and on the watch.
- [Fonts](docs/fonts.md): the typefaces, their licence and the sizes on every screen.
- [Development](docs/development.md): build, sideload, test, the two editions and the layout.
- [Design](design/DESIGN.md), the spec, and its
  [interactive simulator](design/demo/simulator.html), the behavioral reference (open it in a
  browser).
- [Changelog](CHANGELOG.md).
