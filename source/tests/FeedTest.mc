using Toybox.Application.Storage;
using Toybox.Test;

import Toybox.Lang;


// What comes from outside, and how it is kept.
(:test)
class FeedTest {

    static function answer(events as Object) as Dictionary {
        return { "v" => 1, "events" => events };
    }

    (:test)
    static function aFeedIsRead(logger as Test.Logger) as Boolean {
        var events = Feed.parse(answer([
            [29520570, 29520690, 1, 0, "Review", "Room 3.12"],
            [29520720, 29520770, 2, 2, "Lunch", ""]
        ])) as Array<Array>;
        Test.assertEqual(events.size(), 2);
        var first = AgendaEvent.listOf(events)[0];
        Test.assertEqual(first.start, 29520570);
        Test.assertEqual(first.end, 29520690);
        Test.assertEqual(first.type, AgendaEvent.FOCUS);
        Test.assertEqual(first.importance, AgendaEvent.HIGH);
        Test.assertEqual(first.title, "Review");
        Test.assertEqual(first.description, "Room 3.12");
        Test.assertEqualMessage((Feed.parse(answer([])) as Array).size(), 0, "an empty day is an answer");
        return true;
    }

    // A sign-in page, an older version or a broken answer is no feed: null, which keeps the events.
    (:test)
    static function whatIsNoFeedIsNull(logger as Test.Logger) as Boolean {
        Test.assertMessage(Feed.parse(null) == null, "nothing");
        Test.assertMessage(Feed.parse("<html>") == null, "a page");
        Test.assertMessage(Feed.parse({}) == null, "an empty dictionary");
        Test.assertMessage(Feed.parse({ "v" => 2, "events" => [] }) == null, "another version");
        Test.assertMessage(Feed.parse({ "v" => 1, "events" => "none" }) == null, "events that are no list");
        return true;
    }

    (:test)
    static function aBadEntryIsLeftOutAndABadFieldIsItsDefault(logger as Test.Logger) as Boolean {
        var events = Feed.parse(answer([
            "no entry", [1, 2], ["1", 2, 0, 0, "", ""], [20, 10, 0, 0, "backwards", ""],
            [10, 20, 9, -1, null, 7], null
        ])) as Array<Array>;
        Test.assertEqual(events.size(), 1);
        Test.assertEqualMessage(events[0].toString(), "[10, 20, 0, 1, , ]", "a meeting of normal importance, without texts");
        return true;
    }

    static function many(count as Number, title as String) as Array<Array> {
        var out = [] as Array<Array>;
        for (var i = 0; i < count; i++) {
            out.add([i, i + 1, 0, 1, title, title + title]);
        }
        return out;
    }

    (:test)
    static function aLongFeedIsCut(logger as Test.Logger) as Boolean {
        var long = "A title that is longer than any row of the info box can show";
        var events = Feed.parse(answer(many(40, long))) as Array<Array>;
        Test.assertEqual(events.size(), Feed.MOST);
        Test.assertEqual((events[0][4] as String).length(), Feed.TITLE);
        Test.assertEqual((events[0][5] as String).length(), Feed.DESCRIPTION);
        return true;
    }

    // The fullest feed, written and read back, and then a shorter one in the other set. What was in
    // storage is put back.
    (:test)
    static function theStoreReadsBackWhatWasWritten(logger as Test.Logger) as Boolean {
        var head = Storage.getValue(AgendaStore.HEAD);
        var full = Feed.parse(answer(many(40, "Zażółć gęślą jaźń, Zażółć gęślą jaźń 123"))) as Array<Array>;
        Test.assertMessage(AgendaStore.write(full), "new events are stored");
        Test.assertEqual(AgendaStore.read().toString(), full.toString());
        var first = (Storage.getValue(AgendaStore.HEAD) as Array<Number>)[0];
        Test.assertMessage(!AgendaStore.write(full), "the same events are not stored again");
        var short = Feed.parse(answer(many(3, "x"))) as Array<Array>;
        Test.assertMessage(AgendaStore.write(short), "other events are");
        Test.assertEqual(AgendaStore.read().toString(), short.toString());
        Test.assertNotEqualMessage((Storage.getValue(AgendaStore.HEAD) as Array<Number>)[0], first, "in the other set");
        if (head == null) {
            Storage.deleteValue(AgendaStore.HEAD);
        } else {
            Storage.setValue(AgendaStore.HEAD, head);
        }
        return true;
    }

    // Another address starts from nothing, texts included.
    (:test)
    static function anotherAddressForgetsTheOldOnesEvents(logger as Test.Logger) as Boolean {
        AgendaStore.restart("https://a.example/feed");
        AgendaStore.write(Feed.parse(answer(many(5, "x"))) as Array<Array>);
        AgendaStore.setStatus(200);
        Test.assertMessage(AgendaStore.isFrom("https://a.example/feed"), "the address the events came from");
        Test.assertMessage(!AgendaStore.isFrom("https://b.example/feed"), "not another");
        AgendaStore.restart("https://b.example/feed");
        Test.assertEqual(AgendaStore.read().size(), 0);
        Test.assertMessage(AgendaStore.status() == null, "no status");
        for (var i = 0; i < 12; i++) {
            Test.assertMessage(Storage.getValue(AgendaStore.key(0, i)) == null && Storage.getValue(AgendaStore.key(1, i)) == null, "key " + i);
        }
        AgendaStore.restart(null);
        Test.assertMessage(!AgendaStore.hasSource(), "no address");
        return true;
    }

    (:test)
    static function theMenuSaysHowTheFeedDoes(logger as Test.Logger) as Boolean {
        Test.assertEqual(SettingsMenu.calendarText(false, null), "Set its address on the phone");
        Test.assertEqual(SettingsMenu.calendarText(true, null), "Waiting for the first update");
        Test.assertMessage(SettingsMenu.calendarText(true, [29520000, 200]).find("Updated") == 0, "updated");
        Test.assertMessage(SettingsMenu.calendarText(true, [29520000, 404]).find("Error 404") == 0, "an error");
        Test.assertMessage(SettingsMenu.calendarText(true, [29520000, AgendaStore.NOT_A_FEED]).find("Not a calendar feed") == 0, "no feed");
        return true;
    }

}
