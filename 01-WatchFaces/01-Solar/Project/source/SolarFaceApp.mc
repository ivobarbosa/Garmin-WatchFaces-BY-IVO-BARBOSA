// Solar Face - customisable watch face
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class SolarFaceApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { return [ new SolarFaceView() ]; }

    // on-watch customisation menu (FaceCommon.mc)
    function getSettingsView() {
        return [ new FaceSettingsMenu().withAbout(), new FaceSettingsDelegate() ];
    }

    // settings changed (on the watch or in the phone app)
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
