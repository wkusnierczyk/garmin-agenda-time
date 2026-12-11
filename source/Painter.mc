using Toybox.Graphics;
using Toybox.Math;

import Toybox.Lang;


// Draws the face, awake (DESIGN.md 4 to 6, 15) and always on (9.4), from a layout, the settings and the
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
    // The gauge layout's ring; null in the others.
    private var _gauge as Gauge? = null;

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
        if (layout.kind == Layout.GAUGE) {
            _gauge = new Gauge(layout.width, layout.height);
        }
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
            _shown = _current != null ? _current : Agenda.next(_events, now, Now.nextMidnight(now, minuteOfDay));
            _dc = dc;
            _rows = _fitRows();
            _dc = null;
        }
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var gauge = _gauge;
        if (gauge != null) {
            _drawGauge(dc, gauge, alwaysOn);
            _drawInfo(dc, alwaysOn);
        } else {
            _drawLine(dc, alwaysOn);
            if (!alwaysOn) {
                _drawHours(dc);
            }
            for (var i = 0; i < _events.size(); i++) {
                _drawEvent(dc, _events[i], alwaysOn);
            }
            _drawInfo(dc, alwaysOn);
            var dot = _layout.along(0);
            var vertical = _layout.kind == Layout.VERTICAL;
            _drawNow(dc, vertical ? _layout.lineAt : dot, vertical ? dot : _layout.lineAt, alwaysOn);
        }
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

    private function _drawNow(dc as Graphics.Dc, atX as Float, atY as Float, alwaysOn as Boolean) as Void {
        var x = Math.round(atX).toNumber() + _dx;
        var y = Math.round(atY).toNumber() + _dy;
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

    // The gauge (15) -----------------------------------------------------------------------------

    private function _drawGauge(dc as Graphics.Dc, gauge as Gauge, alwaysOn as Boolean) as Void {
        if (_settings.gauge == Gauge.ROTATING) {
            gauge.showAroundNow();
        } else {
            gauge.showDay(_settings.dayStart, _settings.dayEnd, _minuteOfDay);
        }
        var hand = gauge.angle(gauge.hand);
        if (alwaysOn) {
            _drawTrack(dc, gauge, gauge.angle(gauge.from), gauge.angle(gauge.to), 1.0f, Colors.ALWAYS_ON_LINE);
        } else {
            var thick = 0.007f * 454.0f * _scale;
            _drawTrack(dc, gauge, gauge.angle(gauge.from), hand, thick, Colors.PAST);
            _drawTrack(dc, gauge, hand, gauge.angle(gauge.to), thick, Colors.LINE_AHEAD);
            _drawGaugeHours(dc, gauge, hand);
        }
        for (var i = 0; i < _events.size(); i++) {
            _drawSector(dc, gauge, _events[i], hand, alwaysOn);
        }
        _drawHand(dc, gauge, hand, alwaysOn);
    }

    private function _drawTrack(
        dc as Graphics.Dc, gauge as Gauge, from as Float, to as Float, thick as Float, color as Number
    ) as Void {
        if (to <= from) {
            return;
        }
        var pen = _atLeastOne(Math.round(thick).toNumber());
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen);
        dc.drawArc(gauge.cx + _dx, gauge.cy + _dy, gauge.track, Graphics.ARC_CLOCKWISE,
            90 - Math.toDegrees(from), 90 - Math.toDegrees(to));
        if (pen > 2) {
            // Round caps (15.3); the ones at the hand are under the now dot.
            dc.fillCircle(gauge.x(gauge.track, from) + _dx, gauge.y(gauge.track, from) + _dy, pen / 2.0f);
            dc.fillCircle(gauge.x(gauge.track, to) + _dx, gauge.y(gauge.track, to) + _dy, pen / 2.0f);
        }
    }

    // Ticks inside the line, as on the straight timelines; at every third hour a label in place of the
    // tick, but within 1/26 of a turn of the hand, where the tick stays (15.3).
    private function _drawGaugeHours(dc as Graphics.Dc, gauge as Gauge, hand as Float) as Void {
        if (!_settings.ticks && !_settings.labels) {
            return;
        }
        var line = gauge.track;
        // The first whole hour in the window; the sum keeps the division clear of negative numbers.
        for (var h = (gauge.from + _minuteOfDay + 1440 + 59) / 60 - 24; h * 60 <= gauge.to + _minuteOfDay; h++) {
            var ahead = h * 60 - _minuteOfDay;
            var at = gauge.angle(ahead);
            var labeled = (h + 24) % 3 == 0;
            var named = _settings.labels && labeled && (at - hand).abs() > Math.PI / 13;
            if (_settings.ticks && !named) {
                dc.setColor(ahead < 0 ? Colors.PAST : Colors.TICK, Graphics.COLOR_TRANSPARENT);
                _radial(dc, gauge, line - (labeled ? 9 : 5) * _scale, line - 2.0f * _scale, at, 1.5f * _scale);
            }
            if (named) {
                dc.setColor(ahead < 0 ? Colors.GAUGE_LABEL_PAST : Colors.GAUGE_LABEL, Graphics.COLOR_TRANSPARENT);
                var radius = line - 14.0f * _scale;
                _text(dc, ((h + 24) % 24).format("%02d"), _fonts.label, gauge.x(radius, at),
                    gauge.y(radius, at) + MIDDLE * 20.0f * _scale, Graphics.TEXT_JUSTIFY_CENTER);
            }
        }
    }

    private function _radial(
        dc as Graphics.Dc, gauge as Gauge, near as Float, far as Float, at as Float, thick as Float
    ) as Void {
        dc.setPenWidth(_atLeastOne(Math.round(thick).toNumber()));
        dc.drawLine(gauge.x(near, at) + _dx, gauge.y(near, at) + _dy, gauge.x(far, at) + _dx, gauge.y(far, at) + _dy);
    }

    // An event: a part of the ring from its start to its end.
    private function _drawSector(
        dc as Graphics.Dc, gauge as Gauge, event as AgendaEvent, hand as Float, alwaysOn as Boolean
    ) as Void {
        var from = event.start - _now;
        var to = event.end - _now;
        var past = event.isPast(_now);
        if (to <= gauge.from || from >= gauge.to || (alwaysOn && past)) {
            return;
        }
        var span = gauge.span(from, to);
        var near = gauge.laneEdge(event.lane);
        var far = gauge.outer;
        var color = _settings.ofEvent(event);
        if (alwaysOn) {
            dc.setColor(Colors.dim(color, Colors.OUTLINE), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            var points = gauge.outline(near, far, span[0], span[1], 0.0f, span[0], span[1]);
            for (var i = 0; i < points.size(); i++) {
                var next = points[(i + 1) % points.size()];
                dc.drawLine(points[i][0] + _dx, points[i][1] + _dy, next[0] + _dx, next[1] + _dy);
            }
            return;
        }
        var corner = 0.013f * 454.0f * _scale;
        var most = (far - near) / 2 < (span[1] - span[0]) * near / 2 ? (far - near) / 2 : (span[1] - span[0]) * near / 2;
        corner = corner < most ? corner : most;
        if (past) {
            color = Colors.PAST;
        }
        var running = event.isCurrent(_now);
        var pieces = Gauge.pieces(span[0], span[1]);
        for (var i = 0; i < pieces.size(); i++) {
            var points = gauge.outline(near, far, span[0], span[1], corner, pieces[i][0], pieces[i][1]) as Array<Graphics.Point2D>;
            if (i == 0) {
                _drawKeyline(dc, gauge, points, pieces.size() == 1, near, far, span[0], span[1]);
            }
            // The part of the event in progress that has passed is dimmed.
            dc.setColor(running ? Colors.dim(color, Colors.ELAPSED) : color, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(points);
        }
        if (running && hand < span[1]) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            pieces = Gauge.pieces(hand > span[0] ? hand : span[0], span[1]);
            for (var i = 0; i < pieces.size(); i++) {
                dc.fillPolygon(gauge.outline(near, far, span[0], span[1], corner, pieces[i][0], pieces[i][1]) as Array<Graphics.Point2D>);
            }
        }
    }

    // The black keyline around an event (5.4), under it: a line along its outline, twice as wide as what
    // shows. An event long enough for several pieces gets it as one plain shape a keyline larger.
    private function _drawKeyline(
        dc as Graphics.Dc, gauge as Gauge, points as Array<Graphics.Point2D>, whole as Boolean, near as Float, far as Float,
        first as Float, last as Float
    ) as Void {
        var key = 1.5f * _scale;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (whole) {
            dc.setPenWidth(Math.round(2 * key));
            var from = points[points.size() - 1];
            for (var i = 0; i < points.size(); i++) {
                var to = points[i];
                dc.drawLine(from[0], from[1], to[0], to[1]);
                from = to;
            }
            return;
        }
        var edge = key / near;
        var pieces = Gauge.pieces(first - edge, last + edge);
        for (var i = 0; i < pieces.size(); i++) {
            dc.fillPolygon(gauge.outline(near - key, far + key, first - edge, last + edge, 0.0f, pieces[i][0], pieces[i][1])
                as Array<Graphics.Point2D>);
        }
    }

    // The hand: from 23 px inside the line to the now dot on it (14.4).
    private function _drawHand(dc as Graphics.Dc, gauge as Gauge, hand as Float, alwaysOn as Boolean) as Void {
        var near = gauge.track - 23.0f * _scale;
        var color = _settings.ofNow(_current);
        if (!alwaysOn) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            _radial(dc, gauge, near, gauge.track, hand, 7.0f * _scale);
            dc.fillCircle(gauge.x(near, hand), gauge.y(near, hand), 3.5f * _scale);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        _radial(dc, gauge, near, gauge.track, hand, alwaysOn ? 1.0f : 4.0f * _scale);
        if (!alwaysOn) {
            dc.fillCircle(gauge.x(near, hand), gauge.y(near, hand), 2.0f * _scale);
        }
        _drawNow(dc, gauge.x(gauge.track, hand), gauge.y(gauge.track, hand), alwaysOn);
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
        // By each moment's own local time: on the day the clocks change, the events beyond the change are
        // not as far from midnight as they say.
        var times = event.isCurrent(_now)
            ? TimeText.until(TimeText.ofEvent(Now.localMinute(event.end), s.twentyFour, s.padded), event.end - _now)
            : TimeText.upcoming(TimeText.ofEvent(Now.localMinute(event.start), s.twentyFour, s.padded), event.start - _now);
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
