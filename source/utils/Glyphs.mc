import Toybox.Lang;


// Which characters the event fonts have, and what becomes of the others. The watch draws a character
// a bitmap font lacks as a blank of some width, so a text is made safe before it is measured or drawn.
module Glyphs {

    // TEXT_RANGES in tools/make-fonts.py; make check-fonts holds the two to each other.
    const RANGES = [
        [0x20, 0x7E], [0xA1, 0xAC], [0xAE, 0x17F], [0x218, 0x21B], [0x386, 0x386], [0x388, 0x38A],
        [0x38C, 0x38C], [0x38E, 0x3A1], [0x3A3, 0x3CE], [0x400, 0x45F], [0x490, 0x491],
        [0x2013, 0x2014], [0x2018, 0x201A], [0x201C, 0x201E], [0x2022, 0x2022], [0x2026, 0x2026],
        [0x20AC, 0x20AC], [0x2116, 0x2116]
    ] as Array<[Number, Number]>;

    function isKnown(code as Number) as Boolean {
        for (var i = 0; i < RANGES.size(); i++) {
            if (code < RANGES[i][0]) {
                return false;
            }
            if (code <= RANGES[i][1]) {
                return true;
            }
        }
        return false;
    }

    // Emoji, arrows, dingbats, joiners and the halves of characters beyond the basic plane: left out,
    // since what is left of the text still reads.
    function isSymbol(code as Number) as Boolean {
        return (code >= 0x2000 && code < 0x2E80) || (code >= 0xD800 && code < 0xF900)
            || (code >= 0xFE00 && code < 0xFE10) || code == 0xFEFF || code >= 0x1F000 || code < 0
            || (code >= 0x7F && code < 0xA0) || code == 0xAD;
    }

    function isSpace(code as Number) as Boolean {
        return code <= 0x20 && code >= 0 || code == 0xA0 || (code >= 0x2000 && code <= 0x200A)
            || code == 0x2028 || code == 0x2029 || code == 0x202F || code == 0x3000;
    }

    // The text with its spaces collapsed and its symbols left out, and whether the event fonts can
    // draw it: false when a letter of another script is left, which the watch's own font then draws.
    function clean(text as String) as [String, Boolean] {
        var out = "";
        var gap = false;
        var known = true;
        var chars = text.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            var code = chars[i].toNumber();
            if (isSpace(code)) {
                gap = true;
                continue;
            }
            var mine = isKnown(code);
            if (!mine && isSymbol(code)) {
                if (code >= 0x2010 && code <= 0x2012 || code == 0x2212) {
                    out += (gap && out.length() > 0) ? " -" : "-";
                    gap = false;
                }
                continue;
            }
            known = known && mine;
            if (gap && out.length() > 0) {
                out += " ";
            }
            gap = false;
            out += chars[i];
        }
        return [out, known];
    }

    // The text, or as much of it as fits the room with "…" after it. measure gives a text's width.
    function fit(text as String, room as Numeric, measure as Method(text as String) as Number) as String {
        if (measure.invoke(text) <= room) {
            return text;
        }
        // The most characters that fit, by halving: each measure walks the whole text.
        var low = 1;
        var high = text.length() - 1;
        while (low < high) {
            var middle = (low + high + 1) / 2;
            if (measure.invoke(text.substring(0, middle) as String + "…") <= room) {
                low = middle;
            } else {
                high = middle - 1;
            }
        }
        while (low > 1 && (text.substring(low - 1, low) as String).equals(" ")) {
            low--;
        }
        return text.substring(0, low) as String + "…";
    }

}
