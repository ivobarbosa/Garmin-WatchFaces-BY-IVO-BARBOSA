// Prova - race data field
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class ProvaApp extends Application.AppBase {
    var view as ProvaView? = null;
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { var v = new ProvaView(); view = v; return [ v ]; }
    function onSettingsChanged() {
        if (view != null) { (view as ProvaView).readSettings(); }
        WatchUi.requestUpdate();
    }
}
