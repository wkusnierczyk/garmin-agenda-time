using Toybox.Math;

import Toybox.Lang;


// Where everything goes on one screen in one layout: design/DESIGN.md sections 2, 3, 5, 8 and 15, as
// design/demo/simulator.html computes them. Pure arithmetic on the screen's size, worked out once and
// kept. Every size is a share of the screen; the spec's pixel values are at a 454 px screen and scale
// by `scale`.
//
// The timeline is described along two axes, as in the simulator: u runs along the line, v across it,
// away from the line towards the bars. Horizontal: u is x, and v grows upwards. Vertical: u is y, time
// runs up the screen, and v grows to the right. The gauge's ring is Gauge's; here it has only its
// centre, the time and the info box, inside the ring's content circle.
class Layout {

    static const HORIZONTAL = 0;
    static const VERTICAL = 1;
    static const GAUGE = 2;

    // The straight layouts' window, in minutes before and after now (5.1, 8.2).
    static const BEHIND = [90, 60] as Array<Number>;
    static const AHEAD = 390;

    var kind as Number;
    var width as Number;
    var height as Number;
    var round as Boolean;
    var scale as Float;
    var cx as Float;
    var cy as Float;
    // The circle the time and the info box keep inside: the bezel, or the gauge's content circle.
    private var _radius as Float;
    private var _circle as Boolean;
    // What the boxes' tops and heights are shares of, and where it starts: the face's height, or the
    // gauge's circle (15.4).
    private var _top as Float = 0.0f;
    private var _tall as Float;

    // The info box (3.2, 8.1), and the x its text and the horizontal time start at.
    var infoX as Float = 0.0f;
    var infoY as Float = 0.0f;
    var infoWidth as Float = 0.0f;
    var infoHeight as Float = 0.0f;
    var padding as Float;
    var textX as Float = 0.0f;

    // The timeline: where the line lies across the screen, its two ends (the earliest time's first),
    // and how far from the line every bar ends (5.4).
    var lineAt as Float = 0.0f;
    var lineStart as Float = 0.0f;
    var lineEnd as Float = 0.0f;
    var barEnd as Float = 0.0f;

    // labels is the hour labels' setting: without them the horizontal line lies lower (5.2).
    function initialize(kind_ as Number, width_ as Number, height_ as Number, round_ as Boolean, labels as Boolean) {
        kind = kind_;
        width = width_;
        height = height_;
        round = round_;
        var side = (width < height ? width : height).toFloat();
        scale = side / 454.0f;
        cx = width / 2.0f;
        cy = height / 2.0f;
        _radius = side / 2.0f;
        _circle = round;
        _tall = height.toFloat();
        padding = 12.0f * scale;
        if (kind == GAUGE) {
            _radius = new Gauge(width, height).track - 27.0f * scale;
            _circle = true;
            _top = cy - side / 2.0f;
            _tall = side;
            _info(0.47f, 0.21f, 0.45f, null, null);
        } else if (kind == VERTICAL) {
            _info(0.63f, 0.21f, 0.53f, null, null);
            _verticalLine();
        } else {
            _info(0.63f, 0.25f, 0.61f, 0.18f * height, 0.33f * height);
            _horizontalLine(labels);
        }
    }

    // Half the length of the circle's chord at a distance from its centre.
    static function chord(radius as Float, distance as Float) as Float {
        var square = radius * radius - distance * distance;
        return square > 0.0f ? Math.sqrt(square).toFloat() : 0.0f;
    }

    // Half the screen's width over a vertical span (2): on a round screen the narrowest point decides,
    // the end farther from the centre.
    function halfWidth(top as Float, bottom as Float) as Float {
        if (!_circle) {
            return width / 2.0f - 10.0f * scale;
        }
        var above = (top - cy).abs().toFloat();
        var below = (bottom - cy).abs().toFloat();
        return chord(_radius, (above > below ? above : below).toFloat());
    }

