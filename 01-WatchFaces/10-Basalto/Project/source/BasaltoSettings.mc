// Basalto - time font setting: the 4 shared fonts of FaceCommon.mc plus Oxanium (the default)
// Author: Ivo Barbosa
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

module BasaltoOptions {
    const KEY = "LetraHora";
    const TITLE = "Letra da hora";
    const MENU_FONT = 100;
    const OXANIUM = 0;
    const SYSTEM = 2;

    function names() as Array<String> {
        return ["Oxanium", "Segmentos (LCD)", "Sistema", "Condensada", "Itálico"];
    }

    function font() as Number {
        var v = null;
        try {
            v = Application.Properties.getValue(KEY);
        } catch (e) {
            v = null;
        }
        if (v instanceof Lang.Number && v >= 0 && v < names().size()) { return v; }
        return OXANIUM;
    }

    function setFont(v as Number) as Void {
        Application.Properties.setValue(KEY, v);
    }
}

// keeps only the chosen font in memory
class BasaltoHourFont {
    var font = null;
    var idx as Number = -1;

    function initialize() { }

    // maxW = width available for two digits
    function get(dc, letra as Number, maxW as Number) {
        if (letra != idx) {
            font = null;    // free the previous one
            if (letra == BasaltoOptions.OXANIUM) { font = WatchUi.loadResource(Rez.Fonts.HoraOxan); }
            else if (letra == 1) { font = WatchUi.loadResource(Rez.Fonts.HoraLcd); }
            else if (letra == BasaltoOptions.SYSTEM) { font = systemFont(dc, maxW); }
            else if (letra == 3) { font = WatchUi.loadResource(Rez.Fonts.HoraCond); }
            else { font = WatchUi.loadResource(Rez.Fonts.HoraItal); }
            idx = letra;
        }
        return font;
    }

    // largest number font of the watch that fits the hexagon
    function systemFont(dc, maxW as Number) {
        if (dc.getTextWidthInPixels("00", Graphics.FONT_NUMBER_HOT) <= maxW) { return Graphics.FONT_NUMBER_HOT; }
        if (dc.getTextWidthInPixels("00", Graphics.FONT_NUMBER_MEDIUM) <= maxW) { return Graphics.FONT_NUMBER_MEDIUM; }
        return Graphics.FONT_NUMBER_MILD;
    }
}

class BasaltoSettingsMenu extends FaceSettingsMenu {
    function initialize() {
        FaceSettingsMenu.initialize();
        addItem(new WatchUi.MenuItem(FaceLang.t(BasaltoOptions.TITLE), FaceLang.t(BasaltoOptions.names()[BasaltoOptions.font()]), BasaltoOptions.MENU_FONT, {}));
    }
}

class BasaltoSettingsDelegate extends FaceSettingsDelegate {
    function initialize() {
        FaceSettingsDelegate.initialize();
    }

    function onSelect(item) {
        if ((item.getId() as Number) != BasaltoOptions.MENU_FONT) {
            FaceSettingsDelegate.onSelect(item);
            return;
        }
        var names = BasaltoOptions.names();
        var cur = BasaltoOptions.font();
        var sub = new WatchUi.Menu2({:title => FaceLang.t(BasaltoOptions.TITLE)});
        for (var k = 0; k < names.size(); k++) {
            sub.addItem(new WatchUi.MenuItem(FaceLang.t(names[k]), k == cur ? FaceLang.t("Atual") : null, k, {}));
        }
        sub.setFocus(cur);
        WatchUi.pushView(sub, new BasaltoFontDelegate(item), WatchUi.SLIDE_LEFT);
    }
}

class BasaltoFontDelegate extends WatchUi.Menu2InputDelegate {
    var parentItem;

    function initialize(item) {
        Menu2InputDelegate.initialize();
        parentItem = item;
    }

    function onSelect(item) {
        var v = item.getId() as Number;
        BasaltoOptions.setFont(v);
        parentItem.setSubLabel(FaceLang.t(BasaltoOptions.names()[v]));
        WatchUi.requestUpdate();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
