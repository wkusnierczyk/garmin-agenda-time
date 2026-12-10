using Toybox.Math;
using Toybox.Test;

import Toybox.Lang;


// The gauge's ring against the design simulator: its numbers are what design/demo/simulator.html draws
// at 416 px, recorded from its canvas calls at 13:20.
(:test)
class GaugeTest {

    (:test)
    static function theRingMatchesTheSimulator(logger as Test.Logger) as Boolean {
        var g = new Gauge(416, 416);
        g.showDay(7, 22, 800);
        LayoutTest.near(logger, "track", g.track, 163.028f);
        // The simulator's angles count from 3 o'clock.
        LayoutTest.near(logger, "start", g.angle(g.from) + 1.5 * Math.PI, 2.3562f);
        LayoutTest.near(logger, "hand", g.angle(g.hand) + 1.5 * Math.PI, 4.3459f);
        LayoutTest.near(logger, "end", g.angle(g.to) + 1.5 * Math.PI, 7.0686f);
        var label = g.track - 19.0f * 416 / 454;
        LayoutTest.near(logger, "the 09 label's x", g.x(label, g.angle(540 - 800)), 64.17f);
        LayoutTest.near(logger, "the 09 label's y", g.y(label, g.angle(540 - 800)), 230.78f);
        var l = new Layout(Layout.GAUGE, 416, 416, true, true);
        LayoutTest.near(logger, "text edge", l.textX, 111.90f);
        LayoutTest.near(logger, "the time's middle", l.timeCentre(124, 55), 141.44f);
        return true;
    }

    (:test)
    static function theHandWaitsAtTheEndsOfTheDay(logger as Test.Logger) as Boolean {
        var g = new Gauge(454, 454);
        g.showDay(7, 22, 6 * 60);
        LayoutTest.near(logger, "before the day", g.angle(g.hand), -0.75 * Math.PI);
        g.showDay(7, 22, 23 * 60);
        LayoutTest.near(logger, "after the day", g.angle(g.hand), 0.75 * Math.PI);
        g.showDay(7, 22, 14 * 60 + 30);
        LayoutTest.near(logger, "half way through it", g.angle(g.hand), 0);
        g.showDay(20, 8, 20 * 60);
        Test.assertEqualMessage(g.to - g.from, 60, "a day that ends before it starts is an hour");
        g.showAroundNow();
        LayoutTest.near(logger, "rotating", g.angle(0), 0);
        LayoutTest.near(logger, "rotating, 6 h ago", g.angle(-360), -0.75 * Math.PI);
        LayoutTest.near(logger, "rotating, 6 h ahead", g.angle(360), 0.75 * Math.PI);
        return true;
    }

    // A watch fills a polygon of at most 64 points; every piece of a whole gauge keeps to that, stays
    // in its ring and covers its angles.
    (:test)
    static function aLongEventIsDrawnInPieces(logger as Test.Logger) as Boolean {
        var g = new Gauge(454, 454);
        var span = g.span(-360, 360);
        var pieces = Gauge.pieces(span[0], span[1]);
        LayoutTest.near(logger, "the first piece's start", pieces[0][0], span[0]);
        LayoutTest.near(logger, "the last piece's end", pieces[pieces.size() - 1][1], span[1]);
        for (var i = 0; i < pieces.size(); i++) {
            if (i > 0) {
                Test.assertMessage(pieces[i][0] < pieces[i - 1][1], "each piece reaches into the next");
            }
            var points = g.outline(g.inner, g.outer, span[0], span[1], 5.9f, pieces[i][0], pieces[i][1]);
            Test.assertMessage(points.size() <= 64, points.size() + " points");
            for (var j = 0; j < points.size(); j++) {
                var dx = points[j][0] - g.cx;
                var dy = points[j][1] - g.cy;
                var radius = Math.sqrt(dx * dx + dy * dy);
                if (radius < g.inner - 0.1 || radius > g.outer + 0.1) {
                    Test.assertMessage(false, "a point at radius " + radius);
                }
            }
        }
        return true;
    }

    (:test)
    static function aLaneIsNeverThinnerThanFourPixels(logger as Test.Logger) as Boolean {
        var g = new Gauge(454, 454);
        LayoutTest.near(logger, "lane 0", g.laneEdge(0), g.inner);
        LayoutTest.near(logger, "lane 1", g.laneEdge(1), g.inner + 18.16f);
        LayoutTest.near(logger, "lane 5", g.laneEdge(5), g.outer - 4.0f);
        var span = g.span(0, 1);
        Test.assertMessage((span[1] - span[0]) * (g.inner + g.outer) / 2 >= 2.26, "a short event still shows");
        return true;
    }

    // The info box and the time keep inside the content circle on every screen.
    (:test)
    static function theCentreIsInsideTheRing(logger as Test.Logger) as Boolean {
        var screens = [[320, 360], [448, 486], [360, 360], [390, 390], [416, 416], [454, 454], [466, 466]] as Array<[Number, Number]>;
        for (var i = 0; i < screens.size(); i++) {
            var w = screens[i][0];
            var h = screens[i][1];
            var l = new Layout(Layout.GAUGE, w, h, w == h, true);
            var inside = new Gauge(w, h).track - 27.0f * l.scale;
            for (var k = 0; k < 4; k++) {
                var dx = l.infoX + (k % 2) * l.infoWidth - l.cx;
                var dy = l.infoY + (k / 2) * l.infoHeight - l.cy;
                Test.assertMessage(dx * dx + dy * dy <= inside * inside, w + "x" + h + ": the info box's corner " + k);
            }
        }
        return true;
    }

}
