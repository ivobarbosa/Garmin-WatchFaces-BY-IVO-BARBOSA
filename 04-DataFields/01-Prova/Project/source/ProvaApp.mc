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
    // settings on the watch (DFSettings.mc)
    function getSettingsView() {
        return [ new DFMenu("Prova")
            .number("DistanciaKm", DF.t("Distância", "Distance"), "999.9", "km")
            .number("DesnivelM", DF.t("Desnível D+", "Elevation gain"), "99999", "m")
            .number("Objetivo", DF.t("Objetivo (h:mm)", "Goal (h:mm)"), "99:59", "")
            .about(), new DFMenuDelegate() ];
    }
    function onSettingsChanged() {
        if (view != null) { (view as ProvaView).readSettings(); }
        WatchUi.requestUpdate();
    }
}
