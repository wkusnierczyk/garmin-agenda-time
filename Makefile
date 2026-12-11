# Agenda Time's build, adapted from Heartrate Time's and Matrix Time's. make help lists the
# targets and the variables.
#
# CIQ_HOME and SDK_BIN are macOS defaults read from the SDK manager's own pointer, so they
# follow whichever SDK is selected there and no version is written down here; on Linux (CI), or
# for a pinned SDK, pass SDK_BIN=/path/to/sdk/bin.
## The SDK manager's directory: SDK_BIN's default, and the devices sideload knows
CIQ_HOME ?= $(HOME)/Library/Application Support/Garmin/ConnectIQ
# Trailing slashes are stripped in the shell: make's own text functions split on whitespace,
# which the macOS path contains.
## The Connect IQ SDK's bin directory, for every target that runs the SDK locally
SDK_BIN  ?= $(shell sed -e 's:/*$$::' "$(CIQ_HOME)/current-sdk.cfg" 2>/dev/null)/bin
# Beside the main checkout, resolved through git's common directory, which is the main
# checkout's .git from any worktree, where a plain ../ would point inside the repository.
MAIN_CHECKOUT := $(shell d=$$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) && dirname "$$d")
## The developer key every local build signs with
DEV_KEY  ?= $(if $(MAIN_CHECKOUT),$(MAIN_CHECKOUT),.)/../garmin-keys/developer_key
## The product to build for, one of the manifest's
DEVICE   ?= epix2pro47mm

# Which edition. It picks the jungle, the manifest (and so the application id) and the output
# name, so they never overwrite each other. The development build, with the example day, is the
# default, so a slip never builds a store edition. From the command line only: an EDITION exported in the shell would otherwise
# silently build another app.
## dev, the development build, lite, the free edition, or premium, the paid one
EDITION ?= dev
ifneq ($(findstring environment,$(origin EDITION)),)
  override EDITION := dev
endif
ifeq ($(EDITION),lite)
  MANIFEST := manifest.xml
  APP := AgendaTime
else ifeq ($(EDITION),premium)
  MANIFEST := manifest-premium.xml
  APP := AgendaTimePremium
else ifeq ($(EDITION),dev)
  MANIFEST := manifest-dev.xml
  APP := AgendaTimeDev
else
  $(error EDITION must be lite, premium or dev, not "$(EDITION)")
endif
# The edition's jungle comes last, always: it appends its exclusions (monkey.jungle).
JUNGLES := monkey.jungle;$(EDITION).jungle
OUTPUT  := $(APP).prg
## 1 builds a release .prg, as export does: no debug information, comparable byte for byte
RELEASE ?=
# Held in a variable so that make -n does not run the sub-make.
SUBMAKE := $(MAKE)

# The edition's version, read from its manifest, the one record of it: MAJOR.MINOR.PATCH from
# exactly one <iq:application> tag, or nothing, which every build refuses.
override APP_VERSION = $(shell tr '\n\r\t' '   ' < "$(MANIFEST)" \
  | grep -oE '<iq:application[[:space:]][^>]*>' \
  | awk '{ tag = $$0 } END { if (NR == 1) print tag }' \
  | sed -nE 's/.*[[:space:]]version="((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))".*/\1/p')
## The directory export writes the bundle to
EXPORT_DIR ?= export
EXPORT = $(EXPORT_DIR)/$(APP)-$(APP_VERSION).iq
# monkeyc names the .prg files inside a bundle after the bundle, so it is built as <app>.iq
# here and renamed after.
EXPORT_STAGE = $(EXPORT_DIR)/.stage/$(APP)
# The About page shows the version installed on the watch and the commit it was built from, and
# an app can read neither for itself. So every build first writes both into a string resource,
# which the edition's jungle puts after the fallbacks in resources/strings. The commit, not the
# day, so that a build is a function of its commit: the first seven hex digits of HEAD, with
# -dirty after it when the tree differs. safe.directory because CI's container jobs run as
# another user than the checkout's owner.
#
# APP_COMMIT can be given on the command line, so recipes read it from the environment and check
# its shape with case, which matches the whole value. The stamp is written beside its place and
# renamed into it, so that parallel recipes never compile a half-written one.
STAMP := $(EDITION)/resources-stamp/strings/stamp.xml
GIT := git -c safe.directory="$(CURDIR)"
APP_COMMIT := $(shell commit=$$($(GIT) rev-parse HEAD 2>/dev/null | cut -c1-7); \
  test -z "$$commit" || { test -z "$$($(GIT) status --porcelain 2>/dev/null)" && echo "$$commit" || \
  echo "$$commit-dirty"; })
