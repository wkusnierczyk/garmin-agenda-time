using Toybox.Test;

import Toybox.Lang;


(:test)
class ColorsTest {

    // The simulator's dimHex on the design's blue and orange.
    (:test)
    static function dimming(logger as Test.Logger) as Boolean {
        Test.assertEqual(Colors.dim(0x3D8BFF, 0.4f), 0x183866);
        Test.assertEqual(Colors.dim(0xFFB020, 0.4f), 0x66460D);
        Test.assertEqual(Colors.dim(0xFFFFFF, 1.0f), 0xFFFFFF);
        Test.assertEqual(Colors.dim(0xFFFFFF, 0.0f), 0);
        return true;
    }

    (:test)
    static function upcomingFadesOverHalfAnHour(logger as Test.Logger) as Boolean {
        LayoutTest.near(logger, "at its start", Colors.upcomingShare(0), 1.0f);
        LayoutTest.near(logger, "10 minutes ahead", Colors.upcomingShare(10), 0.7333f);
        LayoutTest.near(logger, "30 minutes ahead", Colors.upcomingShare(30), 0.2f);
        LayoutTest.near(logger, "hours ahead", Colors.upcomingShare(300), 0.2f);
        return true;
    }

    (:test)
    static function colorsAreTypedInHexadecimal(logger as Test.Logger) as Boolean {
        Test.assertEqual(0x3D8BFF, Colors.parse("#3D8BFF"));
        Test.assertEqual(0x3D8BFF, Colors.parse(" 3d8bff "));
        Test.assertEqual(0, Colors.parse("#000000"));
        Test.assertMessage(Colors.parse("") == null, "nothing typed");
        Test.assertMessage(Colors.parse("#FFF") == null, "too short");
        Test.assertMessage(Colors.parse("#3D8BFF0") == null, "too long");
        Test.assertMessage(Colors.parse("orange") == null, "a name");
        Test.assertEqual(Colors.toText(0x0000FF), "#0000FF");
        return true;
    }

}
