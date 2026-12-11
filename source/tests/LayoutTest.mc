using Toybox.Test;

import Toybox.Lang;


// The layout against the design simulator: the numbers are what design/demo/simulator.html draws with
// on its example day at 13:20, recorded from its canvas calls.
(:test)
class LayoutTest {

    static function near(logger as Test.Logger, what as String, got as Numeric, want as Numeric) as Void {
        if ((got - want).abs() > 0.02) {
            logger.error(what + ": " + got + ", the simulator has " + want);
            Test.assertMessage(false, what + " " + got + " is not " + want);
        }
    }

    // want: the line's across, start, now and end; the text edge; "Hiring panel"'s bar (14:30 to
    // 16:00); the second lane's bar's length, "Vendor call"'s.
    static function check(logger as Test.Logger, l as Layout, want as Array<Float>) as Void {
        var bar = l.bar(70, 160, 0);
        var second = l.bar(-5, 40, 1);
        var got = [l.lineAt, l.lineStart, l.along(0), l.lineEnd, l.textX, bar[0], bar[1], bar[2], bar[3],
            l.kind == Layout.VERTICAL ? second[2] : second[3]];
        var names = ["line", "start", "now", "end", "text", "bar x", "bar y", "bar width", "bar height", "lane 2"];
        for (var i = 0; i < got.size(); i++) {
            near(logger, l.width + "x" + l.height + " " + names[i], got[i], want[i]);
        }
    }

    (:test)
    static function horizontalMatchesTheSimulator(logger as Test.Logger) as Boolean {
        check(logger, new Layout(Layout.HORIZONTAL, 454, 454, true, true),
            [249.7f, 34.05f, 106.41f, 419.95f, 101.47f, 162.68f, 165.71f, 72.36f, 74.91f, 56.75f]);
        check(logger, new Layout(Layout.HORIZONTAL, 416, 416, true, true),
            [228.8f, 31.2f, 97.5f, 384.8f, 92.97f, 149.07f, 151.84f, 66.3f, 68.64f, 52.0f]);
        check(logger, new Layout(Layout.HORIZONTAL, 448, 486, false, true),
            [267.3f, 33.6f, 105.0f, 414.4f, 31.58f, 160.53f, 177.39f, 71.4f, 80.95f, 63.03f]);
        return true;
    }

    (:test)
    static function verticalMatchesTheSimulator(logger as Test.Logger) as Boolean {
        check(logger, new Layout(Layout.VERTICAL, 416, 416, true, true),
            [230.88f, 247.52f, 220.06f, 41.6f, 75.65f, 239.2f, 146.85f, 85.35f, 41.18f, 68.71f]);
        check(logger, new Layout(Layout.VERTICAL, 448, 486, false, true),
            [248.64f, 289.17f, 257.09f, 48.6f, 31.58f, 257.6f, 171.56f, 180.53f, 48.11f, 162.61f]);
        return true;
    }

    (:test)
    static function theTimeFollowsTheNowDotAndKeepsItsMargin(logger as Test.Logger) as Boolean {
        var l = new Layout(Layout.VERTICAL, 416, 416, true, true);
        near(logger, "the time's middle", l.timeCentre(124, 55), 220.06f);
        near(logger, "its right edge", l.timeRight(), 230.88f - 31.2f);
        near(logger, "horizontal, its box's middle", new Layout(Layout.HORIZONTAL, 416, 416, true, true).timeCentre(134, 59), 106.08f);
        return true;
    }

    // Every size is a share of the screen: at twice the size everything is twice as large.
    (:test)
    static function everythingScales(logger as Test.Logger) as Boolean {
        for (var kind = 0; kind < 2; kind++) {
            var a = new Layout(kind, 227, 227, true, false);
            var b = new Layout(kind, 454, 454, true, false);
            near(logger, "text edge", b.textX, 2 * a.textX);
            near(logger, "line", b.lineAt, 2 * a.lineAt);
            near(logger, "bar end", b.barEnd, 2 * a.barEnd);
            near(logger, "info box", b.infoWidth, 2 * a.infoWidth);
        }
        return true;
    }

    // On every screen: the bars end inside the bezel at both ends of the line, the info box's corners
    // are inside it, and the window's ends are the line's.
    (:test)
    static function everythingIsOnEveryScreen(logger as Test.Logger) as Boolean {
        var screens = [[320, 360], [448, 486], [360, 360], [390, 390], [416, 416], [454, 454], [466, 466]] as Array<[Number, Number]>;
        for (var i = 0; i < screens.size(); i++) {
            var w = screens[i][0];
            var h = screens[i][1];
            var round = w == h;
            for (var kind = 0; kind < 2; kind++) {
                for (var labels = 0; labels < 2; labels++) {
                    var l = new Layout(kind, w, h, round, labels == 1);
                    near(logger, "before the window", l.along(-1000), l.lineStart);
                    near(logger, "after the window", l.along(1000), l.lineEnd);
                    var name = w + "x" + h + " layout " + kind;
                    inside(name + " first bar", l, l.bar(-90, -60, 0));
                    inside(name + " last bar", l, l.bar(360, 400, 0));
                    inside(name + " info box", l, [l.infoX, l.infoY, l.infoWidth, l.infoHeight]);
                    Test.assertMessage(l.barEnd > l.laneStart(2), name + " has room for three lanes");
                    var deep = l.bar(0, 60, 9);
                    var shallow = l.bar(0, 60, 0);
                    near(logger, name + ", the tenth lane ends where the first does",
                        kind == Layout.VERTICAL ? deep[0] + deep[2] : deep[1],
                        kind == Layout.VERTICAL ? shallow[0] + shallow[2] : shallow[1]);
                }
            }
        }
        return true;
    }

    static function inside(name as String, l as Layout, box as [Float, Float, Float, Float]) as Void {
        for (var i = 0; i < 4; i++) {
            var x = box[0] + (i % 2) * box[2];
            var y = box[1] + (i / 2) * box[3];
            var on = l.round
                ? (x - l.cx) * (x - l.cx) + (y - l.cy) * (y - l.cy) <= l.cx * l.cx
                : x >= 0 && x <= l.width && y >= 0 && y <= l.height;
            if (!on) {
                Test.assertMessage(false, name + ": corner " + x + ", " + y + " is off the screen");
            }
        }
    }

    // A very short event still shows: 0.5 % of the screen, growing from its start in both layouts.
    (:test)
    static function aShortEventHasAMinimumThickness(logger as Test.Logger) as Boolean {
        var h = new Layout(Layout.HORIZONTAL, 454, 454, true, true);
        near(logger, "width", h.bar(60, 61, 0)[2], 2.27f);
        near(logger, "left", h.bar(60, 61, 0)[0], h.along(60));
        var v = new Layout(Layout.VERTICAL, 454, 454, true, true);
        var bar = v.bar(60, 61, 0);
        near(logger, "height", bar[3], 2.27f);
        near(logger, "bottom", bar[1] + bar[3], v.along(60));
        return true;
    }

}