export APP_COMMIT
# Spelt out: a range such as [a-f] matches capitals too in some locales, macOS's among them.
HEXDIGIT := [0123456789abcdef]
HEX := $(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)
define stamp
@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(MANIFEST)."; exit 1; }
@test -n "$$APP_COMMIT" || { echo "No git commit to stamp into the About page: build from a git checkout."; exit 1; }
@case "$$APP_COMMIT" in $(HEX) | $(HEX)-dirty) ;; *) \
  echo "APP_COMMIT must be seven hex digits, with -dirty or not, not \"$$APP_COMMIT\"."; exit 1 ;; esac
@mkdir -p $(dir $(STAMP)) && printf '%s\n' \
  '<!-- Written by make before every build; see STAMP in the Makefile. -->' \
  '<resources>' \
  '    <string id="AppVersion">$(APP_VERSION)</string>' \
  "    <string id=\"AppCommit\">$$APP_COMMIT</string>" \
  '</resources>' > $(STAMP).$$$$ && mv -f $(STAMP).$$$$ $(STAMP)
endef

MONKEYC   = "$(SDK_BIN)/monkeyc"
MONKEYDO  = "$(SDK_BIN)/monkeydo"
CONNECTIQ = "$(SDK_BIN)/connectiq"

# Checked in the recipes, not at parse time, so clean, check and help work without an SDK.
define require_sdk
@test -x "$(SDK_BIN)/monkeyc" || { \
  echo "Connect IQ SDK not found at \"$(SDK_BIN)\"."; \
  echo "Open the SDK manager and select an SDK, or override:"; \
  echo "  make $@ SDK_BIN=/path/to/sdk/bin"; \
  exit 1; }
endef

define require_key
@test -f "$(DEV_KEY)" || { \
  echo "No developer key at \"$(DEV_KEY)\"."; \
  echo "Pass its path:  make $@ DEV_KEY=/path/to/developer_key"; \
  exit 1; }
endef

# -w: warn, -y: private key, -d: device, -f: jungle files, -o: output. export packages every
# product in the manifest (-e, no -d) and strips debug information (-r).
BUILD_FLAGS  := -w -y "$(DEV_KEY)" -d $(DEVICE) -f "$(JUNGLES)" $(if $(RELEASE),-r,)
TEST_FLAGS   := -w -y "$(DEV_KEY)" -d $(DEVICE) -f "$(JUNGLES)" --unit-test
EXPORT_FLAGS := -e -r -w -y "$(DEV_KEY)" -f "$(JUNGLES)"

.PHONY: all build sim run test sideload export fonts font-sources check-fonts check-settings \
        check check-manifests check-lite test-sideload test-feed \
        clean help check-help

## The default: build [DEVICE EDITION DEV_KEY]
all: build

## Build the .prg for DEVICE and EDITION [DEVICE EDITION DEV_KEY RELEASE]
build:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Building $(EDITION) for $(DEVICE)..."
	@$(MONKEYC) $(BUILD_FLAGS) -o $(OUTPUT)
	@echo "Build complete: $(OUTPUT)"

# The simulator is shared with other sessions: one that answers is used, whoever started it;
# one is started only when none answers; none is ever stopped here (tools/sim.sh).
## Start the simulator unless one answers on ports 1234 to 1238
sim:
	$(require_sdk)
	@tools/sim.sh start $(CONNECTIQ)

## Build and load into the simulator (stays attached; Ctrl-C to stop) [DEVICE EDITION DEV_KEY]
run: build sim
	@$(MONKEYDO) $(OUTPUT) $(DEVICE)

# monkeydo exits 1 whether the suite passes or fails, so its status carries nothing: the summary
# line in the first column, "PASSED (passed=N, ...)", is the signal. The output is streamed
# through tee, so a slow run shows where it is. One edition at a time: there is one simulator.
## Run the (:test) functions in the simulator [DEVICE EDITION DEV_KEY]
test:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Running the $(EDITION) unit tests on $(DEVICE)..."
	@mkdir -p gen
	@$(MONKEYC) $(TEST_FLAGS) -o test_build.prg
	@$(SUBMAKE) --no-print-directory sim
	@$(MONKEYDO) test_build.prg $(DEVICE) -t 2>&1 | tee gen/test.log; \
	  grep -qE '^PASSED \(' gen/test.log || { echo "Unit tests did not report PASSED."; exit 1; }

# make sideload does not give up on a watch that is slow to show up: one just plugged in or
# restarted can take tens of seconds to offer MTP, and the first access can fail.
## Seconds sideload waits for a watch to appear
WAIT    ?= 300
## Seconds between sideload's looks for a watch
EVERY   ?= 5
## Attempts at detecting the watch, and at installing
TRIES   ?= 6
## Seconds before the second attempt, doubled each time
BACKOFF ?= 5

