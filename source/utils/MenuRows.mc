import Toybox.Lang;


// The settings as the watch's menu offers them (DESIGN.md 10): the rows of its two pages, what each
// row is, and the values it can take. The phone offers the same in resources/settings/settings.xml;
// tools/check-settings.py holds the two, the properties and this to each other.
module MenuRows {

    // What select does: flips a switch, steps a list to its next value, or opens a list of hours or
    // of colors to choose from.
    enum {
        SWITCH,
        LIST,
        HOUR,
        COLOR
    }

    // Rows that open a page instead of changing a value.
    const COLORS = "colors";
    const ABOUT = "about";
    // The row that says how the calendar feed does, and changes nothing.
    const CALENDAR = "calendar";

    function main() as Array<String> {
        return ["layout", "gauge", "dayStart", "dayEnd", "twentyFour", "padHour", "hourTicks", "hourLabels", "eventInfo",
            "eventInProgress", "upcoming"] as Array<String>;
    }

    function colors() as Array<String> {
        return ["colorHours", "minutes", "colorMinutes", "colorBy", "colorMeeting", "colorFocus", "colorPersonal",
            "colorSport", "colorTravel", "colorHigh", "colorNormal", "colorLow", "colorUniform"] as Array<String>;
    }

    function kindOf(key as String) as Number {
        if (key.length() > 5 && (key.substring(0, 5) as String).equals("color") && !key.equals("colorBy")) {
            return COLOR;
        }
        if (key.equals("dayStart") || key.equals("dayEnd")) {
            return HOUR;
        }
        return labelsOf(key).size() > 0 ? LIST : SWITCH;
    }

    function nameOf(key as String) as ResourceId {
        return {
            "layout" => Rez.Strings.SettingLayout,
            "gauge" => Rez.Strings.SettingGauge,
            "dayStart" => Rez.Strings.SettingDayStart,
            "dayEnd" => Rez.Strings.SettingDayEnd,
            "twentyFour" => Rez.Strings.SettingTwentyFour,
            "padHour" => Rez.Strings.SettingPadHour,
            "colorHours" => Rez.Strings.SettingColorHours,
            "minutes" => Rez.Strings.SettingMinutes,
            "colorMinutes" => Rez.Strings.SettingColorMinutes,
            "hourTicks" => Rez.Strings.SettingHourTicks,
            "hourLabels" => Rez.Strings.SettingHourLabels,
            "eventInfo" => Rez.Strings.SettingEventInfo,
            "eventInProgress" => Rez.Strings.SettingEventInProgress,
            "upcoming" => Rez.Strings.SettingUpcoming,
            "colorBy" => Rez.Strings.SettingColorBy,
            "colorMeeting" => Rez.Strings.SettingColorMeeting,
            "colorFocus" => Rez.Strings.SettingColorFocus,
            "colorPersonal" => Rez.Strings.SettingColorPersonal,
            "colorSport" => Rez.Strings.SettingColorSport,
            "colorTravel" => Rez.Strings.SettingColorTravel,
            "colorHigh" => Rez.Strings.SettingColorHigh,
            "colorNormal" => Rez.Strings.SettingColorNormal,
            "colorLow" => Rez.Strings.SettingColorLow,
            "colorUniform" => Rez.Strings.SettingColorUniform
        }[key] as ResourceId;
    }

    // A list's values, in the property's order; none for a row that is no list.
    function labelsOf(key as String) as Array<ResourceId> {
        if (key.equals("layout")) {
            return [Rez.Strings.LayoutHorizontal, Rez.Strings.LayoutVertical, Rez.Strings.LayoutGauge] as Array<ResourceId>;
        }
        if (key.equals("gauge")) {
            return [Rez.Strings.GaugeFixed, Rez.Strings.GaugeRotating] as Array<ResourceId>;
        }
        if (key.equals("minutes")) {
            return [Rez.Strings.MinutesEvent, Rez.Strings.MinutesFree, Rez.Strings.MinutesCustom] as Array<ResourceId>;
        }
        if (key.equals("eventInfo")) {
            return [Rez.Strings.EventInfoBoth, Rez.Strings.EventInfoTitle] as Array<ResourceId>;
        }
        if (key.equals("eventInProgress")) {
            return [Rez.Strings.InProgressIndicator, Rez.Strings.InProgressFilled] as Array<ResourceId>;
        }
        if (key.equals("colorBy")) {
            return [Rez.Strings.ColorByType, Rez.Strings.ColorByImportance, Rez.Strings.ColorByUniform] as Array<ResourceId>;
        }
        return [] as Array<ResourceId>;
    }

    // The hours a day can start or end at (15.2): 0 to 23, or 1 to 24.
    function hoursOf(key as String) as [Number, Number] {
        return key.equals("dayStart") ? [0, 23] : [1, 24];
    }

    // The colors the watch offers; the phone takes any. The design's own are all among them.
    function palette() as Array<Number> {
        return [0xFFFFFF, 0x9A9A9A, 0xFF4D3D, 0xFF5A4E, 0xFF8A1F, 0xFFB020, 0xFFE04A, 0x3DDC84, 0x7CF0C0, 0x2E7480,
            0x3FC1D9, 0x3D8BFF, 0x6A6CFF, 0xB37BFF, 0xE056FD, 0xFF7EB6] as Array<Number>;
    }

    function paletteNames() as Array<ResourceId> {
        return [Rez.Strings.ColorWhite, Rez.Strings.ColorGray, Rez.Strings.ColorRed, Rez.Strings.ColorCoral,
            Rez.Strings.ColorOrange, Rez.Strings.ColorAmber, Rez.Strings.ColorYellow, Rez.Strings.ColorGreen,
            Rez.Strings.ColorMint, Rez.Strings.ColorTeal, Rez.Strings.ColorCyan, Rez.Strings.ColorBlue,
            Rez.Strings.ColorIndigo, Rez.Strings.ColorViolet, Rez.Strings.ColorMagenta, Rez.Strings.ColorPink]
            as Array<ResourceId>;
    }

    // A setting as the face draws by it: a list's index, a switch's 0 or 1, an hour, a color.
    function valueOf(key as String, s as Settings) as Number {
        var type = Settings.TYPE_KEYS.indexOf(key);
        if (type >= 0) {
            return s.typeColors[type];
        }
        var importance = Settings.IMPORTANCE_KEYS.indexOf(key);
        if (importance >= 0) {
            return s.importanceColors[importance];
        }
        return {
            "layout" => s.layout,
            "gauge" => s.gauge,
            "dayStart" => s.dayStart,
            "dayEnd" => s.dayEnd,
            "twentyFour" => s.twentyFour ? 1 : 0,
            "padHour" => s.padded ? 1 : 0,
            "colorHours" => s.hoursColor,
            "minutes" => s.minutes,
            "colorMinutes" => s.minutesColor,
            "hourTicks" => s.ticks ? 1 : 0,
            "hourLabels" => s.labels ? 1 : 0,
            "eventInfo" => s.titleOnly ? 1 : 0,
            "eventInProgress" => s.filled ? 1 : 0,
            "upcoming" => s.upcoming ? 1 : 0,
            "colorBy" => s.colorBy,
            "colorUniform" => s.uniformColor
        }[key] as Number;
    }

}
