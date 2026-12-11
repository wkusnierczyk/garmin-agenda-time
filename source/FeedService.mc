using Toybox.Background;
using Toybox.Communications;
using Toybox.System;
using Toybox.Time;

import Toybox.Lang;


// Fetches the calendar's events in the background, through the phone (docs/calendar.md): the system
// runs it every INTERVAL while the face is the watch's, whether or not it is on screen.
(:background)
class FeedService extends System.ServiceDelegate {

    // The address asked, to tell an answer that comes after it was changed.
    private var _asked as String = "";

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        FeedSchedule.repeat();
        var url = FeedSchedule.url();
        if (url == null) {
            Background.exit(null);
            return;
        }
        _asked = url;
        Communications.makeWebRequest(url, {}, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onAnswer));
    }

    // A failed request keeps the events the watch has: the next one may do better. An answer from an
    // address that is no longer the one set is nobody's.
    function onAnswer(code as Number, data as Dictionary or String or Null) as Void {
        if (!_asked.equals(FeedSchedule.url()) || !AgendaStore.isFrom(_asked)) {
            Background.exit(null);
            return;
        }
        var events = code == 200 ? Feed.parse(data) : null;
        AgendaStore.setStatus(code == 200 && events == null ? AgendaStore.NOT_A_FEED : code);
        // The face is told of anything but null, and null takes back nothing it has yet to be told: so
        // true for new events and null for none, and a run with none never hides one with some.
        Background.exit(events != null && AgendaStore.write(events) ? true : null);
    }

}


// When the service runs.
(:background)
module FeedSchedule {

    // Seconds between requests, and the least the system allows between two runs of the service.
    const INTERVAL = 900;
    const LEAST = 300;

    // The feed's address, or null when there is none to ask.
    function url() as String? {
        var text = PropertyUtils.getPropertyElseDefault("feedUrl", "");
        return text instanceof Lang.String && text.find("https://") == 0 ? text : null;
    }

    // Called by the face when it starts and when a setting changes. A new address is asked as soon as
    // the system allows, and what came from the old one is forgotten. Returns whether it was.
    function update() as Boolean {
        var address = url();
        if (address == null) {
            if (Background.getTemporalEventRegisteredTime() != null) {
                Background.deleteTemporalEvent();
            }
            if (!AgendaStore.hasSource()) {
                return false;
            }
            AgendaStore.restart(null);
            return true;
        }
        if (!AgendaStore.isFrom(address)) {
            AgendaStore.restart(address);
            var soon = Time.now().value() + 1;
            var last = Background.getLastTemporalEventTime();
            if (last != null && last.value() + LEAST > soon) {
                soon = last.value() + LEAST;
            }
            Background.registerForTemporalEvent(new Time.Moment(soon));
            return true;
        }
        // A single run that has yet to come is left to come: it asks for the repeated ones itself.
        var registered = Background.getTemporalEventRegisteredTime();
        if (!(registered instanceof Time.Moment) || registered.value() < Time.now().value()) {
            repeat();
        }
        return false;
    }

    // Asks for the service every INTERVAL. Already asked for, it is left alone: asking again would
    // start the interval anew.
    function repeat() as Void {
        var registered = Background.getTemporalEventRegisteredTime();
        if (registered instanceof Time.Duration && registered.value() == INTERVAL) {
            return;
        }
        Background.registerForTemporalEvent(new Time.Duration(INTERVAL));
    }

}
