// Basalto - hexagonal data watch face
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class BasaltoApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { return [ new BasaltoView() ]; }

    // on-watch customisation menu (FaceCommon.mc + the time font in BasaltoSettings.mc)
    function getSettingsView() {
        return [ new BasaltoSettingsMenu().withAbout(), new BasaltoSettingsDelegate() ];
    }

    // settings changed (on the watch or in the phone app)
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
