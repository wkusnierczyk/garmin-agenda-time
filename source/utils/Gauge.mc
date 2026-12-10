using Toybox.Math;

import Toybox.Lang;


// The gauge layout's ring (DESIGN.md 14.3 and 15): the day around the bezel, on three quarters of a
// turn from the 7:30 position clockwise to 4:30. Pure arithmetic. An angle is in radians clockwise
// from 12; a time is in minutes relative to now, as in Layout.
class Gauge {

    static const FIXED = 0;
    static const ROTATING = 1;

    // The rotating gauge's window, minutes before and after now (15.2).
    static const REACH = 360;

    // The half of the gauge's turn: from 12 to either end.
    private static const HALF = 2.3561945f;

    var cx as Float;
    var cy as Float;
    private var _scale as Float;

    // The radii of the events' outer edge, of the first lane's inner edge, and of the line.
    var outer as Float;
    var inner as Float;
    var track as Float;

    // The window's ends, and where the hand points: now, or the end nearer to it outside the day.
    var from as Number = -REACH;
    var to as Number = REACH;
    var hand as Number = 0;

    function initialize(width as Number, height as Number) {
        var side = (width < height ? width : height).toFloat();
        _scale = side / 454.0f;
        cx = width / 2.0f;
        cy = height / 2.0f;
        outer = side / 2.0f - 8.0f * _scale;
        inner = outer - 32.0f * _scale;
        track = inner - 0.02f * 454.0f * _scale;
    }

    // The fixed gauge's window at a minute of the day: whole hours, the end at least one after the start.
    function showDay(startHour as Number, endHour as Number, minuteOfDay as Number) as Void {
        var last = endHour > startHour ? endHour : startHour + 1;
        from = startHour * 60 - minuteOfDay;
        to = last * 60 - minuteOfDay;
        hand = from > 0 ? from : (to < 0 ? to : 0);
    }

    function showAroundNow() as Void {
        from = -REACH;
        to = REACH;
        hand = 0;
    }

    // The angle of a time, held to the gauge.
    function angle(minutes as Number) as Float {
        var held = minutes < from ? from : (minutes > to ? to : minutes);
        return HALF * (2.0f * (held - from) / (to - from) - 1.0f);
    }

    // A lane's inner edge (14.3): 4 % farther out than the one before, and never less than 4 px inside
    // the outer edge.
    function laneEdge(lane as Number) as Float {
        var edge = inner + 0.04f * lane * 454.0f * _scale;
        var most = outer - 4.0f * _scale;
        return edge < most ? edge : most;
    }

    // An event's angles between two times: at least 0.5 % of the screen at the band's middle.
    function span(start as Number, end as Number) as [Float, Float] {
        var first = angle(start);
        var last = angle(end);
        var least = 0.005f * 454.0f * _scale / ((inner + outer) / 2);
        return [first, last > first + least ? last : first + least];
    }

    function x(radius as Float, angle_ as Float) as Float {
        return cx + radius * Math.sin(angle_).toFloat();
    }

    function y(radius as Float, angle_ as Float) as Float {
        return cy - radius * Math.cos(angle_).toFloat();
    }

    // The outline of a part of a ring, as points [x, y] for a polygon: between two radii and the
    // angles `first` and `last`, with corners of a radius; of it, only what lies between the angles
    // `low` and `high`. A watch fills a polygon of at most 64 points, so a long part is drawn in pieces
    // (pieces()), each a low and a high of its own.
    function outline(
        near as Float, far as Float, first as Float, last as Float, corner as Float, low as Float, high as Float
    ) as Array<[Float, Float]> {
        var points = [] as Array<[Float, Float]>;
        // Where the arcs meet the corners, as angles from the ends.
        var farTurn = corner / (far - corner);
        var nearTurn = corner / (near + corner);
        _corner(points, far - corner, first + farTurn, corner, -1, 0, low, high);
        _arc(points, far, first + farTurn, last - farTurn, low, high);
        _corner(points, far - corner, last - farTurn, corner, 0, 1, low, high);
        _corner(points, near + corner, last - nearTurn, corner, 1, 2, low, high);
        _arc(points, near, last - nearTurn, first + nearTurn, low, high);
        _corner(points, near + corner, first + nearTurn, corner, 2, 3, low, high);
        return points;
    }

    // A corner: a quarter of a circle around a point on the ring, between two of the directions back
    // (-1), out (0), on (1), in (2) and back again (3), in three points.
    private function _corner(
        points as Array<[Float, Float]>, radius as Float, at as Float, corner as Float, start as Number, end as Number,
        low as Float, high as Float
    ) as Void {
        for (var i = 0; i <= 2; i++) {
            var turn = (start + (end - start) * i / 2.0f) * Math.PI / 2;
            var out = radius + corner * Math.cos(turn).toFloat();
            var on = corner * Math.sin(turn).toFloat();
            _add(points, out, at + on / out, low, high);
        }
    }

    // Points along an arc, 6 degrees apart or less, its ends left to the corners.
    private function _arc(
        points as Array<[Float, Float]>, radius as Float, start as Float, end as Float, low as Float, high as Float
    ) as Void {
        var a = _held(start, low, high);
        var b = _held(end, low, high);
        var steps = ((b - a).abs() / 0.105f).toNumber() + 1;
        for (var i = 0; i <= steps; i++) {
            _add(points, radius, a + (b - a) * i / steps, low, high);
        }
    }

    // Holding a point's angle to the limits cuts the shape along the limit's ray: a corner's radius
    // only grows towards the arc it leads to.
    private function _add(points as Array<[Float, Float]>, radius as Float, at as Float, low as Float, high as Float) as Void {
        var held = _held(at, low, high);
        points.add([x(radius, held), y(radius, held)]);
    }

    private function _held(a as Float, low as Float, high as Float) as Float {
        return a < low ? low : (a > high ? high : a);
    }

    // The limits of the pieces a part between two angles is drawn in: a third of a turn each at most,
    // which with its corners stays within 64 points, each reaching a little into the next, so that no
    // seam shows.
    static function pieces(first as Float, last as Float) as Array<[Float, Float]> {
        var count = ((last - first) / 2.0f).toNumber() + 1;
        var out = [] as Array<[Float, Float]>;
        for (var i = 0; i < count; i++) {
            var low = first + (last - first) * i / count;
            var high = first + (last - first) * (i + 1) / count + (i + 1 < count ? 0.02f : 0.0f);
            out.add([low, high]);
        }
        return out;
    }

}
