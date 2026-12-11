# Agenda Time. Design

Status: Horizontal and vertical complete; gauge proposed; radial in design  
Version: 1.6  
Date: 2026-12-11  
Owner: Wacek  
Platform: Garmin Connect IQ watch face, Monkey C  
Reference simulator: [`design/demo/simulator.html`](demo/simulator.html)

Agenda Time was designed under the working title "Dayline"; the simulator's stored settings still use that name internally. This document is the complete record of the design. The simulator exposes only the user settings in §10; everything else is fixed as recorded here. The calendar data source is a build question, deliberately left to the implementation (§11).

## Contents

1. [Overview](#1-overview)
2. [Units and geometry](#2-units-and-geometry)
3. [Horizontal layout](#3-horizontal-layout)
4. [Time](#4-time)
5. [Timeline](#5-timeline)
6. [Info box](#6-info-box)
7. [Colors](#7-colors)
8. [Vertical layout](#8-vertical-layout)
9. [Events and states](#9-events-and-states)
10. [User settings](#10-user-settings)
11. [Open questions](#11-open-questions)
12. [Decisions and rationale](#12-decisions-and-rationale)
13. [Appendix A. Fixed values](#13-appendix-a-fixed-values)
14. [Radial layout. Draft](#14-radial-layout-draft)
15. [Gauge layout](#15-gauge-layout)

## 1. Overview

A watch face for glancing at the day's schedule: the time, a timeline of events, and the details of the current or next event. Three layouts share the same elements:

- **Horizontal** (default): time on top, the timeline below it running left to right with event bars above the line, the info box below.
- **Vertical:** the info box at the bottom; above it the time on the left and the timeline on the right, running bottom to top.
- **Gauge:** the day around the bezel, on three quarters of a turn open at the bottom, with the time and the info box inside it; fixed, with a hand moving through the day, or rotating, with now held at 12 (§15).

A fourth layout, **Radial**, is a draft (§14).

The simulator is the behavioural reference. **The values in this document are authoritative**; when it is silent, match the simulator. Open the simulator in a browser; it needs no build and keeps its settings in the browser's local storage.

Simulated displays: round 454 px and 416 px AMOLED, round 280 px and 260 px MIP (64 colors), rectangular 448 × 486 px AMOLED.

## 2. Units and geometry

- Every size is a percentage of the screen's shorter side (the diameter on a round watch): `px = pct × min(width, height) / 100`.
- Vertical positions and heights of layout boxes are fractions of the face height; horizontal positions are fractions of the face width.
- Pixel values in this document are at the 454 px reference and scale by `s = min(width, height) / 454`.
- Exception: always-on outlines are 1 physical pixel (§9.4).
- **Bezel half-width** at height y on a round screen: `√(r² − (y − cy)²)`. For a vertical span, the narrowest point is the end farthest from the centre. On a rectangular screen the half-width is W/2 − 10 px.

## 3. Horizontal layout

### 3.1 Proportions

| Element | Top | Height | Width |
|---|---|---|---|
| Time | 18% | 15% | from the shared edge, see §4.2 |
| Timeline | 35% | 26% | line ends 7.5% in from each side, then at least 14 px inside the bezel at the line's height |
| Info box | 63% | 25% | from the shared edge to the right margin, see §3.2 |

### 3.2 Shared left edge

The time and the info box text start at the same x.

1. The info box is first pulled in vertically if its corners would fall outside a round bezel: its top and bottom are kept within `cy ± √(r² − (w/2 + 8 px)²)`, with a nominal width w of 61%.
2. For each of the time box and the info box, take the bezel half-width at the narrowest point of its vertical span.
3. The smaller of the two, minus 10 px, sets the box's left edge. The shared text edge is the box's left edge plus the info box padding (12 px).
4. The info box stretches right to 10 px inside the bezel at the narrowest point of its own span, the same margin as on the left.

## 4. Time

### 4.1 Format

- Font Ubuntu. Hours Bold (700), minutes Regular (400).
- HHMM, no colon.
- 24-hour and zero-padding are user settings (§10); both on by default.
- **Fixed digit cells:** each digit is centred in a cell as wide as the widest digit in its weight, so nothing moves as the minutes change.
- The time is placed by its actual width, never blank-padded. Without zero-padding, the time changes width only when the hour gains or loses a digit.
- 12-hour mode: hours 1 to 12, zero-padded or not by the same setting. "AM" or "PM" follows the minutes at 0.34 of the font size, 0.06 font sizes after them, raised by 0.23 font sizes, in the minutes' weight and color.

### 4.2 Size and position, horizontal

- The time is vertically centred in its box.
- Font size: the smaller of 95% of the time box height, and the size at which the widest possible time ("88" + "88" in digit cells, plus "AM" in 12-hour mode) fills the width from the shared edge to `cx + 0.75 × bezel half-width at the box's centre line`.
- Left-aligned at the shared edge (§3.2).

The vertical layout differs, see §8.3.

### 4.3 Color

- Hours: user setting, white (#FFFFFF) by default.
- Minutes: user setting. Default: the color of the event in progress, or the free gray (#9A9A9A) when none is in progress, the same rule as the now dot. Alternatives: always the free gray, or a custom color.

## 5. Timeline

### 5.1 Window

Rolling, so the now dot stays at a fixed place on the line. Horizontal: 1.5 h before now to 6.5 h after, earliest on the left.

### 5.2 Line

- Width 0.7%, round caps. Ahead of now #D0D0D0, behind now #4A4A4A.
- Horizontal: bars sit **above** the line. The line is at the bottom of the timeline box minus room for the ticks and labels (6% of the face height with labels on, 2.5% with labels off); the bars stop 1.5% of the face height below the box top.

### 5.3 Hour ticks and labels

Drawn on the side of the line away from the bars. Ticks and labels are separate user toggles.

- Ticks: every hour, from 2 px off the line out to 5 px (9 px every third hour), 1.5 px wide. Color #7A7A7A, or the past color for past hours.
- Labels: every third hour, two-digit 24-hour hour ("09", "12"), 12 px Ubuntu Mono. Color #8A8A8A, #555555 for past hours. Horizontal: centred under the tick, top 13 px below the line. Vertical: right-aligned 12 px left of the line, vertically centred on the tick.

### 5.4 Event bars

- **Duration true to the time axis:** a bar spans from the event's start to its end. Minimum thickness 0.5%, which only applies to very short events (about 5 minutes or less with the 8-hour window).
- Gap from the line 2%.
- **Equal length:** every bar ends at the same distance from the line: the smaller of 2% + 44.05%, and the room left 9 px inside the bezel at both ends of the timeline (10 px on rectangular screens; in horizontal also the timeline band height). Bars near the middle of the line are therefore not longer than those at the ends.
- Corner radius 1.3%.
- A 1.5 px black keyline around each bar keeps touching or overlapping bars separable.
- **Overlaps:** events are assigned lanes greedily in start order (the first lane free at the event's start). Each lane starts 4% further from the line and ends at the same place, so it is 4% shorter, down to 4 px.
- No event dots on the line.
- Past events are #4A4A4A. The event in progress shows its elapsed part (from its start up to now, along the time axis) in its own color at 40% brightness.

### 5.5 Now dot

- On the line at the current time, radius 1.3%, with a 1.5 px black keyline, drawn on top of everything on the timeline.
- Color of the event in progress, or the free gray (#9A9A9A) when none is in progress.

## 6. Info box

### 6.1 Content

Shows the event in progress, or else the next event. Nothing when the day has no more events. The info box is always part of the face.

Three rows, one line each, cut with "…" when too long:

1. Title, or "No event title"
2. Description, or "No event description". Left empty with the "Title only" setting; the box keeps its size.
3. In progress: "until 14:00 · 40 min left". Upcoming: "14:30 · in 10 min". Times follow the 24-hour and zero-padding settings ("until 2:00 PM" in 12-hour mode). Durations: "N min" (at least 1), or "H h" / "H h M min".

### 6.2 Text

- Padding 12 px. Text top-aligned inside the padding, left-aligned at the shared edge.
- The text fills the box height exactly: title size = (box height − 2 × padding) / (1.3 × (1 + 0.78 + 0.78)), the other rows 0.78 of that, line spacing 1.3 × each row's font size.
- Ubuntu: title Medium (500), rows 2 and 3 Regular (400).

### 6.3 Event in progress

- **Default, indicator:** no box fill; text in the event color. A play triangle in the event color sits 5 px outside the box's left edge, centred on the title row: 0.405 × the title font size wide, 0.495 × tall.
- **Option, filled:** the box filled in the event color, corner radius 10 px, text in black (cut out). In always-on mode the same box is drawn as a 1 px outline in the event color, with the text in the event color.

### 6.4 Upcoming event

- Text in the event color, **faded by time to start**: brightness falls linearly from 100% at the start time to 20% at 30 minutes ahead, and stays at 20% beyond that.
- **Fast-forward symbol** (user toggle, on by default): two triangles side by side in the text color, in the same place as the play triangle, each 0.2475 × the title font size wide and 0.45 × tall. Together they are 1.1 × the play triangle's width.
- The box is never filled for an upcoming event.

## 7. Colors

Event colors are a user setting: by type (default), by importance, or one uniform color (default #3FC1D9). Each color is editable.

| Type | Color |
|---|---|
| Meeting | #3D8BFF |
| Focus | #FFB020 |
| Personal | #3DDC84 |
| Sport | #FF5A4E |
| Travel | #B37BFF |

| Importance | Color |
|---|---|
| High | #FF4D3D |
| Normal | #3FC1D9 |
| Low | #2E7480 |

Background black, past events #4A4A4A, line ahead of now #D0D0D0, free gray #9A9A9A (see §11 on whether these become settings). MIP displays snap every color to the 64-color palette (each channel 00, 55, AA or FF).

## 8. Vertical layout

Same elements and rules as the horizontal layout (§4 to §7, §9) except where stated here.

### 8.1 Proportions

| Element | Placement |
|---|---|
| Info box | Top 63%, height 21%. Left edge by §3.2 with only the info box setting it (nominal width for the corner check 53%); stretches to the right margin. |
| Timeline | Line at 55.5% of the face width. Runs from 10% of the face height below the top down to 3.5% of the face height above the info box. |
| Time | Left of the line, right edge at a constant margin from it (§8.3). |

### 8.2 Timeline

- **Earliest at the bottom:** time runs up the screen.
- Rolling window: 1 h before now to 6.5 h after. The now dot sits low on the line, just above the info box.
- Bars to the right of the line, each growing upward from its start. The elapsed part of the event in progress is the lower portion of its bar. The past part of the line is below the now dot.
- Bars end 9 px inside the bezel at both ends of the line (equal length, §5.4).
- Hour ticks and labels to the left of the line.

### 8.3 Time

- **Position:** right edge at 7.5% of the face width left of the line, clear of the hour labels and kept even when they are off. The right edge never moves; the time grows leftward.
- **Size:** the font size at which the widest time ("8888" in digit cells, plus "AM" in 12-hour mode) exactly fills the space from the info text edge to that margin, at most 42% of the face height. A four-digit time therefore starts exactly at the info text edge; a one-digit hour without zero-padding starts further right. The size is constant through the day and independent of the hour-label toggle.
- **Vertical position:** centred on the now dot, held inside the bezel (its left end at least 4 px inside at its top and bottom), and never lower than 2% of the face height above the info box.

## 9. Events and states

### 9.1 Event data

Each event: title, description (may be empty), start, end, type (Meeting, Focus, Personal, Sport, Travel), importance (High, Normal, Low). Events with end ≤ start are ignored.

### 9.2 Event in progress

An event is in progress when start ≤ now < end. When several are, the one shown in the info box, and whose color the now dot and the minutes take, is the most important, then the one that started latest.

### 9.3 Next event

The first event, in start order, that starts after now.

### 9.4 Always-on mode

Not designed yet (§11). The simulator's preview is a placeholder that follows Garmin's AMOLED rules: past events hidden, the whole line (past and coming alike) in one gray (#5A5A5A) at 1 px, bars and the now dot outlined in 1 px, the time as a 1.2 px gray (#B0B0B0) outline in Light weight, the info box mirroring its awake appearance (same text colors and symbols; a filled box becomes a 1 px outline), and the whole face shifted by 2 px in a four-minute cycle against burn-in. It reports the share of lit pixels against the 10% limit.

## 10. User settings

| Setting | Values | Default |
|---|---|---|
| Layout | Horizontal, Vertical, Gauge, Radial (draft) | Horizontal |
| Gauge (gauge only) | Fixed, Rotating | Fixed |
| Day starts, Day ends (fixed gauge only) | whole hours, 0 to 23 and 1 to 24 | 7, 22 |
| 24-hour | on, off | on |
| Zero-pad hour | on, off | on |
| Hours color | any color | #FFFFFF |
| Minutes color | Current event (free gray when none), Free gray, Custom color | Current event |
| Hour ticks | on, off | on |
| Hour labels | on, off | on |
| Event info shows | Title and description, Title only | Title and description |
| Event in progress | Indicator, Filled box with text cut out | Indicator |
| Upcoming indicator | on, off | on |
| Event colors | By type, By importance, Uniform | By type |
| Type, importance and uniform colors | any color | §7 |
| Dial (radial only) | 12 hours, 24 hours | 12 hours |

## 11. Open questions

| Item | Status | Notes |
|---|---|---|
| Calendar data source | Provisional | Built as the first option below, a feed the wearer sets up (`docs/calendar.md`); the owner has yet to confirm it. Not part of the design. Watch faces cannot read the phone calendar; the calendar complication gives only the next event's time. Options: a background web request to a calendar feed (for example a Google Apps Script proxy returning today's and tomorrow's events as compact JSON, under the 8 KB background limit, refreshed at most every 5 minutes), or a companion phone app using the Mobile SDK. |
| Always-on mode | Open | AMOLED rules: at most 10% of pixels lit, no pixel lit for more than 3 minutes. §9.4 is a placeholder. |
| Past, line and free-gray colors | Open | Still adjustable in the simulator; not decided whether they become user settings. |
| Optical alignment of the time | Open | Fixed digit cells leave a narrow "1" slightly inset from the shared edge. Correcting it would move the time once an hour. |
| Hour label font | Open | Labels use Ubuntu Mono; the rest of the face uses Ubuntu. |
| Radial layout | In design | §14. |
| Gauge layout | Proposed | §15.5: the owner asked for the layout and its two variants; the values are first proposals. |

## 12. Decisions and rationale

| Decision | Reason |
|---|---|
| Horizontal layout is the default | Its proportions were tuned first; the vertical layout was rebuilt around the same info box. |
| Duration true to the time axis, not scaled thickness | Thickness centred on the start point made close events collide (a 2 h block next to a 15 min standup). |
| Equal bar length, fitted to the bezel | Bars at the ends of a round screen would otherwise be clipped or uneven. |
| No event dots; one colored now dot | The bars carry the color; one dot marks now. |
| Now dot and minutes in the current event's color, gray when free | One glance shows whether something is on, and what kind. |
| Elapsed part dimmed, not grayed | Keeps the event recognisable while distinguishing it from past events. |
| Minutes lighter than hours | Separates hours and minutes without a colon. |
| Fixed digit cells | No digit jitter as the minutes change. |
| Never blank-pad the time | A missing leading digit must not leave a gap. |
| Info box text fills the box; fixed rows, one line each | Stable layout regardless of content; empty space sits outside the box, never inside. |
| Indicator by default, filled box optional | Readable without a large lit area; a filled box costs battery on AMOLED. |
| Always-on mirrors the awake info box, a filled box becoming an outline | The face keeps one look across both modes while staying far below the lit-pixel limit. |
| Play and fast-forward symbols always point right | Mirrored, they read as reverse and rewind. |
| Upcoming text fades with time to start | Imminent events read as nearly current; distant ones recede. |
| Vertical timeline runs bottom up, ending above the info box | Now sits just above the info box; the coming hours stack upward from it. |
| Vertical time right-aligned at a fixed margin from the line, sized to the info text edge | Constant distance from the line, and a four-digit time lines up with the info text. |
| All sizes in percent of the shorter side | Holds on every screen resolution. |
| Rolling window | The now dot stays in place, so the time and the info box anchor to it. |
| A gauge layout, fixed or rotating, from 7:30 to 4:30 (owner, 2026-12-11) | Fixed shows the whole day at a glance and how far into it now is; rotating keeps now in one place, as the rolling window does. |
| The gauge is open at the bottom | A start and an end that do not meet: the day reads as a span, not as a dial. |
| The gauge's hour labels are 20 px and replace their ticks (owner, 2026-12-11) | At 12 px, on the watch, they could hardly be read. |
| The gauge's text edge is set by its info box alone | Set by the time too, as in the horizontal layout, it cut the info box's third row. |

## 13. Appendix A. Fixed values

As used by the simulator (`FIXED_FACE`, `FIXED_TL`, `FIXED_LAYOUT`, `FIXED_COLOR`), restated with descriptive names. Sizes in % of the shorter side, layout values as fractions of the face.

```json
{
  "face": {"timeFont": "Ubuntu", "hoursWeight": 700, "minutesWeight": 400, "timeLayout": "HHMM", "digitCells": true,
           "verticalTimeMargin": 0.075},
  "timeline": {"window": "rolling", "lineWidth": 0.7, "eventDots": false, "nowDotRadius": 1.3, "duration": "true to axis",
               "minThickness": 0.5, "barLength": 44.05, "gapFromLine": 2, "overlapOffset": 4, "cornerRadius": 1.3,
               "equalLengthFitToBezel": true, "horizontalBars": "above", "verticalDirection": "up", "verticalLineX": 0.555},
  "info": {"lineSpacing": 1.3, "padding": 12, "currentIndicator": "triangle", "upcomingFade": "by time to start",
           "fadeDimmest": 0.2, "fadeOverMinutes": 30, "alignment": "left"},
  "color": {"elapsed": "dimmed", "elapsedBrightness": 0.4},
  "horizontal": {"pastH": 1.5, "aheadH": 6.5, "lineEndMargin": 0.075, "timeTop": 0.18, "timeH": 0.15,
                 "lineTop": 0.35, "lineH": 0.26, "infoTop": 0.63, "infoH": 0.25, "infoNominalWidth": 0.61},
  "vertical": {"pastH": 1, "aheadH": 6.5, "lineEndMargin": 0.10, "infoTop": 0.63, "infoH": 0.21, "infoNominalWidth": 0.53},
  "radial": {"pastH": 1, "dialHours": 12, "timeTop": 0.26, "timeH": 0.14, "infoTop": 0.45, "infoH": 0.24, "infoNominalWidth": 0.45},
  "gauge": {"variant": "fixed", "dayStartH": 7, "dayEndH": 22, "rotatingPastH": 6, "rotatingAheadH": 6,
            "timeTop": 0.27, "timeH": 0.14, "infoTop": 0.47, "infoH": 0.21, "infoNominalWidth": 0.45}
}
```

## 14. Radial layout. Draft

In design; values are first proposals. Same elements and rules as §4 to §7 and §9 except where stated here.

### 14.1 Structure

- **Ring:** the day around the edge of the face, on a dial. Events sit at fixed clock positions; a hand points at now.
- **Centre:** the time and the info box, inside a content circle.

### 14.2 Dial

- 12-hour dial by default (user setting: 12 or 24 hours). 12 o'clock at the top on the 12-hour dial, midnight at the top on the 24-hour dial; time runs clockwise.
- Window: one full turn, starting 1 h behind the hand (12-hour dial: 1 h back, 11 h ahead). Events outside the window are not drawn; events crossing its edges are clipped.

### 14.3 Ring geometry (px at 454)

| Element | Radius |
|---|---|
| Event band, outer edge | bezel − 8 px |
| Event band, inner edge | track + 2% gap |
| Track (the "line") | outer edge − 32 px − 2% gap |
| Hour labels | track − 19 px |
| Content circle | track − 27 px |

- Track: 0.7%, butt caps. From the window start to now in the past color, the rest of the turn ahead in the line color.
- Ticks inside the track (as §5.3, pointing inward); labels every third hour, two-digit 24-hour hour, centred on their angle. A label within 1/30 of a turn of the hand is left out.
- Events: annular sectors from start to end angle, corner radius 1.3%, 1.5 px black keyline. Minimum span 0.5% at the band's middle radius. Overlap lanes start 4% further out and end at the same outer edge, never thinner than 4 px, so from the third lane on they overlap.
- Past events, elapsed part and colors as §5.4.

### 14.4 Hand

- From 23 px inside the track out to the track, 4 px wide with a 1.5 px black keyline on each side, round caps, ending in the now dot (§5.5) on the track.
- Color of the event in progress, the free gray when none.

### 14.5 Centre

Placed as in the horizontal layout (§3.2, §4.2), with the content circle in place of the bezel:

| Element | Top | Height | Width |
|---|---|---|---|
| Time | 26% | 14% | from the shared edge, §4.2 |
| Info box | 45% | 24% | shared edge to the content circle's margin (nominal 45% for the corner check) |

### 14.6 Always-on

As §9.4: past events hidden, the track in one gray at 1 px, events outlined, the hand 1.2 px in its color with the now dot outlined.

### 14.7 Open in this layout

- The centre is small: the info box's third row is often cut ("until 14:00 · 40 m…").
- 24-hour dial orientation (midnight at the top) is a placeholder choice.
- A short hand outside the content circle, rather than a full hour hand from the centre, so it never crosses the time or the info text.

## 15. Gauge layout

Same elements and rules as §4 to §7 and §9 except where stated here. The ring is the radial layout's (§14.3).

### 15.1 Structure

- **Gauge:** events around the bezel on three quarters of a turn, clockwise from the 7:30 position through 12 to the 4:30 position. The quarter at the bottom is empty.
- **Centre:** the time and the info box, inside a content circle.
- On a rectangular screen the gauge lies on the largest circle that fits, in the middle.

### 15.2 Two variants

| | Fixed | Rotating |
|---|---|---|
| Window | The day, from *Day starts* to *Day ends* (§10), 7:00 to 22:00 by default | 6 h before now to 6 h after |
| At 7:30 | The day's start | 6 h ago |
| At 12 | The middle of the day | Now, always |
| At 4:30 | The day's end | 6 h ahead |
| Now | The hand moves along the gauge; before the day's start and after its end it waits at that end | The hand stays at 12; ticks, labels and events move |

Time is proportional to the angle in both. Events outside the window are not drawn; events crossing its edges are clipped.

### 15.3 Ring

- Geometry, ticks, labels, events, keylines, lanes and colors as the radial layout (§14.3), along this gauge's angles. The line has round caps at its two ends.
- The line and the ticks are in the past color from the gauge's start to the hand, and in their own colors after it.
- Labels larger than elsewhere and in place of the tick at their hour: 20 px Ubuntu Mono, #C0C0C0, #7A7A7A for past hours, centred 14 px inside the line. With the labels off, the ticks are all there.
- A label within 1/26 of a turn of the hand is left out, and its tick drawn.
- The hand and the now dot as §14.4.

### 15.4 Centre

Tops and heights are fractions of the gauge's circle, from its top, so that a rectangular screen keeps the same proportions.

| Element | Top | Height | Width |
|---|---|---|---|
| Time | 27% | 14% | from the shared edge, sized as §4.2 |
| Info box | 47% | 21% | shared edge to the content circle's margin (nominal 45% for the corner check) |

The shared edge is set by the info box alone, as in the vertical layout (§8.1), with the content circle in place of the bezel.

### 15.5 Open in this layout

- The day's default hours, and whether a fixed gauge should instead fit the day's first and last event.
- The rotating gauge's 6 h each way; the other layouts look 6.5 h ahead and no more than 1.5 h back.
- A long third row in 12-hour mode is still cut ("until 11:30 AM · 1 h 45 m…").

### 15.6 Always-on

As §14.6.
