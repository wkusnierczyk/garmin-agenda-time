using Toybox.System;
using Toybox.Time;

import Toybox.Lang;


// The one place the face reads what a capture must fix: the moment, the power mode and the events. A
// capture build leaves these out (graphics.jungle) and brings its own from capture/Now.mc, with the
// same functions on a frozen moment; a build with neither, or both, does not compile.
module Now {

    // Minutes since 1970.
    (:live)
    function minutes() as Number {
        return Time.now().value() / 60;
    }

    // Minutes after the local midnight.
    (:live)
    function minuteOfDay() as Number {
        var clock = System.getClockTime();
        return clock.hour * 60 + clock.min;
    }

    // Whether to draw the always-on scene. The sleep callbacks alone are not enough: a watch updates
    // the face in always-on before it calls onEnterSleep (wkusnierczyk/garmin-matrix-time#191).
    (:live)
    function isLowPower(asleep as Boolean) as Boolean {
        return asleep || System.getDisplayMode() != System.DISPLAY_MODE_HIGH_POWER;
    }

    // The display is off: nothing may be drawn, since what is drawn shows
    // (wkusnierczyk/garmin-matrix-time#212).
    (:live)
    function isOff() as Boolean {
        return System.getDisplayMode() == System.DISPLAY_MODE_OFF;
    }

    // The events the watch has (AgendaStore).
    (:live :store)
    function events() as Array<AgendaEvent> {
        return AgendaEvent.listOf(AgendaStore.read());
    }

    // The development build shows the simulator's example day, every day, until there is a feed.
    (:live :dev)
    function events() as Array<AgendaEvent> {
        return FeedSchedule.url() != null
            ? AgendaEvent.listOf(AgendaStore.read())
            : DemoDay.events(minutes() - minuteOfDay());
    }

}
