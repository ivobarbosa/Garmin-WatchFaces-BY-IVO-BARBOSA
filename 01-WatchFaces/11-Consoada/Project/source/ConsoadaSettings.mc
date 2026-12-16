// Consoada - own settings: style, background colour and Christmas countdown
// (the hour colour and the 3 data fields are the shared settings of FaceCommon.mc)
// Author: Ivo Barbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

module ConsoadaOptions {
    const STYLE = 0;          // 0..6 the styles of the view, 7 another one each day
    const STYLE_RANDOM = 7;
    const BACKGROUND = 1;
    const COUNTDOWN = 2;      // 0 yes, 1 no
    const MENU_ID = 100;      // menu ids 100..102 (the shared settings use 0..n)

    const KEYS = ["Estilo", "CorFundo", "Contagem"];
    const TITLES = ["Estilo", "Cor de fundo", "Contagem do Natal"];

    // dark backgrounds of the MIP palette and the ring track drawn on each (one tone up, or grey where that
    // tone would hide the green/red ring)
    const BG_NAMES  = ["Azul-noite", "Preto", "Pinheiro", "Vinho", "Roxo", "Azul", "Cinzento"];
    const BG_VALUES = [0x000055, 0x000000, 0x005500, 0x550000, 0x550055, 0x0000AA, 0x555555];
    const TRACKS    = [0x0000AA, 0x555555, 0x555555, 0x555555, 0xAA00AA, 0x0055FF, 0xAAAAAA];

    function names(i as Number) as Array<String> {
        if (i == STYLE) {
            if (System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR) {
                return ["Pai Natal", "Gorro na hora", "Noite de Natal", "Pai Natal a acenar", "Analógico", "Rena", "Trenó", "Aleatório (um por dia)"];
            }
            return ["Santa Claus", "Hat on the time", "Christmas night", "Waving Santa", "Analogue", "Reindeer", "Sleigh", "Random (daily)"];
        }
        if (i == BACKGROUND) { return BG_NAMES; }
        return ["Sim", "Não"];
    }

    function get(i as Number) as Number {
        var v = null;
        try {
            v = Application.Properties.getValue(KEYS[i]);
        } catch (e) {
            v = null;
        }
        if (v instanceof Lang.Number && v >= 0 && v < names(i).size()) { return v; }
        return 0;
    }

    function set(i as Number, v as Number) as Void {
        Application.Properties.setValue(KEYS[i], v);
    }

    // menu row: the background list shows a colour sample before the name
    function item(i as Number, label as String, sub as String?, id as Number, value as Number) as WatchUi.MenuItem {
        if (i == BACKGROUND) {
            return new WatchUi.IconMenuItem(label, sub, id, new FaceColorDot(BG_VALUES[value]),
                                            {:alignment => WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT});
        }
        return new WatchUi.MenuItem(label, sub, id, {});
    }
}

// the 3 own settings come first (style, background, countdown), then the shared ones; withAbout() adds the last row
class ConsoadaSettingsMenu extends FaceSettingsMenu {
    function initialize() {
        FaceSettingsMenu.initialize();
        var n = FaceConfig.KEYS.size();
        var shared = new Array<WatchUi.MenuItem>[n];
        for (var k = 0; k < n; k++) {
            shared[k] = getItem(0) as WatchUi.MenuItem;
            deleteItem(0);
        }
        for (var i = 0; i < ConsoadaOptions.KEYS.size(); i++) {
            var cur = ConsoadaOptions.get(i);
            addItem(ConsoadaOptions.item(i, ConsoadaOptions.TITLES[i], ConsoadaOptions.names(i)[cur], ConsoadaOptions.MENU_ID + i, cur));
        }
        for (var k = 0; k < n; k++) { addItem(shared[k]); }
    }
}

class ConsoadaSettingsDelegate extends FaceSettingsDelegate {
    function initialize() {
        FaceSettingsDelegate.initialize();
    }

    function onSelect(item) {
        var id = item.getId() as Number;
        if (id < ConsoadaOptions.MENU_ID || id >= ConsoadaOptions.MENU_ID + ConsoadaOptions.KEYS.size()) {
            FaceSettingsDelegate.onSelect(item);
            return;
        }
        var i = id - ConsoadaOptions.MENU_ID;
        var names = ConsoadaOptions.names(i);
        var cur = ConsoadaOptions.get(i);
        var sub = new WatchUi.Menu2({:title => ConsoadaOptions.TITLES[i]});
        for (var k = 0; k < names.size(); k++) {
            sub.addItem(ConsoadaOptions.item(i, names[k], k == cur ? "Atual" : null, k, k));
        }
        sub.setFocus(cur);
        WatchUi.pushView(sub, new ConsoadaOptionDelegate(i, item), WatchUi.SLIDE_LEFT);
    }
}

class ConsoadaOptionDelegate extends WatchUi.Menu2InputDelegate {
    var idx as Number;
    var parentItem;

    function initialize(i as Number, item) {
        Menu2InputDelegate.initialize();
        idx = i;
        parentItem = item;
    }

    function onSelect(item) {
        var v = item.getId() as Number;
        ConsoadaOptions.set(idx, v);
        parentItem.setSubLabel(ConsoadaOptions.names(idx)[v]);
        if (parentItem instanceof WatchUi.IconMenuItem) { parentItem.setIcon(new FaceColorDot(ConsoadaOptions.BG_VALUES[v])); }
        WatchUi.requestUpdate();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
