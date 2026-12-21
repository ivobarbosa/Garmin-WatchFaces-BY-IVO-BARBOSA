// Settings on the watch for the data fields (copy to source\ of each data field; identical in all of them)
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Menu with one row per setting. A number row opens a digit editor described by a pattern:
// each digit is the highest one allowed in that place and ":" or "." stays as it is ("99:59", "999.9", "9999").
class DFMenu extends WatchUi.Menu2 {
    function initialize(title as String) { Menu2.initialize({ :title => title }); }

    function number(key as String, label as String, pattern as String, unit as String) as DFMenu {
        addItem(new WatchUi.MenuItem(label, DFMenu.show(key, pattern, unit), [key, pattern, unit], null));
        return self;
    }
    function toggle(key as String, label as String) as DFMenu {
        addItem(new WatchUi.ToggleMenuItem(label, null, key, DF.flag(key, true), null));
        return self;
    }
    // START goes to the next name of the list; the setting is its position
    function choice(key as String, label as String, names as Array<String>) as DFMenu {
        addItem(new WatchUi.MenuItem(label, names[DF.num(key, 0.0).toNumber() % names.size()], new DFChoice(key, names), null));
        return self;
    }
    function about() as DFMenu {
        addItem(new WatchUi.MenuItem(DF.t("Versão ", "Version ") + FaceInfo.VERSION,
                                     DF.t("por ", "by ") + FaceInfo.AUTHOR, "", null));
        return self;
    }

    // value as shown under the label
    static function show(key as String, pattern as String, unit as String) as String {
        if (pattern.find(":") != null) {
            var m = DF.hm(key).toNumber();
            return m > 0 ? (m / 60).toString() + ":" + (m % 60).format("%02d") + " h" : DF.t("Sem objetivo", "No goal");
        }
        var v = DF.num(key, 0.0);
        if (v <= 0.0) { return key.equals("DistanciaKm") ? DF.t("Usa o percurso", "From the course") : DF.t("Desligado", "Off"); }
        return (pattern.find(".") != null ? DF.dec1(v) : v.toNumber().toString()) + " " + unit;
    }
}

class DFChoice {
    var key as String;
    var names as Array<String>;
    function initialize(k as String, n as Array<String>) { key = k; names = n; }
}

class DFMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }
    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (item instanceof WatchUi.ToggleMenuItem) {
            Application.Properties.setValue(id as String, (item as WatchUi.ToggleMenuItem).isEnabled());
            Application.getApp().onSettingsChanged();
        } else if (id instanceof DFChoice) {
            var ch = id as DFChoice;
            var i = (DF.num(ch.key, 0.0).toNumber() + 1) % ch.names.size();
            Application.Properties.setValue(ch.key, i);
            item.setSubLabel(ch.names[i]);
            Application.getApp().onSettingsChanged();
        } else if (id instanceof Array) {
            var a = id as Array<String>;
            var v = new DFDigits(item.getLabel(), a[0], a[1], a[2]);
            WatchUi.pushView(v, new DFDigitsDelegate(v, item, a), WatchUi.SLIDE_LEFT);
        }
    }
}

// Digit editor, drawn here because the system picker has a white background on some watches.
// UP / DOWN (or a tap above / below) change the digit, START (or a tap on the number) goes to the next one and saves after the last;
// BACK goes to the previous digit and leaves without saving from the first.
class DFDigits extends WatchUi.View {
    var title as String;
    var unit as String;
    var chars as Array<Char>;
    var digits as Array<Number>;      // -1 for ":" and "."
    var pos as Number = 0;

    function initialize(name as String, key as String, pattern as String, u as String) {
        View.initialize();
        title = name; unit = u;
        chars = pattern.toCharArray();
        // the value as one whole number: h:mm -> hhmm, one decimal -> tenths
        var v = 0;
        if (pattern.find(":") != null) { var m = DF.hm(key).toNumber(); v = (m / 60) * 100 + m % 60; unit = "h:min"; }
        else { v = Math.round(DF.num(key, 0.0) * (pattern.find(".") != null ? 10 : 1)).toNumber(); }
        digits = new Array<Number>[chars.size()];
        for (var i = chars.size() - 1; i >= 0; i--) {
            var n = top(i);
            if (n < 0) { digits[i] = -1; } else { digits[i] = v % 10; v /= 10; if (digits[i] > n) { digits[i] = n; } }
        }
    }
    // highest digit allowed in a place, -1 for ":" and "."
    function top(i as Number) as Number { var n = chars[i].toString().toNumber(); return n != null ? n : -1; }

