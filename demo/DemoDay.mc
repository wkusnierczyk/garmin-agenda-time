import Toybox.Lang;


// The simulator's example events (EXAMPLE in design/demo/simulator.html), for the development build
// and for captures. Not on a store edition's path.
module DemoDay {

    // midnight is the day's local midnight, in minutes since 1970.
    function events(midnight as Number) as Array<AgendaEvent> {
        var day = [
            [435, 470, AgendaEvent.SPORT, AgendaEvent.NORMAL, "Run", "Easy 6 km loop"],
            [540, 555, AgendaEvent.MEETING, AgendaEvent.NORMAL, "Standup", "Team sync, blockers first"],
            [570, 690, AgendaEvent.FOCUS, AgendaEvent.HIGH, "Architecture review", "Event pipeline redesign, room 3.12"],
            [720, 770, AgendaEvent.PERSONAL, AgendaEvent.LOW, "Lunch", ""],
            [780, 810, AgendaEvent.MEETING, AgendaEvent.NORMAL, "1:1", "Career plan and Q4 goals"],
            [795, 840, AgendaEvent.MEETING, AgendaEvent.HIGH, "Vendor call", "Contract renewal, pricing tiers. Bring usage numbers."],
            [870, 960, AgendaEvent.MEETING, AgendaEvent.HIGH, "Hiring panel", "Staff engineer, system design round"],
            [1000, 1040, AgendaEvent.TRAVEL, AgendaEvent.NORMAL, "Train home", "S-Bahn, platform 7"],
            [1080, 1140, AgendaEvent.SPORT, AgendaEvent.NORMAL, "Gym", "Upper body and battle ropes"],
            [1170, 1260, AgendaEvent.PERSONAL, AgendaEvent.LOW, "Dinner", "Family dinner"]
        ] as Array<[Number, Number, Number, Number, String, String]>;
        var out = [] as Array<AgendaEvent>;
        for (var i = 0; i < day.size(); i++) {
            var e = day[i];
            out.add(new AgendaEvent(midnight + e[0], midnight + e[1], e[2], e[3], e[4], e[5]));
        }
        return out;
    }

    // The fullest day a feed can bring (Feed.mc): 24 events from 7:00 on, each overlapping the next
    // two, with the longest texts. For the device gate, which needs the face's heaviest scene.
    function full(midnight as Number) as Array<AgendaEvent> {
        var out = [] as Array<AgendaEvent>;
        for (var i = 0; i < 24; i++) {
            var start = midnight + 420 + 37 * i;
            out.add(new AgendaEvent(start, start + 95, i % 5, i % 3, "Przegląd architektury systemu zdarzeń 12",
                "Zażółć gęślą jaźń, a potem omówienie wyników i plan na jutro"));
        }
        return out;
    }

}
