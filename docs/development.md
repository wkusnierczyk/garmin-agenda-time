# Development

macOS and Linux. The Connect IQ SDK comes from Garmin's SDK manager; the `Makefile` reads the one
selected there, or takes `SDK_BIN=/path/to/sdk/bin`. Clone with [Git LFS](https://git-lfs.com)
installed: the images and typefaces are LFS objects, and a clone without it builds a face with a
broken icon and no text.

```sh
make help                        # every target and variable
make build                       # AgendaTimeDev.prg, for the epix Pro (Gen 2) 47 mm
make build EDITION=lite DEVICE=venux1
make run                         # build and load into the simulator
make test                        # the unit tests, in the simulator; one EDITION at a time
make sideload                    # build for the watch connected by USB and copy it over
make export EDITION=premium      # the store bundle, export/AgendaTimePremium-<version>.iq
make check                       # every consistency check that needs no SDK
```

Every build is signed. `DEV_KEY` defaults to `../garmin-keys/developer_key`, beside the checkout; the
SDK's documentation says how to make one. The key never enters the repository.

## Editions

One source tree builds three apps, each with its own manifest, application id and name.

| | Development | Lite | Premium |
|:--|:--|:--|:--|
| Jungles | `monkey.jungle;dev.jungle` | `monkey.jungle;lite.jungle` | `monkey.jungle;premium.jungle` |
| Manifest | `manifest-dev.xml` | `manifest.xml` | `manifest-premium.xml` |
| Adds | `demo/`, `dev/`, `premium/source` | | `premium/source`, `premium/resources-base` |

The development build is `make`'s default and is never published. Without a calendar address it shows the
design simulator's example day, every day, so that the face can be worn and looked at.

`monkey.jungle` holds what they share and names no manifest, so it does not build alone. Code asks
`Edition.isPremium()`. `make check-manifests` holds the manifests to their pinned ids and to each
other, and `make check-lite` proves that Lite's release build does not depend on any Premium-only
file.

## Captures

`graphics.jungle`, between `monkey.jungle` and the edition's, builds the face on a frozen moment:
`source/Now.mc` is the one place the face reads the clock, the power mode and the events, and
`capture/Now.mc` takes its place, with the moment in `capture/Frame.mc`.

## CI

`.github/workflows/build.yml` runs on every pull request and on pushes to `main` and the release
branches: the consistency checks; every edition built for one product per screen, the capture build,
`make check-lite` and both store bundles; and each edition's unit tests on a round and a rectangular
watch. The builds and tests run in a private container image, whose package settings have to grant this
repository read access, once.

## Layout

| Path | What it is |
|:--|:--|
| `design/` | the spec and its interactive simulator |
| `source/` | the face; the arithmetic in `source/utils/`, its tests in `source/tests/` |
| `premium/` | what only Premium has |
| `feed/` | the calendar feed's script, which runs in the wearer's Google account |
| `demo/`, `capture/` | the example day, and the frozen clock captures are built with |
| `fonts/`, `resources-*/` | the typefaces, and the bitmap fonts for each screen |
| `resources/` | strings, properties and drawables |
| `tools/` | the checks and generators `make` runs |
