import Toybox.Lang;


// The wearer's settings (DESIGN.md 10), as the face draws by them. Each is read once, when the face
// starts and when one changes; a value that is missing or makes no sense reads as its default.
class Settings {

    static const MINUTES_EVENT = 0;
    static const MINUTES_FREE = 1;
    static const MINUTES_CUSTOM = 2;

    static const BY_TYPE = 0;
    static const BY_IMPORTANCE = 1;
    static const UNIFORM = 2;

    // Properties' keys of the events' colors, in AgendaEvent's order of types and of importance, and
    // the design's colors (7).
    static const TYPE_KEYS = ["colorMeeting", "colorFocus", "colorPersonal", "colorSport", "colorTravel"] as Array<String>;
    static const TYPE_COLORS = [0x3D8BFF, 0xFFB020, 0x3DDC84, 0xFF5A4E, 0xB37BFF] as Array<Number>;
    static const IMPORTANCE_KEYS = ["colorHigh", "colorNormal", "colorLow"] as Array<String>;
    static const IMPORTANCE_COLORS = [0xFF4D3D, 0x3FC1D9, 0x2E7480] as Array<Number>;
    static const UNIFORM_COLOR = 0x3FC1D9;
    static const HOURS_COLOR = 0xFFFFFF;

    var layout as Number = Layout.HORIZONTAL;
    var gauge as Number = Gauge.FIXED;
    var dayStart as Number = 7;
    var dayEnd as Number = 22;
    var twentyFour as Boolean = true;
    var padded as Boolean = true;
    var hoursColor as Number = HOURS_COLOR;
    var minutes as Number = MINUTES_EVENT;
    var minutesColor as Number = UNIFORM_COLOR;
    var ticks as Boolean = true;
    var labels as Boolean = true;
    var titleOnly as Boolean = false;
    var filled as Boolean = false;
    var upcoming as Boolean = true;
    var colorBy as Number = BY_TYPE;
    var typeColors as Array<Number> = TYPE_COLORS;
    var importanceColors as Array<Number> = IMPORTANCE_COLORS;
    var uniformColor as Number = UNIFORM_COLOR;

    static function read() as Settings {
        var s = new Settings();
        s.layout = PropertyUtils.getChoice("layout", Layout.HORIZONTAL, 3);
        s.gauge = PropertyUtils.getChoice("gauge", Gauge.FIXED, 2);
        s.dayStart = PropertyUtils.getChoice("dayStart", 7, 24);
        // 1 to 24: a missing 0 reads as the default.
        var end = PropertyUtils.getChoice("dayEnd", 22, 25);
        s.dayEnd = end > 0 ? end : 22;
        s.twentyFour = PropertyUtils.getBoolean("twentyFour", true);
        s.padded = PropertyUtils.getBoolean("padHour", true);
        s.hoursColor = color("colorHours", HOURS_COLOR);
        s.minutes = PropertyUtils.getChoice("minutes", MINUTES_EVENT, 3);
        s.minutesColor = color("colorMinutes", UNIFORM_COLOR);
        s.ticks = PropertyUtils.getBoolean("hourTicks", true);
        s.labels = PropertyUtils.getBoolean("hourLabels", true);
        s.titleOnly = PropertyUtils.getChoice("eventInfo", 0, 2) == 1;
        s.filled = PropertyUtils.getChoice("eventInProgress", 0, 2) == 1;
        s.upcoming = PropertyUtils.getBoolean("upcoming", true);
        s.colorBy = PropertyUtils.getChoice("colorBy", BY_TYPE, 3);
        s.typeColors = _colors(TYPE_KEYS, TYPE_COLORS);
        s.importanceColors = _colors(IMPORTANCE_KEYS, IMPORTANCE_COLORS);
        s.uniformColor = color("colorUniform", UNIFORM_COLOR);
        return s;
    }

    // A color setting: text, typed on the phone or written by the watch's menu.
    static function color(key as String, fallback as Number) as Number {
        var text = PropertyUtils.getPropertyElseDefault(key, "");
        var value = text instanceof Lang.String ? Colors.parse(text) : null;
        return value != null ? value : fallback;
    }

    private static function _colors(keys as Array<String>, fallbacks as Array<Number>) as Array<Number> {
        var out = [] as Array<Number>;
        for (var i = 0; i < keys.size(); i++) {
            out.add(color(keys[i], fallbacks[i]));
        }
        return out;
    }

    function ofEvent(event as AgendaEvent) as Number {
        if (colorBy == UNIFORM) {
            return uniformColor;
        }
        return colorBy == BY_IMPORTANCE ? importanceColors[event.importance] : typeColors[event.type];
    }

    // The now dot's color: the event in progress's, or the free gray (5.5).
    function ofNow(current as AgendaEvent?) as Number {
        return current != null ? ofEvent(current) : Colors.FREE;
    }

    function ofMinutes(current as AgendaEvent?) as Number {
        if (minutes == MINUTES_CUSTOM) {
            return minutesColor;
        }
        return minutes == MINUTES_FREE ? Colors.FREE : ofNow(current);
    }

}
