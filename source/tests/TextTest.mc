using Toybox.Test;

import Toybox.Lang;


(:test)
class TextTest {

    (:test)
    static function theHourFollowsTheSettings(logger as Test.Logger) as Boolean {
        Test.assertEqual(TimeText.hour(9 * 60 + 5, true, true), "09");
        Test.assertEqual(TimeText.hour(9 * 60 + 5, true, false), "9");
        Test.assertEqual(TimeText.hour(0, true, false), "0");
        Test.assertEqual(TimeText.hour(0, false, true), "12");
        Test.assertEqual(TimeText.hour(12 * 60, false, true), "12");
        Test.assertEqual(TimeText.hour(13 * 60, false, true), "01");
        Test.assertEqual(TimeText.hour(23 * 60, false, false), "11");
        Test.assertEqual(TimeText.minute(9 * 60 + 5), "05");
        Test.assertEqual(TimeText.meridiem(11 * 60 + 59), "AM");
        Test.assertEqual(TimeText.meridiem(12 * 60), "PM");
        return true;
    }

    (:test)
    static function anEventsTimes(logger as Test.Logger) as Boolean {
        Test.assertEqual(TimeText.ofEvent(570, true, true), "09:30");
        Test.assertEqual(TimeText.ofEvent(570, true, false), "9:30");
        Test.assertEqual(TimeText.ofEvent(840, false, true), "2:00 PM");
        Test.assertEqualMessage(TimeText.ofEvent(1440 + 30, true, true), "00:30", "past midnight");
        Test.assertEqualMessage(TimeText.ofEvent(-30, true, true), "23:30", "yesterday");
        Test.assertEqual(TimeText.until("14:00", 40), "until 14:00 · 40 min left");
        Test.assertEqual(TimeText.upcoming("14:30", 10), "14:30 · in 10 min");
        return true;
    }

    (:test)
    static function durations(logger as Test.Logger) as Boolean {
        Test.assertEqual(TimeText.duration(0), "1 min");
        Test.assertEqual(TimeText.duration(59), "59 min");
        Test.assertEqual(TimeText.duration(60), "1 h");
        Test.assertEqual(TimeText.duration(105), "1 h 45 min");
        return true;
    }

    (:test)
    static function textsAreMadeSafeForTheFonts(logger as Test.Logger) as Boolean {
        check("Lunch", "Lunch", true);
        check("  Zażółć\n gęślą  jaźń ", "Zażółć gęślą jaźń", true);
        check("🏃 Run 🏁", "Run", true);
        check("A → B", "A B", true);
        check("Ραντεβού, встреча", "Ραντεβού, встреча", true);
        check("1‑on‑1", "1-on-1", true);
        check("🎉", "", true);
        check("会議", "会議", false);
        check("", "", true);
        return true;
    }

    static function check(text as String, want as String, known as Boolean) as Void {
        var got = Glyphs.clean(text);
        Test.assertEqualMessage(got[0], want, "the text of '" + text + "'");
        Test.assertEqualMessage(got[1], known, "whether the fonts can draw '" + text + "'");
    }

    // A measure of one pixel a character.
    function count(text as String) as Number {
        return text.length();
    }

    (:test)
    static function aLongTextIsCutWithAnEllipsis(logger as Test.Logger) as Boolean {
        var measure = new TextTest().method(:count);
        Test.assertEqual(Glyphs.fit("Standup", 7, measure), "Standup");
        Test.assertEqual(Glyphs.fit("Standup", 6, measure), "Stand…");
        Test.assertEqualMessage(Glyphs.fit("Vendor call", 8, measure), "Vendor…", "no space before the ellipsis");
        Test.assertEqualMessage(Glyphs.fit("Standup", 0, measure), "S…", "at least a letter");
        return true;
    }

    // A glyph the font lacks is measured at a plausible width without a word, so the characters the
    // face writes itself are held to the fonts' set.
    (:test)
    static function theFacesOwnCharactersAreInTheFonts(logger as Test.Logger) as Boolean {
        var chars = "until 2:00 PM · 1 h 45 min left… No event description".toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            Test.assertMessage(Glyphs.isKnown(chars[i].toNumber()), "'" + chars[i] + "' is in the event fonts");
        }
        return true;
    }

}
