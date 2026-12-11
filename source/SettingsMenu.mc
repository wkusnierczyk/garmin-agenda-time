using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi;

import Toybox.Lang;


// The settings on the watch, what getSettingsView() returns in every edition: the watch's own menu, a
// row per setting (MenuRows) with its value under its name. Select flips a switch, steps a list, or
// opens the hours or the colors to choose from. The phone and the watch read and write the same
// properties. The colors have a page of their own, and the last row is About.
module SettingsMenu {

    // Told when a setting is changed here: onSettingsChanged is for a change from the phone alone.
    var changed as Method() as Void or Null = null;

    function build() as [WatchUi.Views, WatchUi.InputDelegates] {
        var menu = new SettingsPage(Application.loadResource(Rez.Strings.AppName) as String, MenuRows.main());
        menu.addItem(new WatchUi.MenuItem(Application.loadResource(Rez.Strings.SettingCalendar) as String,
            calendarText(FeedSchedule.url() != null, AgendaStore.status()), MenuRows.CALENDAR, null));
        menu.addItem(_item(Rez.Strings.SettingColors, Rez.Strings.SettingColorsMore, MenuRows.COLORS));
        menu.addItem(_item(Rez.Strings.AboutTitle, Rez.Strings.AboutMore, MenuRows.ABOUT));
        return [menu, new SettingsPageDelegate(menu)];
    }

    function _item(name as ResourceId, below as ResourceId, id as String) as WatchUi.MenuItem {
        return new WatchUi.MenuItem(Application.loadResource(name) as String, Application.loadResource(below) as String, id, null);
    }

    // What a row shows under its name.
    function textOf(key as String, s as Settings) as String {
        var value = MenuRows.valueOf(key, s);
        switch (MenuRows.kindOf(key)) {
            case MenuRows.SWITCH:
                return Application.loadResource(value == 1 ? Rez.Strings.On : Rez.Strings.Off) as String;
            case MenuRows.LIST:
                return Application.loadResource(MenuRows.labelsOf(key)[value]) as String;
            case MenuRows.HOUR:
                return hourText(value);
            default:
                return colorText(value);
        }
    }

    // How the calendar feed does: its address is typed on the phone, the one setting the watch cannot
    // change. status is AgendaStore's.
    function calendarText(set as Boolean, status as Array<Number>?) as String {
        if (!set) {
            return Application.loadResource(Rez.Strings.CalendarNone) as String;
        }
        if (status == null) {
            return Application.loadResource(Rez.Strings.CalendarWaiting) as String;
        }
        var info = Gregorian.info(new Time.Moment(status[0] * 60), Time.FORMAT_SHORT);
        var at = info.hour.format("%02d") + ":" + info.min.format("%02d");
        var text = status[1] == 200
            ? Rez.Strings.CalendarUpdated
            : (status[1] == AgendaStore.NOT_A_FEED ? Rez.Strings.CalendarNotFeed : Rez.Strings.CalendarError);
        return Lang.format(Application.loadResource(text) as String, [at, status[1]]);
    }

    function hourText(hour as Number) as String {
        return hour.format("%02d") + ":00";
    }

    // A color of the palette's by its name, another one as it is typed on the phone.
    function colorText(color as Number) as String {
        var at = MenuRows.palette().indexOf(color);
        return at >= 0 ? Application.loadResource(MenuRows.paletteNames()[at]) as String : Colors.toText(color);
    }

    // Writes a setting, in its property's type, and tells the face.
    function set(key as String, value as Number) as Void {
        switch (MenuRows.kindOf(key)) {
            case MenuRows.SWITCH:
                Properties.setValue(key, value == 1);
                break;
            case MenuRows.COLOR:
                Properties.setValue(key, Colors.toText(value));
                break;
            default:
                Properties.setValue(key, value);
        }
        var tell = changed;
        if (tell != null) {
            tell.invoke();
        }
    }

    // Select on a switch or a list: its next value. False for a row whose values have a page.
    function step(key as String) as Boolean {
        var kind = MenuRows.kindOf(key);
        if (kind != MenuRows.SWITCH && kind != MenuRows.LIST) {
            return false;
        }
        var count = kind == MenuRows.SWITCH ? 2 : MenuRows.labelsOf(key).size();
        set(key, (MenuRows.valueOf(key, Settings.read()) + 1) % count);
        return true;
    }

