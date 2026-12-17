// Abastece - fuel and water reminders
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class AbasteceApp extends Application.AppBase {
    var view as AbasteceView? = null;
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { var v = new AbasteceView(); view = v; return [ v ]; }
    function onSettingsChanged() {
        if (view != null) { (view as AbasteceView).readSettings(); }
        WatchUi.requestUpdate();
    }
}
