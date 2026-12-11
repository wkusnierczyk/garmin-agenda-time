using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.Test;
using Toybox.WatchUi;

import Toybox.Lang;


// The settings on the watch: every row has a name and a value, and select writes the property.
(:test)
class SettingsMenuTest {

    static function keys() as Array<String> {
        return MenuRows.main().addAll(MenuRows.colors()) as Array<String>;
    }

    (:test)
    static function everyRowHasANameAndAValue(logger as Test.Logger) as Boolean {
        var s = new Settings();
        var all = keys();
        for (var i = 0; i < all.size(); i++) {
            Test.assertMessage((Application.loadResource(MenuRows.nameOf(all[i])) as String).length() > 0, all[i] + " has a name");
            Test.assertMessage(SettingsMenu.textOf(all[i], s).length() > 0, all[i] + " has a value");
        }
        Test.assertEqual(SettingsMenu.textOf("layout", s), "Horizontal");
        Test.assertEqual(SettingsMenu.textOf("twentyFour", s), "On");
        Test.assertEqual(SettingsMenu.textOf("dayStart", s), "07:00");
        Test.assertEqual(SettingsMenu.textOf("colorSport", s), "Coral");
        return true;
    }

    // Every default is in the palette, so the menu shows a name for it and can go back to it.
    (:test)
    static function theDesignsColorsAreInThePalette(logger as Test.Logger) as Boolean {
        var s = new Settings();
        var all = keys();
        for (var i = 0; i < all.size(); i++) {
            if (MenuRows.kindOf(all[i]) == MenuRows.COLOR) {
                Test.assertMessage(MenuRows.palette().indexOf(MenuRows.valueOf(all[i], s)) >= 0, all[i] + " is in the palette");
            }
        }
        Test.assertEqual(MenuRows.palette().size(), MenuRows.paletteNames().size());
        Test.assertEqualMessage(SettingsMenu.colorText(0x123456), "#123456", "another color as it is typed");
        return true;
    }

    // A list comes back to where it was after as many steps as it has values, through every one, and
    // a switch after two. Each property is left as it was.
    (:test)
    static function selectStepsThroughEveryValue(logger as Test.Logger) as Boolean {
        var all = keys();
        for (var i = 0; i < all.size(); i++) {
            var key = all[i];
            var kind = MenuRows.kindOf(key);
            var before = MenuRows.valueOf(key, Settings.read());
            if (kind != MenuRows.SWITCH && kind != MenuRows.LIST) {
                Test.assertMessage(!SettingsMenu.step(key), key + " has a page, not steps");
                continue;
            }
            var count = kind == MenuRows.SWITCH ? 2 : MenuRows.labelsOf(key).size();
            for (var n = 1; n <= count; n++) {
                Test.assertMessage(SettingsMenu.step(key), key + " steps");
                Test.assertEqualMessage(MenuRows.valueOf(key, Settings.read()), (before + n) % count, key + " after " + n);
            }
        }
        return true;
    }

    (:test)
    static function aChoiceIsWritten(logger as Test.Logger) as Boolean {
        var before = Properties.getValue("colorFocus") as String;
        new ChoiceDelegate("colorFocus").choose(new WatchUi.MenuItem("Mint", null, 0x7CF0C0, null));
        Test.assertEqual(Settings.read().typeColors[AgendaEvent.FOCUS], 0x7CF0C0);
        Properties.setValue("colorFocus", before);
        var end = Properties.getValue("dayEnd") as Number;
        new ChoiceDelegate("dayEnd").choose(new WatchUi.MenuItem("24:00", null, 24, null));
        Test.assertEqual(Settings.read().dayEnd, 24);
        Properties.setValue("dayEnd", end);
        return true;
    }

    // What select opens, without opening it: a watch face's tests may not push a view.
    (:test)
    static function everyRowStepsOrOpensAPage(logger as Test.Logger) as Boolean {
        var all = keys();
        for (var i = 0; i < all.size(); i++) {
            var kind = MenuRows.kindOf(all[i]);
            Test.assertEqualMessage(SettingsMenu.pageFor(all[i]) != null, kind == MenuRows.HOUR || kind == MenuRows.COLOR, all[i]);
        }
        Test.assertMessage(SettingsMenu.pageFor(MenuRows.COLORS) != null, "the colors");
        Test.assertMessage(SettingsMenu.pageFor(MenuRows.ABOUT) != null, "About");
        SettingsMenu.build();
        return true;
    }

}
