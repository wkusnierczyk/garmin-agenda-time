using Toybox.Test;

import Toybox.Lang;


(:test)
class SettingsTest {

    // The defaults of DESIGN.md 10, which a missing or senseless value reads as. The properties' own
    // values are not asserted: the simulator keeps the table across runs.
    (:test)
    static function aColorThatIsNoneReadsAsItsDefault(logger as Test.Logger) as Boolean {
        Test.assertEqual(Settings.color("noSuchColor", 0x123456), 0x123456);
        Test.assertEqualMessage(Settings.color("settingsSchema", 0x123456), 0x123456, "a number is not a color's text");
        return true;
    }

    (:test)
    static function anEventsColorFollowsTheSetting(logger as Test.Logger) as Boolean {
        var s = new Settings();
        var event = new AgendaEvent(0, 10, AgendaEvent.SPORT, AgendaEvent.LOW, "Run", "");
        Test.assertEqual(s.ofEvent(event), 0xFF5A4E);
        s.colorBy = Settings.BY_IMPORTANCE;
        Test.assertEqual(s.ofEvent(event), 0x2E7480);
        s.colorBy = Settings.UNIFORM;
        Test.assertEqual(s.ofEvent(event), 0x3FC1D9);
        return true;
    }

    (:test)
    static function theMinutesColorFollowsTheSetting(logger as Test.Logger) as Boolean {
        var s = new Settings();
        var event = new AgendaEvent(0, 10, AgendaEvent.MEETING, AgendaEvent.LOW, "1:1", "");
        Test.assertEqual(s.ofMinutes(event), 0x3D8BFF);
        Test.assertEqualMessage(s.ofMinutes(null), Colors.FREE, "free");
        s.minutes = Settings.MINUTES_FREE;
        Test.assertEqual(s.ofMinutes(event), Colors.FREE);
        s.minutes = Settings.MINUTES_CUSTOM;
        s.minutesColor = 0x00FF00;
        Test.assertEqual(s.ofMinutes(event), 0x00FF00);
        Test.assertEqualMessage(s.ofNow(event), 0x3D8BFF, "the now dot keeps the event's");
        return true;
    }

}
