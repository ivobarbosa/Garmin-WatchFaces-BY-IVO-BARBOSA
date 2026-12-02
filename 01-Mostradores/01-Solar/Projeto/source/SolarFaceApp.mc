// Solar Face – mostrador personalizável
// Autor: Ivo Barbosa
// Apoiar (oferece-me um café): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class SolarFaceApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) { }
    function onStop(state) { }
    function getInitialView() { return [ new SolarFaceView() ]; }

    // menu de personalização no relógio (FaceCommon.mc)
    function getSettingsView() {
        return [ new FaceSettingsMenu(), new FaceSettingsDelegate() ];
    }

    // definições alteradas (no relógio ou na app do telemóvel)
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
