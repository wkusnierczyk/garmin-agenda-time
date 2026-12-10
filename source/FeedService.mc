using Toybox.Application.Properties;
using Toybox.Background;
using Toybox.Communications;
using Toybox.System;
using Toybox.Time;

import Toybox.Lang;


// Fetches the calendar's events in the background, through the phone (docs/calendar.md): the system
// runs it every INTERVAL while the face is the watch's, whether or not it is on screen.
(:background)
class FeedService extends System.ServiceDelegate {

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var url = FeedSchedule.url();
        if (url == null) {
            Background.exit(null);
            return;
        }
        Communications.makeWebRequest(url, {}, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onAnswer));
    }

    // A failed request keeps the events the watch has: the next one may do better.
    function onAnswer(code as Number, data as Dictionary or String or Null) as Void {
        var events = code == 200 ? Feed.parse(data) : null;
        AgendaStore.setStatus(code == 200 && events == null ? AgendaStore.NOT_A_FEED : code);
        // The face is told of anything but null, and null takes back nothing it has yet to be told: so
        // true for new events and null for none, and a run with none never hides one with some.
        Background.exit(events != null && AgendaStore.write(events) ? true : null);
    }

}


// When the service runs, which the face sets.
(:background)
module FeedSchedule {

    // Seconds between requests. The system allows five minutes at the least.
    const INTERVAL = 900;

    // The feed's address, or null when there is none to ask.
    function url() as String? {
        var text = PropertyUtils.getPropertyElseDefault("feedUrl", "");
        return text instanceof Lang.String && text.find("https://") == 0 ? text : null;
    }

    // Asks for the service, or stops it when there is no feed. Already asked for, it is left alone:
    // asking again would start its interval anew each time the face starts.
    function update() as Void {
        var registered = Background.getTemporalEventRegisteredTime();
        if (url() == null) {
            if (registered != null) {
                Background.deleteTemporalEvent();
            }
            AgendaStore.clear();
            return;
        }
        if (registered instanceof Time.Duration && registered.value() == INTERVAL) {
            return;
        }
        Background.registerForTemporalEvent(new Time.Duration(INTERVAL));
    }

}
