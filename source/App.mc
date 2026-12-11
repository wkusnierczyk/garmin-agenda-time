using Toybox.Application;
using Toybox.System;
using Toybox.WatchUi;

import Toybox.Lang;


// (:background), since the background service starts from the application's class too. It loads
// nothing else of the face, so the members that reach the face are told apart: the system calls them
// in the foreground alone.
(:background)
class App extends Application.AppBase {

    // The face, once there is one: never in the background.
    private var _face as WeakReference? = null;

    function initialize() {
        AppBase.initialize();
    }

    (:typecheck(disableBackgroundCheck))
    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        FeedSchedule.update();
        var face = new Face();
        _face = face.weak();
        return [face];
    }

    // The settings on the watch.
    (:typecheck(disableBackgroundCheck))
    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        SettingsMenu.changed = method(:onSettingsChanged);
        return SettingsMenu.build();
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new FeedService()];
    }

    // A setting changed, on the phone or in the watch's menu.
    (:typecheck(disableBackgroundCheck))
    function onSettingsChanged() as Void {
        FeedSchedule.update();
        // It makes the face read the events again too, which a new address has just emptied.
        var face = _shown();
        if (face != null) {
            face.settingsChanged();
        }
        WatchUi.requestUpdate();
    }

    // The service stored new events (FeedService).
    (:typecheck(disableBackgroundCheck))
    function onBackgroundData(data as Application.PersistableType) as Void {
        var face = _shown();
        if (face != null) {
            face.eventsChanged();
            WatchUi.requestUpdate();
        }
    }

    (:typecheck(disableBackgroundCheck))
    private function _shown() as Face? {
        var face = _face;
        return face != null ? face.get() as Face? : null;
    }

}
