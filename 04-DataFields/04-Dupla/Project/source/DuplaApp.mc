// Dupla - two of the data fields (Prova, Subida, Abastece) in one: a watch takes only two Connect IQ fields per activity
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class DuplaApp extends Application.AppBase {
    var view as DuplaView? = null;
    function initialize() { AppBase.initialize(); }
    function onStart(state) { FaceInfo.store(); }
    function onStop(state) { }
    function getInitialView() { var v = new DuplaView(); view = v; return [ v ]; }
    // settings on the watch (DFSettings.mc)
    function getSettingsView() {
        var names = [DF.t("Prova", "Prova (finish)"), DF.t("Subida", "Subida (climb)"), DF.t("Abastece", "Abastece (fuel)")];
        return [ new DFMenu("Dupla")
            .choice("EmCima", DF.t("Em cima", "Top"), names)
            .choice("EmBaixo", DF.t("Em baixo", "Bottom"), names)
            .number("DistanciaKm", DF.t("Distância", "Distance"), "999.9", "km")
            .number("DesnivelM", DF.t("Desnível D+", "Elevation gain"), "99999", "m")
            .number("Objetivo", DF.t("Objetivo (h:mm)", "Goal (h:mm)"), "99:59", "")
            .number("AltitudeCume", DF.t("Altitude do cume", "Summit altitude"), "9999", "m")
            .number("GelMin", DF.t("Gel a cada", "Gel every"), "299", "min")
            .number("AguaMin", DF.t("Água a cada", "Water every"), "299", "min")
            .toggle("Vibrar", DF.t("Vibração", "Vibration"))
            .toggle("Som", DF.t("Som", "Sound"))
            .toggle("Repetir", DF.t("Repetir 30 s depois", "Repeat after 30 s"))
            .about(), new DFMenuDelegate() ];
    }
    function onSettingsChanged() {
        if (view != null) { (view as DuplaView).readSettings(); }
        WatchUi.requestUpdate();
    }
}
