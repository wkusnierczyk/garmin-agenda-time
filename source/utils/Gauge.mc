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

    // A quarter of a circle at each corner, in three points: how far each is from the corner's middle,
    // outwards and onwards, in corners' radii. The first quarter goes from backwards to outwards, and
    // each starts where the one before ended.
    private static const OUTWARDS = [0.0f, 0.7071f, 1.0f, 0.7071f, 0.0f, -0.7071f, -1.0f, -0.7071f, 0.0f] as Array<Float>;
    private static const ONWARDS = [-1.0f, -0.7071f, 0.0f, 0.7071f, 1.0f, 0.7071f, 0.0f, -0.7071f, -1.0f] as Array<Float>;

    // The outline of a part of a ring, as points [x, y] for a polygon: between two radii and the
    // angles `first` and `last`, with corners of a radius; of it, only what lies between the angles
    // `low` and `high`. A watch fills a polygon of at most 64 points, so a long part is drawn in pieces
    // (pieces()), each a low and a high of its own.
    //
    // Holding a point's angle to the limits cuts the shape along the limit's ray, since a corner's
    // radius only grows towards the arc it leads to. No function is called for a point: a full day's
    // outlines are most of what an update costs, and a watch stops one that costs too much.
    function outline(
        near as Float, far as Float, first as Float, last as Float, corner as Float, low as Float, high as Float
    ) as Array<[Numeric, Numeric]> {
        var points = [] as Array<[Numeric, Numeric]>;
        for (var side = 0; side < 4; side++) {
            // Corners 0 and 1 are the far arc's, 2 and 3 the near one's.
            var radius = side < 2 ? far - corner : near + corner;
            var turn = corner / radius;
            var at = side == 0 || side == 3 ? first + turn : last - turn;
            // A square corner is one point.
            var step = corner > 0.0f ? 1 : 3;
            for (var i = corner > 0.0f ? 0 : 1; i < 3; i += step) {
                var out = radius + corner * OUTWARDS[side * 2 + i];
                var angle_ = at + corner * ONWARDS[side * 2 + i] / out;
                angle_ = angle_ < low ? low : (angle_ > high ? high : angle_);
                points.add([cx + out * Math.sin(angle_), cy - out * Math.cos(angle_)]);
            }
            if (side == 1 || side == 3) {
                continue;
            }
            // The arc to the next corner: points between the two, 8 degrees apart or less, which is
            // within half a pixel of it on the largest screen.
            var end = side == 0 ? last - turn : first + turn;
            at = at < low ? low : (at > high ? high : at);
            end = end < low ? low : (end > high ? high : end);
            var arc = side == 0 ? far : near;
            var steps = ((end - at).abs() / 0.14f).toNumber() + 1;
            var part = (end - at) / steps;
            for (var i = 1; i < steps; i++) {
                at += part;
                points.add([cx + arc * Math.sin(at), cy - arc * Math.cos(at)]);
            }
        }
        return points;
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
