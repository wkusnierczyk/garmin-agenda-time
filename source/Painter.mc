using Toybox.Graphics;
using Toybox.Math;

import Toybox.Lang;


// Draws the face, awake (DESIGN.md 4 to 6) and always on (9.4), from a layout, the settings and the
// events. The info box's texts are fitted once a minute, the rest is cheap enough to work out at each
// update. No state of the screen's is kept.
class Painter {

    // Where the simulator's canvas puts a text's baseline, in ems: below its middle and below its top,
    // from the typefaces' own metrics.
    private static const MIDDLE = 0.3075f;
    private static const TOP = 0.8077f;

    // The always-on scene's four places, a minute each, at the 454 px reference (9.4).
    private static const SHIFT_X = [0, 2, 0, -2] as Array<Number>;
    private static const SHIFT_Y = [0, 0, 2, 0] as Array<Number>;

    private var _layout as Layout;
    private var _fonts as FontSet;
    private var _settings as Settings;
    private var _scale as Float;

    private var _events as Array<AgendaEvent> = [] as Array<AgendaEvent>;
    private var _now as Number = -1;
    private var _minuteOfDay as Number = 0;
    private var _current as AgendaEvent? = null;
    private var _shown as AgendaEvent? = null;
    // The info box's rows as they are drawn: each a text that fits and its font.
    private var _rows as Array<[String, Graphics.FontType]> = [] as Array<[String, Graphics.FontType]>;

    // The font the rows are being measured in (_width).
    private var _measured as Graphics.FontType = Graphics.FONT_XTINY;
    private var _dc as Graphics.Dc? = null;

    // The always-on shift, in pixels; zero awake.
    private var _dx as Number = 0;
    private var _dy as Number = 0;

    function initialize(layout as Layout, fonts as FontSet, settings as Settings) {
        _layout = layout;
        _fonts = fonts;
        _settings = settings;
        _scale = layout.scale;
    }

    // events as Agenda.arrange returns them.
    function setEvents(events as Array<AgendaEvent>) as Void {
        _events = events;
        _now = -1;
    }

    function draw(dc as Graphics.Dc, now as Number, minuteOfDay as Number, alwaysOn as Boolean) as Void {
        _dx = alwaysOn ? Math.round(SHIFT_X[now % 4] * _scale).toNumber() : 0;
        _dy = alwaysOn ? Math.round(SHIFT_Y[now % 4] * _scale).toNumber() : 0;
        if (now != _now || minuteOfDay != _minuteOfDay) {
            _now = now;
            _minuteOfDay = minuteOfDay;
            _current = Agenda.current(_events, now);
            _shown = _current != null ? _current : Agenda.next(_events, now, now - minuteOfDay + 1440);
            _dc = dc;
            _rows = _fitRows();
            _dc = null;
        }
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        _drawLine(dc, alwaysOn);
        if (!alwaysOn) {
            _drawHours(dc);
        }
        for (var i = 0; i < _events.size(); i++) {
            _drawEvent(dc, _events[i], alwaysOn);
        }
        _drawInfo(dc, alwaysOn);
        _drawNow(dc, alwaysOn);
        _drawTime(dc, alwaysOn);
    }

    // The timeline (5) ---------------------------------------------------------------------------

    private function _drawLine(dc as Graphics.Dc, alwaysOn as Boolean) as Void {
        var now = _layout.along(0);
        if (alwaysOn) {
            _segment(dc, _layout.lineStart, _layout.lineEnd, 1.0f, Colors.ALWAYS_ON_LINE);
            return;
        }
        var thick = 0.007f * 454.0f * _scale;
        _segment(dc, _layout.lineStart, now, thick, Colors.PAST);
        _segment(dc, now, _layout.lineEnd, thick, Colors.LINE_AHEAD);
    }

    // A length of the line with round caps, which add half its width at each end.
    private function _segment(dc as Graphics.Dc, from as Float, to as Float, thick as Float, color as Number) as Void {
        var low = (from < to ? from : to) - thick / 2;
        var length = (to - from).abs().toFloat() + thick;
        var across = _layout.lineAt - thick / 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (_layout.kind == Layout.VERTICAL) {
            _box(dc, across, low, thick, length, thick / 2);
        } else {
            _box(dc, low, across, length, thick, thick / 2);
        }
    }

