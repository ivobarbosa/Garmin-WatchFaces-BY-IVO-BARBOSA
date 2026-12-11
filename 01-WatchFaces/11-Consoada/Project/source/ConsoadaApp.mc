// Consoada - Christmas watch face with two styles (Santa Claus / Santa hat on the time)
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class ConsoadaApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { return [ new ConsoadaView() ]; }

    // on-watch customisation menu (FaceCommon.mc + style, background and countdown in ConsoadaSettings.mc)
    function getSettingsView() {
        return [ new ConsoadaSettingsMenu().withAbout(), new ConsoadaSettingsDelegate() ];
    }

    // settings changed (on the watch or in the phone app)
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
