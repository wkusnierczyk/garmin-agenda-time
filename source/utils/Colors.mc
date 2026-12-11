import Toybox.Lang;


// The design's fixed colors (DESIGN.md 5, 7 and 9.4), and the arithmetic on colors.
module Colors {

    const LINE_AHEAD = 0xD0D0D0;
    const PAST = 0x4A4A4A;
    const FREE = 0x9A9A9A;
    const TICK = 0x7A7A7A;
    const LABEL = 0x8A8A8A;
    const LABEL_PAST = 0x555555;
    const GAUGE_LABEL = 0xC0C0C0;
    const GAUGE_LABEL_PAST = 0x7A7A7A;
    const ALWAYS_ON_LINE = 0x5A5A5A;
    const ALWAYS_ON_TIME = 0xB0B0B0;

    // The brightness of the elapsed part of the event in progress (5.4), and of a bar's outline in
    // always-on, which the simulator draws at 80 % opacity on black.
    const ELAPSED = 0.4f;
    const OUTLINE = 0.8f;

    // The upcoming event's text: full brightness at its start, the dimmest at this many minutes ahead
    // and beyond (6.4).
    const DIMMEST = 0.2f;
    const FADE_MINUTES = 30;

    // A color at a share of its brightness, channel by channel, rounded as the simulator does.
    function dim(color as Number, share as Float) as Number {
        var red = (((color >> 16) & 0xFF) * share + 0.5f).toNumber();
        var green = (((color >> 8) & 0xFF) * share + 0.5f).toNumber();
        var blue = ((color & 0xFF) * share + 0.5f).toNumber();
        return (red << 16) | (green << 8) | blue;
    }

    function upcomingShare(minutesToStart as Number) as Float {
        if (minutesToStart <= 0) {
            return 1.0f;
        }
        if (minutesToStart >= FADE_MINUTES) {
            return DIMMEST;
        }
        return 1.0f - (1.0f - DIMMEST) * minutesToStart / FADE_MINUTES;
    }

    // "#3D8BFF", "3d8bff" or " #3D8BFF " as a number; null for anything else.
    function parse(text as String) as Number? {
        var value = 0;
        var digits = 0;
        var chars = text.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            var c = chars[i];
            if (c == ' ' || (c == '#' && digits == 0)) {
                continue;
            }
            var digit = "0123456789ABCDEF".find(c.toString().toUpper());
            if (digit == null || digits == 6) {
                return null;
            }
            value = (value << 4) | digit;
            digits++;
        }
        return digits == 6 ? value : null;
    }

    function toText(color as Number) as String {
        return "#" + color.format("%06X");
    }

}