    // The page select on a row opens, or null for a row it steps. Apart from onSelect, since a watch
    // face's tests may not push a view.
    function pageFor(key as String) as [WatchUi.Views, WatchUi.InputDelegates] or Null {
        if (key.equals(MenuRows.COLORS)) {
            var page = new SettingsPage(Application.loadResource(Rez.Strings.SettingColors) as String, MenuRows.colors());
            return [page, new SettingsPageDelegate(page)];
        }
        if (key.equals(MenuRows.ABOUT)) {
            return [_about(), new WatchUi.Menu2InputDelegate()];
        }
        var kind = MenuRows.kindOf(key);
        if (kind == MenuRows.HOUR || kind == MenuRows.COLOR) {
            return [_choices(key), new ChoiceDelegate(key)];
        }
        return null;
    }

    // The hours or the colors a setting can be, the focus on the one it is.
    function _choices(key as String) as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => Application.loadResource(MenuRows.nameOf(key)) as String });
        var now = MenuRows.valueOf(key, Settings.read());
        if (MenuRows.kindOf(key) == MenuRows.HOUR) {
            var hours = MenuRows.hoursOf(key);
            for (var h = hours[0]; h <= hours[1]; h++) {
                menu.addItem(new WatchUi.MenuItem(hourText(h), null, h, null));
            }
            menu.setFocus(now - hours[0]);
            return menu;
        }
        var palette = MenuRows.palette();
        for (var i = 0; i < palette.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(colorText(palette[i]), null, palette[i], null));
        }
        var at = palette.indexOf(now);
        menu.setFocus(at >= 0 ? at : 0);
        return menu;
    }

    // The version, the commit and the typefaces' credit, which the Ubuntu Font Licence asks of every
    // copy. An app cannot read its own version: make writes it and the commit into string resources
    // before every build (STAMP in the Makefile).
    function _about() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => Application.loadResource(Rez.Strings.AboutTitle) as String });
        menu.addItem(_item(Rez.Strings.AboutVersion, Rez.Strings.AppVersion, "version"));
        menu.addItem(_item(Rez.Strings.AboutBuild, Rez.Strings.AppCommit, "build"));
        menu.addItem(_item(Rez.Strings.AboutFonts, Rez.Strings.AboutFontsNames, "fonts"));
        menu.addItem(_item(Rez.Strings.AboutCopyright, Rez.Strings.AboutCopyrightHolder, "copyright"));
        menu.addItem(_item(Rez.Strings.AboutLicence, Rez.Strings.AboutLicenceName, "licence"));
        menu.addItem(_item(Rez.Strings.AboutLicenceText, Rez.Strings.AboutLicenceLink, "text"));
        return menu;
    }

}


// A page of settings: a row for each key, brought up to date each time the page is shown.
class SettingsPage extends WatchUi.Menu2 {

    private var _keys as Array<String>;

    function initialize(title as String, keys as Array<String>) {
        Menu2.initialize({ :title => title });
        _keys = keys;
        var s = Settings.read();
        for (var i = 0; i < keys.size(); i++) {
            addItem(new WatchUi.MenuItem(Application.loadResource(MenuRows.nameOf(keys[i])) as String,
                SettingsMenu.textOf(keys[i], s), keys[i], null));
        }
    }

    function refresh() as Void {
        var s = Settings.read();
        for (var i = 0; i < _keys.size(); i++) {
            var item = getItem(i);
            if (item != null) {
                item.setSubLabel(SettingsMenu.textOf(_keys[i], s));
            }
        }
    }

    function onShow() as Void {
        Menu2.onShow();
        refresh();
    }

}


class SettingsPageDelegate extends WatchUi.Menu2InputDelegate {

    private var _page as SettingsPage;

    function initialize(page as SettingsPage) {
        Menu2InputDelegate.initialize();
        _page = page;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as String;
        if (key.equals(MenuRows.CALENDAR)) {
            return;
        }
        var page = SettingsMenu.pageFor(key);
        if (page != null) {
            WatchUi.pushView(page[0], page[1], WatchUi.SLIDE_LEFT);
        } else if (SettingsMenu.step(key)) {
            _page.refresh();
            WatchUi.requestUpdate();
        }
    }

}


// Select on an hour or a color: sets it and goes back.
class ChoiceDelegate extends WatchUi.Menu2InputDelegate {

    private var _key as String;

    function initialize(key as String) {
        Menu2InputDelegate.initialize();
        _key = key;
    }

    function choose(item as WatchUi.MenuItem) as Void {
        SettingsMenu.set(_key, item.getId() as Number);
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        choose(item);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

}
