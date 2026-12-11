# Settings

Every setting is changeable in the Connect IQ app on the phone and on the watch itself: hold the menu
button on the watch face, then *Watch Face* and *Customize*. Both editions have them all. The one
exception is the calendar's address, which is typed on the phone; the watch says how its updates do.

| Setting | Values | Default |
|:--|:--|:--|
| Calendar address | the `https` address of your calendar feed ([how to set it up](calendar.md)) | none |
| Layout | Horizontal, Vertical, Gauge | Horizontal |
| Gauge | Fixed, the day; Rotating, now at 12 | Fixed |
| Gauge day starts, ends | a whole hour, 0 to 23 and 1 to 24; for the fixed gauge | 7, 22 |
| 24-hour | on, off | on |
| Zero-pad hour | on, off | on |
| Hours color | a color | `#FFFFFF` |
| Minutes color | Current event (gray when none), Gray, Custom | Current event |
| Custom minutes color | a color | `#3FC1D9` |
| Hour ticks, Hour labels | on, off | on |
| Event info | Title and description, Title only | Title and description |
| Event in progress | Symbol, Filled box | Symbol |
| Upcoming symbol | on, off | on |
| Event colors | By type, By importance, One color | By type |
| Meeting, Focus, Personal, Sport, Travel color | a color | `#3D8BFF`, `#FFB020`, `#3DDC84`, `#FF5A4E`, `#B37BFF` |
| High, Normal, Low importance color | a color | `#FF4D3D`, `#3FC1D9`, `#2E7480` |
| One color for all | a color | `#3FC1D9` |

On the phone a color is typed, as `#RRGGBB`: Garmin's settings have no color picker. What is no color
reads as the default. On the watch a color is chosen from sixteen, the design's own among them.

The menu's *About* shows the version installed on the watch, the commit it was built from, and the
typefaces' credit.

`make check-settings` holds the properties, the phone's screen, the watch's menu and the code to each
other.
