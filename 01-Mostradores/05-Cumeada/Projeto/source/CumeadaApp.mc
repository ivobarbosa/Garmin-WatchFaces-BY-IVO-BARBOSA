// Cumeada – mostrador para Garmin fēnix 7 Pro Solar
// Autor: Ivo Barbosa
// Apoiar (oferece-me um café): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CumeadaApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) { }
    function onStop(state) { }
    function getInitialView() { return [ new CumeadaView() ]; }

    // menu de personalização no relógio
    function getSettingsView() {
        return [ new CumeadaSettingsMenu(), new CumeadaSettingsDelegate() ];
    }

    // definições alteradas (no relógio ou na app do telemóvel)
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