    function change(d as Number) as Void {
        var n = top(pos) + 1;
        digits[pos] = (digits[pos] + d + n) % n;
        WatchUi.requestUpdate();
    }
    // next (1) or previous (-1) digit; false when there is none
    function move(d as Number) as Boolean {
        var p = pos + d;
        while (p >= 0 && p < digits.size() && digits[p] < 0) { p += d; }
        if (p < 0 || p >= digits.size()) { return false; }
        pos = p;
        WatchUi.requestUpdate();
        return true;
    }
    function value() as Number {
        var v = 0;
        for (var i = 0; i < digits.size(); i++) { if (digits[i] >= 0) { v = v * 10 + digits[i]; } }
        return v;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        DF.dark = true;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var f = Graphics.FONT_NUMBER_MEDIUM;
        var cw = dc.getTextWidthInPixels("0", f) + 4;
        var sw = cw / 2;
        var tw = 0;
        for (var i = 0; i < digits.size(); i++) { tw += digits[i] < 0 ? sw : cw; }
        DF.text(dc, w / 2, h * 20 / 100, Graphics.FONT_XTINY, title, DF.grey());
        DF.text(dc, w / 2, h * 80 / 100, Graphics.FONT_XTINY, unit, DF.grey());
        var x = (w - tw) / 2;
        var y = h / 2;
        var a = DF.s(34, h);
        for (var i = 0; i < digits.size(); i++) {
            var c = digits[i] < 0 ? sw : cw;
            var m = x + c / 2;
            if (digits[i] < 0) {
                dc.setColor(DF.grey(), Graphics.COLOR_TRANSPARENT);
                if (chars[i] == ':') { dc.fillCircle(m, y - 8, 3); dc.fillCircle(m, y + 8, 3); }
                else { dc.fillCircle(m, y + DF.s(18, h), 3); }
            } else {
                DF.text(dc, m, y, f, digits[i].toString(), i == pos ? DF.orange() : DF.fg());
                if (i == pos) {
                    dc.setColor(DF.orange(), Graphics.COLOR_TRANSPARENT);
                    dc.fillPolygon([[m - 7, y - a], [m + 7, y - a], [m, y - a - 9]]);
                    dc.fillPolygon([[m - 7, y + a], [m + 7, y + a], [m, y + a + 9]]);
                }
            }
            x += c;
        }
    }
}

class DFDigitsDelegate extends WatchUi.BehaviorDelegate {
    var view as DFDigits;
    var item as WatchUi.MenuItem;
    var id as Array<String>;
    function initialize(v as DFDigits, i as WatchUi.MenuItem, a as Array<String>) { BehaviorDelegate.initialize(); view = v; item = i; id = a; }
    function onPreviousPage() as Boolean { view.change(1); return true; }
    function onNextPage() as Boolean { view.change(-1); return true; }
    function onKey(e as WatchUi.KeyEvent) as Boolean {
        if (e.getKey() != WatchUi.KEY_ENTER) { return false; }
        next();
        return true;
    }
    function onTap(e as WatchUi.ClickEvent) as Boolean {
        var y = e.getCoordinates()[1];
        var h = System.getDeviceSettings().screenHeight;
        if (y < h * 38 / 100) { view.change(1); } else if (y > h * 62 / 100) { view.change(-1); } else { next(); }
        return true;
    }
    function onBack() as Boolean {
        if (!view.move(-1)) { WatchUi.popView(WatchUi.SLIDE_RIGHT); }
        return true;
    }
    function next() as Void {
        if (view.move(1)) { return; }
        var v = view.value();
        var p = id[1];
        if (p.find(":") != null) { Application.Properties.setValue(id[0], v > 0 ? (v / 100).toString() + ":" + (v % 100).format("%02d") : ""); }
        else if (p.find(".") != null) { Application.Properties.setValue(id[0], v / 10.0); }
        else { Application.Properties.setValue(id[0], v); }
        item.setSubLabel(DFMenu.show(id[0], p, id[2]));
        Application.getApp().onSettingsChanged();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