    // The info box and the shared left edge (3.2). The time's span counts where it is given, in the
    // horizontal layout alone.
    private function _info(
        top as Float, share as Float, nominal as Float, timeTop as Float?, timeBottom as Float?
    ) as Void {
        var across = kind == GAUGE ? _tall : width;
        var limit = _circle ? chord(_radius, nominal * across / 2.0f + 8.0f * scale) : height / 2.0f;
        infoY = _max(_top + top * _tall, cy - limit);
        infoHeight = _max(0.0f, _min(_top + (top + share) * _tall, cy + limit) - infoY);
        var room = halfWidth(infoY, infoY + infoHeight) - 10.0f * scale;
        var edge = room;
        if (timeTop != null && timeBottom != null) {
            edge = _min(room, halfWidth(timeTop, timeBottom) - 10.0f * scale);
        }
        infoX = cx - edge;
        infoWidth = cx + room - infoX;
        textX = infoX + padding;
    }

    private function _horizontalLine(labels as Boolean) as Void {
        var top = 0.35f * height + 0.015f * height;
        lineAt = 0.61f * height - (labels ? 0.06f : 0.025f) * height;
        var start = 0.075f * width;
        var end = 0.925f * width;
        if (round) {
            var half = chord(_radius, lineAt - cy) - 14.0f * scale;
            start = _max(start, cx - half);
            end = _min(end, cx + half);
        }
        lineStart = start;
        lineEnd = end;
        barEnd = _min(_barLimit(), lineAt - top);
    }

    private function _verticalLine() as Void {
        lineAt = 0.555f * width;
        lineStart = _min(0.90f * height, infoY - 0.035f * height);
        lineEnd = 0.10f * height;
        barEnd = _barLimit();
    }

    // Every bar ends at the same distance from the line: the design's length, or the least room the
    // bezel leaves at either end of the line (5.4).
    private function _barLimit() as Float {
        var length = (0.02f + 0.4405f) * 454.0f * scale;
        return _min(length, _min(_room(lineStart), _room(lineEnd)));
    }

    private function _room(u as Float) as Float {
        if (kind == VERTICAL) {
            return round ? cx + chord(_radius, u - cy) - 9.0f * scale - lineAt : width - 10.0f * scale - lineAt;
        }
        var reach = round ? chord(_radius, u - cx) : height / 2.0f - scale;
        return lineAt - (cy - reach) - 9.0f * scale;
    }

    // The place along the line of a time, given relative to now in minutes, held to the window.
    function along(minutes as Numeric) as Float {
        var behind = BEHIND[kind];
        var share = (minutes + behind).toFloat() / (behind + AHEAD);
        share = _max(0.0f, _min(1.0f, share));
        return lineStart + share * (lineEnd - lineStart);
    }

    // A lane's start, from the line: each lane 4 % farther out than the one before, and never less than
    // 4 px before the bars' end (5.4).
    function laneStart(lane as Number) as Float {
        return _min((0.02f + 0.04f * lane) * 454.0f * scale, barEnd - 4.0f * scale);
    }

    // An event's bar on the screen, as [x, y, width, height], between two times relative to now. At
    // least 0.5 % thick, growing from its start.
    function bar(from as Numeric, to as Numeric, lane as Number) as [Float, Float, Float, Float] {
        var start = along(from);
        var thick = _max((along(to) - start).abs().toFloat(), 0.005f * 454.0f * scale);
        var near = laneStart(lane);
        var length = barEnd - near;
        if (kind == VERTICAL) {
            return [lineAt + near, start - thick, length, thick];
        }
        return [start, lineAt - near - length, thick, length];
    }

    // The vertical time's right edge (8.3).
    function timeRight() as Float {
        return lineAt - 0.075f * width;
    }

    // The time's vertical centre. Horizontal and gauge: its box's (4.2, 15.4). Vertical: the now dot's, held inside
    // the bezel at the time's left end, and above the info box (8.3); widest is the widest time's
    // width and size its font's.
    function timeCentre(widest as Number, size as Number) as Float {
        if (kind == HORIZONTAL) {
            return 0.255f * height;
        }
        if (kind == GAUGE) {
            return _top + 0.34f * _tall;
        }
        var half = 0.36f * size;
        var left = timeRight() - widest;
        var reach = round
            ? _max(0.0f, chord(_radius, cx - left) - half - 4.0f * scale)
            : height / 2.0f - half - 10.0f * scale;
        var centre = _max(cy - reach, _min(cy + reach, along(0)));
        return _min(centre, infoY - 0.02f * height - half);
    }

    private function _min(a as Float, b as Float) as Float {
        return a < b ? a : b;
    }

    private function _max(a as Float, b as Float) as Float {
        return a > b ? a : b;
    }

}
