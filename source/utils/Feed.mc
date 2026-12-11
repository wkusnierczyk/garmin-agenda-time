import Toybox.Lang;


// What a calendar feed answers (docs/calendar.md), read into the plain arrays that are stored and
// that AgendaEvent is made from:
//
//   {"v": 1, "events": [[start, end, type, importance, "title", "description"], ...]}
//
// start and end are minutes since 1970 (UTC); type and importance are AgendaEvent's numbers. The
// answer comes from outside, so an entry that is not one is left out, and an answer that is none at
// all is null, which keeps the events the watch has.
(:background)
module Feed {

    const VERSION = 1;

    // The most events kept, and the most characters of their texts: the background service has 64 KB
    // for all of it, and no row of the info box shows more.
    const MOST = 24;
    const TITLE = 40;
    const DESCRIPTION = 60;

    function parse(answer as Object?) as Array<Array>? {
        if (!(answer instanceof Lang.Dictionary)) {
            return null;
        }
        var version = answer["v"];
        var entries = answer["events"];
        if (!(version instanceof Lang.Number) || version != VERSION || !(entries instanceof Lang.Array)) {
            return null;
        }
        var out = [] as Array<Array>;
        var list = entries as Array<Object?>;
        for (var i = 0; i < list.size() && out.size() < MOST; i++) {
            var entry = _entry(list[i]);
            if (entry != null) {
                out.add(entry);
            }
        }
        return out;
    }

    function _entry(entry as Object?) as Array? {
        if (!(entry instanceof Lang.Array) || entry.size() < 6) {
            return null;
        }
        var e = entry as Array<Object?>;
        var start = e[0];
        var end = e[1];
        if (!(start instanceof Lang.Number) || !(end instanceof Lang.Number) || end <= start) {
            return null;
        }
        return [start, end, _within(e[2], 5, 0), _within(e[3], 3, 1), _text(e[4], TITLE), _text(e[5], DESCRIPTION)];
    }

    function _within(value as Object?, count as Number, fallback as Number) as Number {
        return value instanceof Lang.Number && value >= 0 && value < count ? value : fallback;
    }

    function _text(value as Object?, most as Number) as String {
        if (!(value instanceof Lang.String)) {
            return "";
        }
        return value.length() > most ? value.substring(0, most) as String : value;
    }

}
