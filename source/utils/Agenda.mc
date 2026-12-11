import Toybox.Lang;


// One event. Its times are minutes since 1970 (UTC), so a day's change, a window past midnight and a
// change of time zone need no special case.
class AgendaEvent {

    // Types (DESIGN.md 9.1), the order of the colors' settings and of the feed's numbers.
    static const MEETING = 0;
    static const FOCUS = 1;
    static const PERSONAL = 2;
    static const SPORT = 3;
    static const TRAVEL = 4;

    // Importance, the most important first.
    static const HIGH = 0;
    static const NORMAL = 1;
    static const LOW = 2;

    var start as Number;
    var end as Number;
    var type as Number;
    var importance as Number;
    var title as String;
    var description as String;
    var lane as Number = 0;

    function initialize(
        start_ as Number, end_ as Number, type_ as Number, importance_ as Number, title_ as String, description_ as String
    ) {
        start = start_;
        end = end_;
        type = type_;
        importance = importance_;
        title = title_;
        description = description_;
    }

    // The events of a feed's entries, as Feed.parse gives them.
    static function listOf(entries as Array<Array>) as Array<AgendaEvent> {
        var out = [] as Array<AgendaEvent>;
        for (var i = 0; i < entries.size(); i++) {
            var e = entries[i];
            out.add(new AgendaEvent(e[0] as Number, e[1] as Number, e[2] as Number, e[3] as Number, e[4] as String, e[5] as String));
        }
        return out;
    }

    function isPast(now as Number) as Boolean {
        return end <= now;
    }

    function isCurrent(now as Number) as Boolean {
        return start <= now && now < end;
    }

}


// What the face asks of a list of events (DESIGN.md 5.4, 9.1 to 9.3).
module Agenda {

    // The events in start order, the longer first of two that start together, without those that end
    // no later than they start, each with its lane: the first lane free at its start.
    function arrange(events as Array<AgendaEvent>) as Array<AgendaEvent> {
        var sorted = [] as Array<AgendaEvent>;
        for (var i = 0; i < events.size(); i++) {
            var event = events[i];
            if (event.end <= event.start) {
                continue;
            }
            var at = sorted.size();
            sorted.add(event);
            while (at > 0 && _before(event, sorted[at - 1])) {
                sorted[at] = sorted[at - 1];
                at--;
            }
            sorted[at] = event;
        }
        var ends = [] as Array<Number>;
        for (var i = 0; i < sorted.size(); i++) {
            var lane = 0;
            while (lane < ends.size() && ends[lane] > sorted[i].start) {
                lane++;
            }
            if (lane == ends.size()) {
                ends.add(0);
            }
            ends[lane] = sorted[i].end;
            sorted[i].lane = lane;
        }
        return sorted;
    }

    function _before(a as AgendaEvent, b as AgendaEvent) as Boolean {
        return a.start < b.start || (a.start == b.start && a.end > b.end);
    }

    // The event in progress: of several, the most important, then the one that started latest (9.2).
    function current(events as Array<AgendaEvent>, now as Number) as AgendaEvent? {
        var best = null as AgendaEvent?;
        for (var i = 0; i < events.size(); i++) {
            var event = events[i];
            if (!event.isCurrent(now)) {
                continue;
            }
            if (best == null || event.importance < best.importance
                || (event.importance == best.importance && event.start > best.start)) {
                best = event;
            }
        }
        return best;
    }

    // The first event to start after now and before the day ends (6.1, 9.3), or null.
    function next(events as Array<AgendaEvent>, now as Number, dayEnd as Number) as AgendaEvent? {
        for (var i = 0; i < events.size(); i++) {
            if (events[i].start > now) {
                return events[i].start < dayEnd ? events[i] : null;
            }
        }
        return null;
    }

}