# The device is read off the watch rather than assumed: a .prg built for another product
# installs without complaint and fails once the watch runs it. An explicit DEVICE must be the
# watch identified, or, if the watch answers but cannot be identified, is built for as asked.
## Build for the connected watch, or for DEVICE if it cannot be identified, and copy it over USB, retrying with backoff (MTP; brew install libmtp) [DEVICE EDITION DEV_KEY WAIT EVERY TRIES BACKOFF CIQ_HOME]
sideload:
	$(require_sdk)
	$(require_key)
	@tools/sideload.sh wait "$(WAIT)" "$(EVERY)" || exit 1
	@n=1; gap=$(BACKOFF); asked=; test "$(origin DEVICE)" = file || asked="$(DEVICE)"; \
	while :; do \
	  watch=$$(CIQ_HOME="$(CIQ_HOME)" tools/sideload.sh detect) && rc=0 || rc=$$?; \
	  test $$rc -ne 0 || break; \
	  if [ $$rc -ne 2 ] && [ -n "$$asked" ]; then watch=; break; fi; \
	  test $$n -lt $(TRIES) || { echo "The watch did not answer after $(TRIES) attempts."; exit 1; }; \
	  echo "Detect attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	if [ -z "$$watch" ]; then \
	  watch=$$asked; \
	  echo "Building for DEVICE=$$watch as asked; the watch could not confirm it."; \
	elif [ -n "$$asked" ] && [ "$$watch" != "$$asked" ]; then \
	  echo "DEVICE=$$asked was asked for, but the watch is a $$watch."; \
	  echo "A .prg built for another product fails on the watch, not at install time,"; \
	  echo "so this is refused. Drop DEVICE to build for the watch."; \
	  exit 1; \
	else \
	  echo "Watch detected: $$watch"; \
	fi; \
	grep -q '<iq:product id="'"$$watch"'"/>' $(MANIFEST) || { echo "$(MANIFEST) does not list $$watch."; exit 1; }; \
	$(SUBMAKE) --no-print-directory build DEVICE=$$watch || exit 1; \
	n=1; gap=$(BACKOFF); \
	until tools/sideload.sh install $(OUTPUT); do \
	  test $$n -lt $(TRIES) || { echo "Install failed after $(TRIES) attempts."; exit 1; }; \
	  echo "Install attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	test "$(EDITION)" != dev || tools/sideload.sh log $(APP).TXT

# The store bundle: one signed .iq with a .prg for every product the manifest names. The old
# bundle is deleted before the build, so a failed one cannot leave it at the path an upload is
# taken from. monkeyc's exit status crosses the pipe as a sentinel awk exits with.
EXPORT_STATUS := __monkeyc_status__:

## Build the signed .iq store bundle for EDITION [EDITION DEV_KEY EXPORT_DIR]
export:
	@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(MANIFEST)."; exit 1; }
	@test "$(EDITION)" != dev || { echo "The development build has no store listing: pass EDITION=lite or EDITION=premium."; exit 1; }
	@python3 tools/check-manifests.py >/dev/null || { \
	  echo "The manifests fail make check-manifests: run it for the details."; exit 1; }
	$(require_sdk)
	$(require_key)
	$(stamp)
	@rm -f "$(EXPORT)"
	@echo "Exporting $(EXPORT) for every product in $(MANIFEST)..."
	@rm -rf "$(EXPORT_STAGE)" && mkdir -p "$(EXPORT_STAGE)"
	@{ $(MONKEYC) $(EXPORT_FLAGS) -o "$(EXPORT_STAGE)/$(APP).iq"; echo "$(EXPORT_STATUS)$$?"; } | awk -v s='$(EXPORT_STATUS)' '\
	  (i = index($$0, s)) > 0 { if (i > 1) print substr($$0, 1, i - 1); \
	    status = substr($$0, i + length(s)); fflush(); next } \
	  { print; fflush() } \
	  END { exit status + 0 }'
	@mv "$(EXPORT_STAGE)/$(APP).iq" "$(EXPORT)"
	@echo "Export complete: $(EXPORT)"

# The fonts: tools/make-fonts.py works every screen's sizes out of the design's rules and drives
# ttf2bmp, which does not come with the SDK; docs/fonts.md says where it comes from.
TTF2BMP_VERSION := 0.3.0
# The typefaces, from Google Fonts at pinned commits, held to their SHA-256.
UBUNTU_COMMIT := bed55e0de5cfa8f5fb94f9a1f49409b5ec504469
UBUNTU_MONO_COMMIT := 79132b42557cd4a2e1c222b2c79e2afd69a5206b
GOOGLE_FONTS := https://raw.githubusercontent.com/google/fonts

