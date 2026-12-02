// Cumeada – menu de personalização no relógio
// (no relógio: manter UP/MENU → Mostrador → Cumeada → Personalizar/Definições)
// Autor: Ivo Barbosa
import Toybox.Lang;
import Toybox.WatchUi;

// Menu principal: uma linha por definição, com o valor atual por baixo
class CumeadaSettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => "Cumeada"});
        for (var i = 0; i < CumeadaOptions.KEYS.size(); i++) {
            var names = CumeadaOptions.names(CumeadaOptions.KINDS[i]);
            addItem(new WatchUi.MenuItem(CumeadaOptions.TITLES[i], names[CumeadaOptions.get(i)], i, {}));
        }
    }
}

class CumeadaSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    // abre a lista de opções da definição escolhida
    function onSelect(item) {
        var i = item.getId() as Number;
        var names = CumeadaOptions.names(CumeadaOptions.KINDS[i]);
        var cur = CumeadaOptions.get(i);
        var sub = new WatchUi.Menu2({:title => CumeadaOptions.TITLES[i]});
        for (var k = 0; k < names.size(); k++) {
            sub.addItem(new WatchUi.MenuItem(names[k], k == cur ? "Atual" : null, k, {}));
        }
        sub.setFocus(cur);
        WatchUi.pushView(sub, new CumeadaOptionDelegate(i, item), WatchUi.SLIDE_LEFT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// Lista de opções: guarda a escolha e volta ao menu principal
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
        parentItem.setSubLabel(CumeadaOptions.names(CumeadaOptions.KINDS[idx])[v]);
        WatchUi.requestUpdate();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
