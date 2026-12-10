using Toybox.Graphics;
using Toybox.System;
using Toybox.WatchUi;

import Toybox.Lang;


// The watch face: it picks the scene, keeps the painter that draws it, and makes a new one when a
// setting changes. Named after its role rather than View: a class that extended an app's own View
// overflows the stack in its initialiser (wkusnierczyk/garmin-heartrate-time#33).
class Face extends WatchUi.WatchFace {

    private var _asleep as Boolean = false;
    private var _painter as Painter? = null;
    // The events on the painter, and whether they are out of date.
    private var _stale as Boolean = true;
    // The local midnight they were read for: the development build's day moves with it.
    private var _midnight as Number = 0;

    function initialize() {
        WatchFace.initialize();
    }

    function settingsChanged() as Void {
        _painter = null;
    }

    function eventsChanged() as Void {
        _stale = true;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.clearClip();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (Now.isOff()) {
            return;
        }
        var painter = _painter;
        if (painter == null) {
            // Let go of the old painter's fonts before loading others.
            painter = _makePainter(dc);
            _painter = painter;
            _stale = true;
        }
        var now = Now.minutes();
        var minuteOfDay = Now.minuteOfDay();
        if (_stale || now - minuteOfDay != _midnight) {
            painter.setEvents(Agenda.arrange(Now.events()));
            _midnight = now - minuteOfDay;
            _stale = false;
        }
        painter.draw(dc, now, minuteOfDay, Now.isLowPower(_asleep));
    }

    private function _makePainter(dc as Graphics.Dc) as Painter {
        var settings = Settings.read();
        var round = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
        return new Painter(
            new Layout(settings.layout, dc.getWidth(), dc.getHeight(), round, settings.labels),
            new FontSet(settings.layout == Layout.VERTICAL, settings.twentyFour),
            settings);
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        WatchUi.requestUpdate();
    }

}