    // The hours in the window: a tick at each, a label at every third (5.3).
    private function _drawHours(dc as Graphics.Dc) as Void {
        if (!_settings.ticks && !_settings.labels) {
            return;
        }
        var vertical = _layout.kind == Layout.VERTICAL;
        var first = _minuteOfDay - Layout.BEHIND[_layout.kind];
        var last = _minuteOfDay + Layout.AHEAD;
        var line = _layout.lineAt;
        // The first whole hour in the window; the sum keeps the division clear of negative numbers.
        for (var h = (first + 1440 + 59) / 60 - 24; h * 60 <= last; h++) {
            var ahead = h * 60 - _minuteOfDay;
            var at = _layout.along(ahead);
            var labeled = (h + 24) % 3 == 0;
            if (_settings.ticks) {
                dc.setColor(ahead < 0 ? Colors.PAST : Colors.TICK, Graphics.COLOR_TRANSPARENT);
                var thick = 1.5f * _scale;
                var length = ((labeled ? 9 : 5) - 2) * _scale;
                if (vertical) {
                    _bar(dc, line - 2.0f * _scale - length, at - thick / 2, length, thick);
                } else {
                    _bar(dc, at - thick / 2, line + 2.0f * _scale, thick, length);
                }
            }
            if (_settings.labels && labeled) {
                dc.setColor(ahead < 0 ? Colors.LABEL_PAST : Colors.LABEL, Graphics.COLOR_TRANSPARENT);
                var text = ((h + 24) % 24).format("%02d");
                var size = 12.0f * _scale;
                if (vertical) {
                    _text(dc, text, _fonts.label, line - 12.0f * _scale, at + MIDDLE * size, Graphics.TEXT_JUSTIFY_RIGHT);
                } else {
                    _text(dc, text, _fonts.label, at, line + 13.0f * _scale + TOP * size, Graphics.TEXT_JUSTIFY_CENTER);
                }
            }
        }
    }

    private function _drawEvent(dc as Graphics.Dc, event as AgendaEvent, alwaysOn as Boolean) as Void {
        var from = event.start - _now;
        var to = event.end - _now;
        var past = event.isPast(_now);
        if (to <= -Layout.BEHIND[_layout.kind] || from >= Layout.AHEAD || (alwaysOn && past)) {
            return;
        }
        var bar = _layout.bar(from, to, event.lane);
        var x = bar[0];
        var y = bar[1];
        var w = bar[2];
        var h = bar[3];
        var thick = _layout.kind == Layout.VERTICAL ? h : w;
        var corner = 0.013f * 454.0f * _scale;
        corner = corner < thick / 2 ? corner : thick / 2;
        var color = _settings.ofEvent(event);
        if (alwaysOn) {
            dc.setColor(Colors.dim(color, Colors.OUTLINE), Graphics.COLOR_TRANSPARENT);
            _outline(dc, x, y, w, h, corner);
            return;
        }
        // The black keyline keeps touching and overlapping bars apart (5.4).
        var key = 1.5f * _scale;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        _box(dc, x - key, y - key, w + 2 * key, h + 2 * key, corner + key);
        dc.setColor(past ? Colors.PAST : color, Graphics.COLOR_TRANSPARENT);
        _box(dc, x, y, w, h, corner);
        if (!event.isCurrent(_now)) {
            return;
        }
        // The elapsed part, from the start to now, dimmed: the same bar, clipped at now.
        var now = _layout.along(0);
        dc.setColor(Colors.dim(color, Colors.ELAPSED), Graphics.COLOR_TRANSPARENT);
        if (_layout.kind == Layout.VERTICAL) {
            _clip(dc, x, now, w, y + h - now);
        } else {
            _clip(dc, x, y, now - x, h);
        }
        _box(dc, x, y, w, h, corner);
        dc.clearClip();
    }