## Download the typefaces and their licence again, at the pinned commits
font-sources:
	@tmp=$$(mktemp -d) || exit 1; trap 'rm -rf "$$tmp"' EXIT; \
	for f in Ubuntu-Bold.ttf Ubuntu-Medium.ttf Ubuntu-Regular.ttf Ubuntu-Light.ttf UFL.txt; do \
	  curl -fsSL -o "$$tmp/$$f" "$(GOOGLE_FONTS)/$(UBUNTU_COMMIT)/ufl/ubuntu/$$f" || { echo "Download failed: $$f"; exit 1; }; done; \
	curl -fsSL -o "$$tmp/UbuntuMono-Regular.ttf" "$(GOOGLE_FONTS)/$(UBUNTU_MONO_COMMIT)/ufl/ubuntumono/UbuntuMono-Regular.ttf" || { echo "Download failed."; exit 1; }; \
	for f in "$$tmp"/*.ttf; do \
	  grep -q "^$$(openssl dgst -sha256 "$$f" | sed 's/.* //')  fonts/$$(basename "$$f")$$" fonts.sha256 || { \
	    echo "$$(basename "$$f") is not the file fonts.sha256 records."; exit 1; }; done; \
	mv "$$tmp"/*.ttf "$$tmp"/UFL.txt fonts/
	@echo "fonts/ holds Google Fonts' files at the pinned commits."

## Regenerate the bitmap fonts, fonts.sha256 and docs/fonts.md's size table (needs ttf2bmp)
fonts:
	@have=$$(ttf2bmp --version 2>/dev/null | head -n 1 | sed -nE 's/.*[ v]([0-9]+\.[0-9]+\.[0-9]+).*/\1/p'); \
	test "$$(printf '%s\n' "$$have" "$(TTF2BMP_VERSION)" | sort -V | head -n 1)" = "$(TTF2BMP_VERSION)" || { \
	  echo "make fonts needs ttf2bmp $(TTF2BMP_VERSION) or newer on PATH; found $${have:-none} (docs/fonts.md)."; exit 1; }
	@echo "Making the fonts..."
	@python3 tools/make-fonts.py

# Pure Python, no SDK and no font tools, so it runs on a bare clone (with Git LFS).
## Check that the fonts are the design's sizes and agree with their configuration and docs/fonts.md
check-fonts:
	@echo "Checking the fonts..."
	@python3 tools/make-fonts.py --check

## Check that the settings agree: the properties, the phone, the watch's menu and the code
check-settings:
	@echo "Checking the settings..."
	@python3 tools/check-settings.py

## Check that the manifests carry their pinned ids and agree on everything else
check-manifests:
	@echo "Checking the manifests..."
	@python3 tools/check-manifests.py

# Lite's release build must not depend on any Premium-only file.
## Check that Lite's release .prg is the same without the Premium files [DEVICE DEV_KEY]
check-lite:
	$(require_sdk)
	$(require_key)
	@SDK_BIN="$(SDK_BIN)" DEV_KEY="$(DEV_KEY)" tools/check-lite-invariant.sh $(DEVICE)

## Test the device log step of tools/sideload.sh against a made-up watch
test-sideload:
	@echo "Testing the device log step of sideload..."
	@python3 tools/test-sideload.py

## Test the calendar feed's script on made-up events (needs Node.js)
test-feed:
	@echo "Testing the calendar feed..."
	@node tools/test-feed.js

# Every check that needs no SDK, so it runs on a bare clone.
## Run the consistency checks: the manifests, the fonts, the settings, the tests of the tools, and the help
check: check-manifests check-fonts check-settings test-sideload test-feed check-help

## Remove build output
clean:
	@rm -rf AgendaTime*.prg AgendaTime*-settings.json test_build* *.debug.xml gen/ internal-mir/ external-mir/ export/ bin/ \
	  lite/resources-stamp premium/resources-stamp dev/resources-stamp
	@echo "Clean complete."

## List the targets and the variables
help:
	@python3 tools/make-help.py Makefile \
	  $(foreach v,$(shell python3 tools/make-help.py Makefile --variables),'$(v)=$(subst ','\'',$($(v)))')
	@test -x "$(SDK_BIN)/monkeyc" || echo "No Connect IQ SDK at SDK_BIN: the targets that run the SDK locally need one."

## Check that every target and variable has help
check-help:
	@echo "Checking the help..."
	@python3 tools/make-help.py Makefile --check
