using Toybox.Graphics;
using Toybox.WatchUi;

import Toybox.Lang;


// The fonts of one layout and hour format: bitmaps at this screen's sizes (docs/fonts.md), of which
// only those in use are loaded.
class FontSet {

    var hour as WatchUi.FontResource;
    var minute as WatchUi.FontResource;
    var meridiem as WatchUi.FontResource;
    var alwaysOn as WatchUi.FontResource;
    var alwaysOnMeridiem as WatchUi.FontResource;
    var title as WatchUi.FontResource;
    var row as WatchUi.FontResource;
    var label as WatchUi.FontResource;

    function initialize(kind as Number, twentyFour as Boolean) {
        if (kind == Layout.GAUGE) {
            hour = _load(Rez.Fonts.HourG);
            minute = _load(Rez.Fonts.MinuteG);
            alwaysOn = _load(Rez.Fonts.AlwaysOnG);
        } else if (kind == Layout.HORIZONTAL) {
            hour = _load(Rez.Fonts.HourH);
            minute = _load(Rez.Fonts.MinuteH);
            alwaysOn = _load(Rez.Fonts.AlwaysOnH);
        } else if (twentyFour) {
            hour = _load(Rez.Fonts.HourV);
            minute = _load(Rez.Fonts.MinuteV);
            alwaysOn = _load(Rez.Fonts.AlwaysOnV);
        } else {
            hour = _load(Rez.Fonts.HourV12);
            minute = _load(Rez.Fonts.MinuteV12);
            alwaysOn = _load(Rez.Fonts.AlwaysOnV12);
        }
        // In Layout's order of kinds.
        meridiem = _load([Rez.Fonts.MeridiemH, Rez.Fonts.MeridiemV, Rez.Fonts.MeridiemG][kind]);
        alwaysOnMeridiem = _load([Rez.Fonts.AlwaysOnMeridiemH, Rez.Fonts.AlwaysOnMeridiemV, Rez.Fonts.AlwaysOnMeridiemG][kind]);
        title = _load([Rez.Fonts.TitleH, Rez.Fonts.TitleV, Rez.Fonts.TitleG][kind]);
        row = _load([Rez.Fonts.RowH, Rez.Fonts.RowV, Rez.Fonts.RowG][kind]);
        label = _load(kind == Layout.GAUGE ? Rez.Fonts.HourLabelG : Rez.Fonts.HourLabel);
    }

    private function _load(id as ResourceId) as WatchUi.FontResource {
        return WatchUi.loadResource(id) as WatchUi.FontResource;
    }

    // An Ubuntu bitmap's size, the pixels to its em, which its line height gives back: the converter
    // writes ceil(1.149 size).
    static function sizeOf(font as Graphics.FontType) as Number {
        return (Graphics.getFontHeight(font) / 1.149f).toNumber();
    }

}
