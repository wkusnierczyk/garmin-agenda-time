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

    function initialize(vertical as Boolean, twentyFour as Boolean) {
        if (!vertical) {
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
        meridiem = _load(vertical ? Rez.Fonts.MeridiemV : Rez.Fonts.MeridiemH);
        alwaysOnMeridiem = _load(vertical ? Rez.Fonts.AlwaysOnMeridiemV : Rez.Fonts.AlwaysOnMeridiemH);
        title = _load(vertical ? Rez.Fonts.TitleV : Rez.Fonts.TitleH);
        row = _load(vertical ? Rez.Fonts.RowV : Rez.Fonts.RowH);
        label = _load(Rez.Fonts.HourLabel);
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
