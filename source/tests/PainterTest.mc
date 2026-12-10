using Toybox.Graphics;
using Toybox.System;
using Toybox.Test;

import Toybox.Lang;


// The face drawn whole on this device's screen, into a bitmap: that nothing throws in any layout,
// hour format or scene, through a day whose events overlap, end and run past midnight.
(:test)
class PainterTest {

    static const MIDNIGHT = 29520000;

    static function day() as Array<AgendaEvent> {
        return Agenda.arrange([
            new AgendaEvent(MIDNIGHT - 60, MIDNIGHT + 45, AgendaEvent.TRAVEL, AgendaEvent.LOW, "Night train", "🚆 会議"),
            new AgendaEvent(MIDNIGHT + 570, MIDNIGHT + 690, AgendaEvent.FOCUS, AgendaEvent.HIGH, "会議", ""),
            new AgendaEvent(MIDNIGHT + 600, MIDNIGHT + 603, AgendaEvent.SPORT, AgendaEvent.LOW, "", "A description far too long for any of the rows of the box"),
            new AgendaEvent(MIDNIGHT + 601, MIDNIGHT + 780, AgendaEvent.MEETING, AgendaEvent.HIGH, "A title far too long for the row it is given", "x"),
            new AgendaEvent(MIDNIGHT + 1400, MIDNIGHT + 1500, AgendaEvent.PERSONAL, AgendaEvent.NORMAL, "Late", "")
        ] as Array<AgendaEvent>);
    }

    static function drawDay(logger as Test.Logger, kind as Number) as Void {
        var device = System.getDeviceSettings();
        var bitmap = Graphics.createBufferedBitmap({ :width => device.screenWidth, :height => device.screenHeight });
        var dc = (bitmap.get() as Graphics.BufferedBitmap).getDc();
        var round = device.screenShape == System.SCREEN_SHAPE_ROUND;
        var used = System.getSystemStats().usedMemory;
        for (var variant = 0; variant < 2; variant++) {
            var s = new Settings();
            s.layout = kind;
            s.twentyFour = variant == 0;
            s.padded = variant == 0;
            s.filled = variant == 1;
            s.titleOnly = variant == 1;
            s.gauge = variant;
            var painter = new Painter(new Layout(kind, device.screenWidth, device.screenHeight, round, true),
                new FontSet(kind, s.twentyFour), s);
            painter.setEvents(day());
            for (var m = 0; m < 1440; m += 43) {
                painter.draw(dc, MIDNIGHT + m, m, false);
                painter.draw(dc, MIDNIGHT + m, m, true);
            }
            logger.debug("layout " + kind + ": " + (System.getSystemStats().usedMemory - used) + " bytes for a painter and its events");
            painter.setEvents([] as Array<AgendaEvent>);
            painter.draw(dc, MIDNIGHT, 0, false);
        }
    }

    (:test)
    static function aHorizontalDayDraws(logger as Test.Logger) as Boolean {
        drawDay(logger, Layout.HORIZONTAL);
        return true;
    }

    (:test)
    static function aVerticalDayDraws(logger as Test.Logger) as Boolean {
        drawDay(logger, Layout.VERTICAL);
        return true;
    }

    (:test)
    static function aGaugeDayDraws(logger as Test.Logger) as Boolean {
        drawDay(logger, Layout.GAUGE);
        return true;
    }

    // The time's fonts: every digit as wide as the others, and the vertical four-digit time exactly
    // between the info text's edge and the margin from the line, within the advances' rounding (8.3).
    (:test)
    static function theTimeFillsItsRoom(logger as Test.Logger) as Boolean {
        var device = System.getDeviceSettings();
        var bitmap = Graphics.createBufferedBitmap({ :width => 16, :height => 16 });
        var dc = (bitmap.get() as Graphics.BufferedBitmap).getDc();
        var round = device.screenShape == System.SCREEN_SHAPE_ROUND;
        var l = new Layout(Layout.VERTICAL, device.screenWidth, device.screenHeight, round, true);
        var fonts = new FontSet(Layout.VERTICAL, true);
        for (var d = 0; d < 10; d++) {
            Test.assertEqual(dc.getTextWidthInPixels(d.toString(), fonts.hour), dc.getTextWidthInPixels("8", fonts.hour));
            Test.assertEqual(dc.getTextWidthInPixels(d.toString(), fonts.minute), dc.getTextWidthInPixels("8", fonts.minute));
        }
        var width = dc.getTextWidthInPixels("88", fonts.hour) + dc.getTextWidthInPixels("88", fonts.minute);
        var room = l.timeRight() - l.textX;
        logger.debug("the time is " + width + " wide in " + room + ", its size " + FontSet.sizeOf(fonts.hour));
        Test.assertMessage(width <= room + 0.5 && width > room - 5, "the widest time is " + width + " wide in " + room);
        return true;
    }

}
