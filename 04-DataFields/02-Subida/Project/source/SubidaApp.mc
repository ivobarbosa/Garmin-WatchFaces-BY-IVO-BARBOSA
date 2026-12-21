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
    // settings on the watch (DFSettings.mc)
    function getSettingsView() {
        return [ new DFMenu("Subida")
            .number("AltitudeCume", DF.t("Altitude do cume", "Summit altitude"), "9999", "m")
            .number("DesnivelM", DF.t("Ou desnível D+", "Or elevation gain"), "99999", "m")
            .about(), new DFMenuDelegate() ];
    }
    function onSettingsChanged() {
        if (view != null) { (view as SubidaView).readSettings(); }
        WatchUi.requestUpdate();
    }
}
