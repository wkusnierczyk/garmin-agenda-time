import Toybox.Lang;


// source/Now.mc's functions on a frozen moment, for captures (graphics.jungle).
module Now {

    // A midnight, in minutes since 1970, that is a multiple of the always-on scene's four-minute
    // cycle (Face.mc).
    const MIDNIGHT = 29520000;

    function minutes() as Number {
        return MIDNIGHT + Frame.MINUTE_OF_DAY;
    }

    function minuteOfDay() as Number {
        return Frame.MINUTE_OF_DAY;
    }

    function localMinute(minutes as Number) as Number {
        return (minutes - MIDNIGHT + 1440) % 1440;
    }

    function nextMidnight(now as Number, minuteOfDay as Number) as Number {
        return MIDNIGHT + 1440;
    }

    function isLowPower(asleep as Boolean) as Boolean {
        return Frame.ALWAYS_ON;
    }

    function isOff() as Boolean {
        return false;
    }

    function events() as Array<AgendaEvent> {
        if (!Frame.EVENTS) {
            return [] as Array<AgendaEvent>;
        }
        return Frame.FULL ? DemoDay.full(MIDNIGHT) : DemoDay.events(MIDNIGHT);
    }

}