    private function _drawNow(dc as Graphics.Dc, alwaysOn as Boolean) as Void {
        var now = _layout.along(0);
        var vertical = _layout.kind == Layout.VERTICAL;
        var x = Math.round(vertical ? _layout.lineAt : now).toNumber() + _dx;
        var y = Math.round(vertical ? now : _layout.lineAt).toNumber() + _dy;
        var radius = 0.013f * 454.0f * _scale;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, Math.round(radius + 1.5f * _scale));
        dc.setColor(_settings.ofNow(_current), Graphics.COLOR_TRANSPARENT);
        if (alwaysOn) {
            dc.setPenWidth(1);
            dc.drawCircle(x, y, Math.round(radius));
        } else {
            dc.fillCircle(x, y, Math.round(radius));
        }
    }

    // The info box (6) ---------------------------------------------------------------------------

    private function _titleSize() as Float {
        return (_layout.infoHeight - 2 * _layout.padding) / (1.3f * (1.0f + 0.78f + 0.78f));
    }

    // The middle of a row, 0 to 2, from the box's top (6.2).
    private function _rowMiddle(row as Number) as Float {
        var line = 1.3f * _titleSize();
        var below = row == 0 ? 0.5f : 1.0f + 0.78f * (row - 0.5f);
        return _layout.infoY + _layout.padding + below * line;
    }

    private function _fitRows() as Array<[String, Graphics.FontType]> {
        var event = _shown;
        if (event == null) {
            return [] as Array<[String, Graphics.FontType]>;
        }
        var s = _settings;
        var midnight = _now - _minuteOfDay;
        var times = event.isCurrent(_now)
            ? TimeText.until(TimeText.ofEvent(event.end - midnight, s.twentyFour, s.padded), event.end - _now)
            : TimeText.upcoming(TimeText.ofEvent(event.start - midnight, s.twentyFour, s.padded), event.start - _now);
        return [
            _fitRow(event.title, "No event title", _fonts.title),
            s.titleOnly ? ["", _fonts.row] : _fitRow(event.description, "No event description", _fonts.row),
            _fitRow(times, "", _fonts.row)
        ] as Array<[String, Graphics.FontType]>;
    }

    private function _fitRow(text as String, missing as String, font as Graphics.FontType) as [String, Graphics.FontType] {
        var clean = Glyphs.clean(text);
        _measured = clean[1] ? font : Graphics.FONT_XTINY;
        var shown = clean[0].length() == 0 ? missing : clean[0];
        return [Glyphs.fit(shown, _layout.infoWidth - 2 * _layout.padding, method(:_width)), _measured];
    }

    function _width(text as String) as Number {
        var dc = _dc;
        return dc != null ? dc.getTextWidthInPixels(text, _measured) : 0;
    }

    private function _drawInfo(dc as Graphics.Dc, alwaysOn as Boolean) as Void {
        var event = _shown;
        if (event == null) {
            return;
        }
        var running = event.isCurrent(_now);
        var color = _settings.ofEvent(event);
        var filled = running && _settings.filled;
        if (!running) {
            color = Colors.dim(color, Colors.upcomingShare(event.start - _now));
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (filled) {
            var corner = 10.0f * _scale;
            if (alwaysOn) {
                _outline(dc, _layout.infoX, _layout.infoY, _layout.infoWidth, _layout.infoHeight, corner);
            } else {
                _box(dc, _layout.infoX, _layout.infoY, _layout.infoWidth, _layout.infoHeight, corner);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            }
        } else if (running) {
            _drawTriangles(dc, 1, 0.405f, 0.2475f);
        } else if (_settings.upcoming) {
            _drawTriangles(dc, 2, 0.2475f, 0.225f);
        }
        var sizes = [_titleSize(), 0.78f * _titleSize(), 0.78f * _titleSize()] as Array<Float>;
        for (var i = 0; i < _rows.size(); i++) {
            var font = _rows[i][1];
            var baseline = _rowMiddle(i) + MIDDLE * sizes[i];
            _text(dc, _rows[i][0], font, _layout.textX, baseline, Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // The play symbol, or fast-forward's two: each a triangle pointing right, this wide and half this
    // tall in title sizes, the last one's tip 5 px left of the box (6.3, 6.4).
    private function _drawTriangles(dc as Graphics.Dc, count as Number, wide as Float, half as Float) as Void {
        var size = _titleSize();
        var middle = _rowMiddle(0) + _dy;
        var left = _layout.infoX - 5.0f * _scale - count * wide * size + _dx;
        for (var i = 0; i < count; i++) {
            var x = left + i * wide * size;
            dc.fillPolygon([[x, middle - half * size], [x + wide * size, middle], [x, middle + half * size]] as Array<Graphics.Point2D>);
        }
    }

    // The time (4, 8.3) ---------------------------------------------------------------------------

    private function _drawTime(dc as Graphics.Dc, alwaysOn as Boolean) as Void {
        var s = _settings;
        var hourFont = alwaysOn ? _fonts.alwaysOn : _fonts.hour;
        var minuteFont = alwaysOn ? _fonts.alwaysOn : _fonts.minute;
        var smallFont = alwaysOn ? _fonts.alwaysOnMeridiem : _fonts.meridiem;
        var hour = TimeText.hour(_minuteOfDay, s.twentyFour, s.padded);
        var minute = TimeText.minute(_minuteOfDay);
        var suffix = s.twentyFour ? "" : TimeText.meridiem(_minuteOfDay);
        var size = FontSet.sizeOf(_fonts.hour);
        var lead = s.twentyFour ? 0 : Math.round(0.06f * size).toNumber();
        // A digit's advance is the same for every digit, so a text of them is a row of fixed cells.
        var hourWidth = dc.getTextWidthInPixels(hour, hourFont);
        var minuteWidth = dc.getTextWidthInPixels(minute, minuteFont);
        var x = _layout.textX;
        if (_layout.kind == Layout.VERTICAL) {
            var tail = s.twentyFour ? 0 : lead + dc.getTextWidthInPixels(suffix, smallFont);
            x = _layout.timeRight() - hourWidth - minuteWidth - tail;
        }
        // By the awake fonts in both modes, so that the time keeps its place.
        var widest = dc.getTextWidthInPixels("88", _fonts.hour) + dc.getTextWidthInPixels("88", _fonts.minute)
            + (s.twentyFour ? 0 : lead + dc.getTextWidthInPixels("AM", _fonts.meridiem));
        var middle = _layout.timeCentre(widest, size);
        var baseline = middle + MIDDLE * size;
        dc.setColor(alwaysOn ? Colors.ALWAYS_ON_TIME : s.hoursColor, Graphics.COLOR_TRANSPARENT);
        _text(dc, hour, hourFont, x, baseline, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(alwaysOn ? Colors.ALWAYS_ON_TIME : s.ofMinutes(_current), Graphics.COLOR_TRANSPARENT);
        _text(dc, minute, minuteFont, x + hourWidth, baseline, Graphics.TEXT_JUSTIFY_LEFT);
        if (!s.twentyFour) {
            // Raised by 0.23 of the time's size, its own middle on that line (4.1).
            _text(dc, suffix, smallFont, x + hourWidth + minuteWidth + lead,
                middle - 0.23f * size + MIDDLE * 0.34f * size, Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // Drawing on whole pixels ---------------------------------------------------------------------
    // Edges are rounded, not sizes, so that shapes that share an edge still do. In a small
    // radius the watch draws a plain rectangle.

    private function _box(dc as Graphics.Dc, x as Float, y as Float, w as Float, h as Float, corner as Float) as Void {
        var left = Math.round(x).toNumber();
        var top = Math.round(y).toNumber();
        var wide = _atLeastOne(Math.round(x + w).toNumber() - left);
        var tall = _atLeastOne(Math.round(y + h).toNumber() - top);
        var radius = Math.round(corner).toNumber();
        var most = (wide < tall ? wide : tall) / 2;
        radius = radius < most ? radius : most;
        if (radius < 1) {
            dc.fillRectangle(left + _dx, top + _dy, wide, tall);
        } else {
            dc.fillRoundedRectangle(left + _dx, top + _dy, wide, tall, radius);
        }
    }

    private function _bar(dc as Graphics.Dc, x as Float, y as Float, w as Float, h as Float) as Void {
        _box(dc, x, y, w, h, 0.0f);
    }

    private function _outline(dc as Graphics.Dc, x as Float, y as Float, w as Float, h as Float, corner as Float) as Void {
        var left = Math.round(x).toNumber();
        var top = Math.round(y).toNumber();
        var wide = _atLeastOne(Math.round(x + w).toNumber() - left);
        var tall = _atLeastOne(Math.round(y + h).toNumber() - top);
        dc.setPenWidth(1);
        dc.drawRoundedRectangle(left + _dx, top + _dy, wide, tall, Math.round(corner));
    }

    private function _clip(dc as Graphics.Dc, x as Float, y as Float, w as Float, h as Float) as Void {
        var left = Math.round(x).toNumber();
        var top = Math.round(y).toNumber();
        var wide = Math.round(x + w).toNumber() - left;
        var tall = Math.round(y + h).toNumber() - top;
        dc.setClip(left + _dx, top + _dy, wide > 0 ? wide : 0, tall > 0 ? tall : 0);
    }

    // A text with its baseline at a height; the watch takes a text's top.
    private function _text(
        dc as Graphics.Dc, text as String, font as Graphics.FontType, x as Numeric, baseline as Numeric,
        justify as Graphics.TextJustification
    ) as Void {
        if (text.length() == 0) {
            return;
        }
        var top = Math.round(baseline).toNumber() - Graphics.getFontAscent(font);
        dc.drawText(Math.round(x).toNumber() + _dx, top + _dy, font, text, justify);
    }

    private function _atLeastOne(n as Number) as Number {
        return n > 1 ? n : 1;
    }

}
