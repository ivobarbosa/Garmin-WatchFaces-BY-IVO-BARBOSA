// Subida - climbing data field
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class SubidaApp extends Application.AppBase {
    var view as SubidaView? = null;
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { var v = new SubidaView(); view = v; return [ v ]; }
    function onSettingsChanged() {
        if (view != null) { (view as SubidaView).readSettings(); }
        WatchUi.requestUpdate();
    }
}
