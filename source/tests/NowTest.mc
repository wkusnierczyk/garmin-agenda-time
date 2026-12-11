using Toybox.Test;
using Toybox.Time;

import Toybox.Lang;


(:test)
class NowTest {

    // On this device's clock, whatever its zone: the local minute of now is the clock's, and the next
    // midnight is a local midnight, after now and no more than a 25-hour day away.
    (:test)
    static function theNextMidnightIsOne(logger as Test.Logger) as Boolean {
        var now = Now.minutes();
        var minute = Now.minuteOfDay();
        var local = Now.localMinute(now);
        Test.assertMessage((local - minute).abs() <= 1 || (local - minute).abs() == 1439, local + " is the clock's " + minute);
        var midnight = Now.nextMidnight(now, local);
        Test.assertEqual(Now.localMinute(midnight), 0);
        Test.assertMessage(midnight > now && midnight - now <= 1500, (midnight - now) + " minutes to midnight");
        return true;
    }

}
