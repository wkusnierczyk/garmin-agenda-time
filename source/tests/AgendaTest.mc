using Toybox.Test;

import Toybox.Lang;


(:test)
class AgendaTest {

    static function event(start as Number, end as Number, importance as Number, title as String) as AgendaEvent {
        return new AgendaEvent(start, end, AgendaEvent.MEETING, importance, title, "");
    }

    static function titles(events as Array<AgendaEvent>) as String {
        var out = "";
        for (var i = 0; i < events.size(); i++) {
            out += events[i].title + events[i].lane + " ";
        }
        return out;
    }

    (:test)
    static function eventsAreSortedAndEmptyOnesLeftOut(logger as Test.Logger) as Boolean {
        var events = Agenda.arrange([
            event(300, 360, 1, "c"), event(100, 100, 1, "empty"), event(50, 40, 1, "backwards"),
            event(100, 200, 1, "a"), event(200, 300, 1, "b")
        ] as Array<AgendaEvent>);
        Test.assertEqual(titles(events), "a0 b0 c0 ");
        return true;
    }

    // The first lane free at the event's start; of two that start together the longer is first.
    (:test)
    static function overlapsTakeTheFirstFreeLane(logger as Test.Logger) as Boolean {
        Test.assertEqual(titles(Agenda.arrange([
            event(0, 30, 1, "short"), event(0, 60, 1, "long"), event(30, 50, 1, "reuses"),
            event(40, 90, 1, "third"), event(60, 70, 1, "first again")
        ] as Array<AgendaEvent>)), "long0 short1 reuses1 third2 first again0 ");
        return true;
    }

    (:test)
    static function currentIsTheMostImportantThenTheLatest(logger as Test.Logger) as Boolean {
        var events = Agenda.arrange([
            event(0, 100, AgendaEvent.NORMAL, "early"), event(10, 100, AgendaEvent.NORMAL, "late"),
            event(20, 60, AgendaEvent.HIGH, "high"), event(30, 100, AgendaEvent.LOW, "low")
        ] as Array<AgendaEvent>);
        Test.assertEqual((Agenda.current(events, 5) as AgendaEvent).title, "early");
        Test.assertEqual((Agenda.current(events, 15) as AgendaEvent).title, "late");
        Test.assertEqual((Agenda.current(events, 20) as AgendaEvent).title, "high");
        Test.assertEqualMessage((Agenda.current(events, 60) as AgendaEvent).title, "late", "an event ends at its end");
        Test.assertMessage(Agenda.current(events, 100) == null, "nothing after the last");
        Test.assertMessage(Agenda.current([] as Array<AgendaEvent>, 0) == null, "nothing on an empty day");
        return true;
    }

    (:test)
    static function nextIsTheFirstToStartAfterNowAndBeforeTheDayEnds(logger as Test.Logger) as Boolean {
        var events = Agenda.arrange([event(100, 200, 1, "a"), event(300, 400, 1, "b")] as Array<AgendaEvent>);
        Test.assertEqual((Agenda.next(events, 99, 1440) as AgendaEvent).title, "a");
        Test.assertEqualMessage((Agenda.next(events, 100, 1440) as AgendaEvent).title, "b", "one that starts now is in progress");
        Test.assertMessage(Agenda.next(events, 100, 300) == null, "tomorrow's is not this day's next");
        Test.assertMessage(Agenda.next(events, 300, 1440) == null, "none after the last");
        return true;
    }

}
