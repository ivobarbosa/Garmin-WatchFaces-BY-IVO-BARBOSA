// Cumeada - watch face for the Garmin fēnix 7 Pro
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CumeadaApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { return [ new CumeadaView() ]; }

    // on-watch customisation menu
    function getSettingsView() {
        return [ new CumeadaSettingsMenu(), new CumeadaSettingsDelegate() ];
    }

    // settings changed (on the watch or in the phone app)
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
