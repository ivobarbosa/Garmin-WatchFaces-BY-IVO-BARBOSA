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
    // settings on the watch (DFSettings.mc)
    function getSettingsView() {
        return [ new DFMenu("Abastece")
            .number("GelMin", DF.t("Gel a cada", "Gel every"), "299", "min")
            .number("AguaMin", DF.t("Água a cada", "Water every"), "299", "min")
            .toggle("Vibrar", DF.t("Vibração", "Vibration"))
            .toggle("Som", DF.t("Som", "Sound"))
            .toggle("Repetir", DF.t("Repetir 30 s depois", "Repeat after 30 s"))
            .about(), new DFMenuDelegate() ];
    }
    function onSettingsChanged() {
        if (view != null) { (view as AbasteceView).readSettings(); }
        WatchUi.requestUpdate();
    }
}
