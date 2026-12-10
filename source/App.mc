using Toybox.Application;
using Toybox.WatchUi;

import Toybox.Lang;


class App extends Application.AppBase {

    private var _face as Face? = null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var face = new Face();
        _face = face;
        return [face];
    }

    // A setting changed on the phone.
    function onSettingsChanged() as Void {
        var face = _face;
        if (face != null) {
            face.settingsChanged();
        }
        WatchUi.requestUpdate();
    }

}
