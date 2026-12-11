using Toybox.Application.Storage;
using Toybox.Time;

import Toybox.Lang;


// The events on the watch: whatever brings them writes them here, and the face reads them from here
// alone. Today that is FeedService; a companion phone app could fill the same store.
//
// A stored value must stay small: one of a few thousand bytes can end the app with an error no catch
// stops (playbook, reference/storage.md). So the events are stored two to a key, and in two sets by
// turns: the set not in use is written whole, and only then does "agenda" point to it, so that a face
// that starts half way through reads the old one.
(:background)
module AgendaStore {

    const PER_KEY = 2;

    // [set, keys, hash of the events], or nothing before the first answer.
    const HEAD = "agenda";
    // [the minute of the last request's end, its result]: 200, an HTTP status, a negative Connect IQ
    // error, or NOT_A_FEED.
    const STATUS = "feed";
    const NOT_A_FEED = 1;
    // A hash of the address the events come from.
    const SOURCE = "source";

    function key(set as Number, i as Number) as String {
        return (set == 0 ? "a" : "b") + i;
    }

    // Stores the events, Feed.parse's, unless they are the ones stored. Returns whether they are new.
    function write(events as Array<Array>) as Boolean {
        var head = Storage.getValue(HEAD) as Array<Number>?;
        var hash = events.toString().hashCode();
        if (head != null && head[2] == hash) {
            return false;
        }
        var set = head != null && head[0] == 0 ? 1 : 0;
        var keys = 0;
        for (var i = 0; i < events.size(); i += PER_KEY) {
            Storage.setValue(key(set, keys), events.slice(i, i + PER_KEY) as Array<Storage.ValueType>);
            keys++;
        }
        Storage.setValue(HEAD, [set, keys, hash]);
        return true;
    }

    function read() as Array<Array> {
        var out = [] as Array<Array>;
        var head = Storage.getValue(HEAD) as Array<Number>?;
        if (head == null) {
            return out;
        }
        for (var i = 0; i < head[1]; i++) {
            var some = Storage.getValue(key(head[0], i)) as Array<Array>?;
            if (some != null) {
                out.addAll(some);
            }
        }
        return out;
    }

    // Whether the events are, or will be, this address's.
    function isFrom(url as String) as Boolean {
        var from = Storage.getValue(SOURCE);
        return from instanceof Lang.Number && from == url.hashCode();
    }

    function hasSource() as Boolean {
        return Storage.getValue(SOURCE) != null;
    }

    // Forgets everything, for another address or for none.
    function restart(url as String?) as Void {
        Storage.deleteValue(HEAD);
        Storage.deleteValue(STATUS);
        for (var i = 0; i < Feed.MOST / PER_KEY; i++) {
            Storage.deleteValue(key(0, i));
            Storage.deleteValue(key(1, i));
        }
        if (url == null) {
            Storage.deleteValue(SOURCE);
        } else {
            Storage.setValue(SOURCE, url.hashCode());
        }
    }

    function setStatus(result as Number) as Void {
        Storage.setValue(STATUS, [Time.now().value() / 60, result]);
    }

    function status() as Array<Number>? {
        return Storage.getValue(STATUS) as Array<Number>?;
    }

}
