// Cumeada - on-watch customisation menu
// (on the watch: hold UP/MENU → Watch Face → Cumeada → Customize/Settings)
// Author: Ivo Barbosa
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// colour sample shown in the menu: a filled circle in the colour, with a grey outline
class CumeadaColorDot extends WatchUi.Drawable {
    var col as Number;

    function initialize(c as Number) {
        Drawable.initialize({});
        col = c;
    }

    function draw(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var r = (w < h ? w : h) / 2 - 2;
        if (r > 13) { r = 13; }
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(w / 2, h / 2, r);
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(w / 2, h / 2, r);
    }
}

module CumeadaMenu {
    // menu entry: colour lists (kind 0) get a colour sample before the name
    function item(kind as Number, label as String, sub as String?, id as Number, value as Number) as WatchUi.MenuItem {
        if (kind == 0) {
            return new WatchUi.IconMenuItem(FaceLang.t(label), sub != null ? FaceLang.t(sub) : null, id, new CumeadaColorDot(CumeadaOptions.COLOR_VALUES[value] as Number),
                                            {:alignment => WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT});
        }
        return new WatchUi.MenuItem(FaceLang.t(label), sub != null ? FaceLang.t(sub) : null, id, {});
    }

    // last row of the menu: version and author (FaceInfo.mc, generated when building); selecting it does nothing
    const ABOUT = 900;
    function about() as WatchUi.MenuItem {
        return new WatchUi.MenuItem(FaceLang.t("Versão") + " " + FaceInfo.VERSION, FaceLang.t("por") + " " + FaceInfo.AUTHOR, ABOUT, {});
    }
}

// Main menu: one row per setting, with the current value below
class CumeadaSettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => "Cumeada"});
        for (var i = 0; i < CumeadaOptions.KEYS.size(); i++) {
            if (CumeadaOptions.KINDS[i] == 0 && CumeadaOptions.mono()) { continue; }      // no colours in black and white
            var names = CumeadaOptions.names(CumeadaOptions.KINDS[i]);
            var cur = CumeadaOptions.get(i);
            addItem(CumeadaMenu.item(CumeadaOptions.KINDS[i], CumeadaOptions.title(i), names[cur], i, cur));
        }
        addItem(CumeadaMenu.about());
    }
}

class CumeadaSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    // opens the option list of the chosen setting
    function onSelect(item) {
        var i = item.getId() as Number;
        if (i == CumeadaMenu.ABOUT) { return; }
        var names = CumeadaOptions.names(CumeadaOptions.KINDS[i]);
        var cur = CumeadaOptions.get(i);
        var sub = new WatchUi.Menu2({:title => FaceLang.t(CumeadaOptions.title(i))});
        for (var k = 0; k < names.size(); k++) {
            sub.addItem(CumeadaMenu.item(CumeadaOptions.KINDS[i], names[k], k == cur ? "Atual" : null, k, k));
        }
        sub.setFocus(cur);
        WatchUi.pushView(sub, new CumeadaOptionDelegate(i, item), WatchUi.SLIDE_LEFT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// Option list: saves the choice and returns to the main menu
class CumeadaOptionDelegate extends WatchUi.Menu2InputDelegate {
    var idx;
    var parentItem;

    function initialize(i, item) {
        Menu2InputDelegate.initialize();
        idx = i;
        parentItem = item;
    }

    function onSelect(item) {
        var v = item.getId() as Number;
        CumeadaOptions.set(idx, v);
        parentItem.setSubLabel(FaceLang.t(CumeadaOptions.names(CumeadaOptions.KINDS[idx])[v]));
        if (parentItem instanceof WatchUi.IconMenuItem) { parentItem.setIcon(new CumeadaColorDot(CumeadaOptions.COLOR_VALUES[v])); }
        WatchUi.requestUpdate();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
