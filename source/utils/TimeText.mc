import Toybox.Lang;


// The texts made of times (DESIGN.md 4.1, 6.1). A time of day is minutes after midnight, local.
module TimeText {

    // The hour on the face: 0 to 23, or 1 to 12 in 12-hour mode; padded to two digits or not.
    function hour(minuteOfDay as Number, twentyFour as Boolean, padded as Boolean) as String {
        var h = minuteOfDay / 60;
        if (!twentyFour) {
            h = (h + 11) % 12 + 1;
        }
        return padded ? h.format("%02d") : h.toString();
    }

    function minute(minuteOfDay as Number) as String {
        return (minuteOfDay % 60).format("%02d");
    }

    function meridiem(minuteOfDay as Number) as String {
        return minuteOfDay < 720 ? "AM" : "PM";
    }

    // An event's time: "09:30", "9:30" without padding, "9:30 AM" in 12-hour mode, which the
    // simulator never pads.
    function ofEvent(minuteOfDay as Number, twentyFour as Boolean, padded as Boolean) as String {
        var m = (minuteOfDay % 1440 + 1440) % 1440;
        var text = hour(m, twentyFour, padded && twentyFour) + ":" + minute(m);
        return twentyFour ? text : text + " " + meridiem(m);
    }

    // "40 min", at least 1; "2 h"; "1 h 20 min".
    function duration(minutes as Number) as String {
        var h = minutes / 60;
        var m = minutes % 60;
        if (h == 0) {
            return (m < 1 ? 1 : m) + " min";
        }
        return m == 0 ? h + " h" : h + " h " + m + " min";
    }

    // The info box's third row: "until 14:00 · 40 min left", or "14:30 · in 10 min".
    function until(end as String, left as Number) as String {
        return "until " + end + " · " + duration(left) + " left";
    }

    function upcoming(start as String, ahead as Number) as String {
        return start + " · in " + duration(ahead);
    }

}
