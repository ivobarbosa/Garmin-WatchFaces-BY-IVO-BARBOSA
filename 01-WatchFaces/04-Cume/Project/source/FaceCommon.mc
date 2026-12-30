// Shared code of the customisable watch faces (Solar, Brasa, Aurora, Cume)
// Options, on-watch customisation menu, data readings, icons and time fonts.
// Each watch face's settings (keys, titles, defaults) are in FaceConfig.mc.
// Author: Ivo Barbosa
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;
import Toybox.WatchUi;

// ===================================================================
// Screen scale: the layouts are designed for 260x260 and scaled to the device
// (240 px: fēnix 7S / 7S Pro; 260 px: fēnix 7 / 7 Pro / 8 Solar 47 mm; 280 px: fēnix 7X / 7X Pro / 8 Solar 51 mm)
// ===================================================================
module FaceScale {
    var k as Float = 1.0;
    // 1-bit black and white screen with a round window (Instinct): everything is drawn in white
    var mono as Boolean = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_SEMI_OCTAGON;

    // call from onLayout
    function init(dc as Graphics.Dc) as Void {
        k = dc.getWidth() / 260.0;
    }

    // size of the icons: exact pixels on the 240-280 px MIP screens, scaled on the AMOLED screens (390 px and more)
    var iconK as Float = 1.0;       // below 1 while a smaller icon is drawn (FaceData.drawIconK)
    function px(v as Numeric) as Numeric {
        if (iconK < 1.0) { return Math.round(v * iconK * (k > 1.2 ? k : 1.0)).toNumber(); }
        return k > 1.2 ? Math.round(v * k).toNumber() : v;
    }

    // list of offsets of an icon, through px()
    function pxs(pts as Array<Array<Number>>) as Array<Array<Number>> {
        if (k <= 1.2 && iconK >= 1.0) { return pts; }
        var out = new Array<Array<Number>>[pts.size()];
        for (var i = 0; i < pts.size(); i++) {
            var p = pts[i];
            var q = new Array<Number>[p.size()];
            for (var j = 0; j < p.size(); j++) { q[j] = px(p[j]) as Number; }
            out[i] = q;
        }
        return out;
    }

    // design value (260 px screen) -> device pixels
    function s(v as Numeric) as Number {
        return Math.round(v * k).toNumber();
    }

    // polygon [[x, y], ...] designed for 260 px -> device pixels
    function poly(pts as Array) as Array<Array<Number>> {
        var out = new Array<Array<Number>>[pts.size()];
        for (var i = 0; i < pts.size(); i++) {
            var p = pts[i] as Array;
            out[i] = [s(p[0] as Numeric), s(p[1] as Numeric)];
        }
        return out;
    }
}

// ===================================================================
// Options
// ===================================================================
module FaceOptions {

    // Colours (64-colour palette of the MIP screen)
    const COLOR_NAMES  = ["Branco", "Laranja", "Verde-água", "Azul", "Vermelho", "Amarelo", "Verde", "Rosa", "Cinzento"];
    const COLOR_VALUES = [0xFFFFFF, 0xFFAA00, 0x00FFAA, 0x00AAFF, 0xFF0000, 0xFFFF00, 0x00FF00, 0xFF55AA, 0xAAAAAA];

    // Data for the fields (the index is the data "type")
    const DATA_NAMES = ["Passos", "Frequência cardíaca", "Body Battery", "Calorias", "Stress", "Altitude", "Bateria",
                        "Andares", "Minutos de intensidade", "Distância", "Notificações", "Intensidade solar", "Nenhum"];
    const DATA_NONE = 12;

    // Data for arcs/rings (values with a percentage) and the matching data type
    const ARC_NAMES = ["Bateria", "Objetivo de passos", "Body Battery", "Stress", "Andares", "Minutos de intensidade",
                       "Intensidade solar", "Nenhum"];
    const ARC_TO_DATA = [6, 0, 2, 4, 7, 8, 11, 12];

    // Time fonts
    const FONT_NAMES = ["Segmentos (LCD)", "Sistema", "Condensada", "Itálico"];

    // list type: 0 colours, 1 data, 2 arcs, 3 font
    function names(kind as Number) as Array<String> {
        if (kind == 0) { return COLOR_NAMES; }
        if (kind == 1) { return DATA_NAMES; }
        if (kind == 3) { return FONT_NAMES; }
        return ARC_NAMES;
    }

    function get(i) {
        var v = null;
        try {
            v = Application.Properties.getValue(FaceConfig.KEYS[i]);
        } catch (e) {
            v = null;
        }
        if (v == null || !(v instanceof Lang.Number) || v < 0 || v >= names(FaceConfig.KINDS[i]).size()) {
            v = FaceConfig.DEFAULTS[i];
        }
        return v;
    }

    function set(i, v) {
        Application.Properties.setValue(FaceConfig.KEYS[i], v);
    }

    function color(i) {
        return COLOR_VALUES[get(i)];
    }

    // data type chosen for an arc/ring
    function arcData(i) {
        return ARC_TO_DATA[get(i)];
    }
}

// ===================================================================
// On-watch customisation menu
// (UP/MENU → Watch Face → <watch face> → Customize/Settings)
// ===================================================================
// colour sample shown in the menu: a filled circle in the colour, with a grey outline
class FaceColorDot extends WatchUi.Drawable {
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

module FaceMenu {
    // the black and white Instinct has a round window and a bar instead of the arcs
    function title(s as String) as String {
        if (!FaceScale.mono) { return s; }
        if (s.equals("Arco de cima")) { return "Janela redonda"; }
        if (s.equals("Arco de baixo")) { return "Barra de baixo"; }
        return s;
    }

    // menu entry: colour lists (kind 0) get a colour sample before the name
    function item(kind as Number, label as String, sub as String?, id as Number, value as Number) as WatchUi.MenuItem {
        if (kind == 0) {
            return new WatchUi.IconMenuItem(FaceLang.t(label), sub != null ? FaceLang.t(sub) : null, id, new FaceColorDot(FaceOptions.COLOR_VALUES[value] as Number),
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

// each App adds the last row with withAbout(), after any extra items of the watch face
class FaceSettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => FaceConfig.TITLE});
        for (var i = 0; i < FaceConfig.KEYS.size(); i++) {
            if (FaceScale.mono && FaceConfig.KINDS[i] == 0) { continue; }      // no colours in black and white
            var names = FaceOptions.names(FaceConfig.KINDS[i]);
            var cur = FaceOptions.get(i);
            addItem(FaceMenu.item(FaceConfig.KINDS[i], FaceMenu.title(FaceConfig.TITLES[i] as String), names[cur], i, cur));
        }
    }

    function withAbout() as FaceSettingsMenu {
        addItem(FaceMenu.about());
        return self;
    }
}

class FaceSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var i = item.getId() as Number;
        if (i == FaceMenu.ABOUT) { return; }
        var names = FaceOptions.names(FaceConfig.KINDS[i]);
        var cur = FaceOptions.get(i);
        var sub = new WatchUi.Menu2({:title => FaceLang.t(FaceMenu.title(FaceConfig.TITLES[i] as String))});
        for (var k = 0; k < names.size(); k++) {
            sub.addItem(FaceMenu.item(FaceConfig.KINDS[i], names[k], k == cur ? "Atual" : null, k, k));
        }
        sub.setFocus(cur);
        WatchUi.pushView(sub, new FaceOptionDelegate(i, item), WatchUi.SLIDE_LEFT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class FaceOptionDelegate extends WatchUi.Menu2InputDelegate {
    var idx;
    var parentItem;

    function initialize(i, item) {
        Menu2InputDelegate.initialize();
        idx = i;
        parentItem = item;
    }

    function onSelect(item) {
        var v = item.getId() as Number;
        FaceOptions.set(idx, v);
        parentItem.setSubLabel(FaceLang.t(FaceOptions.names(FaceConfig.KINDS[idx])[v]));
        if (parentItem instanceof WatchUi.IconMenuItem) { parentItem.setIcon(new FaceColorDot(FaceOptions.COLOR_VALUES[v])); }
        WatchUi.requestUpdate();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// ===================================================================
// Data and icons
// ===================================================================
module FaceData {

    // icon/bar colour of each data type (same order as FaceOptions.DATA_NAMES)
    const DATA_COLORS = [0x00FFAA, 0xFF0000, 0x00AAFF, 0xFF5500, 0xFFAA00, 0xAAAAAA, 0x00FF00,
                         0xAAFF55, 0xFFFF00, 0xFF55AA, 0xFFFFFF, 0xFFFF00, 0x555555];

    const WAVE = [[-8, 0], [-7, 4], [-5, 3], [-4, -2], [-3, -4], [-2, -1], [0, 3], [1, 3], [2, -1], [4, -4], [5, -2], [6, 2], [8, 4]];
    const RAYS = [[5, 0, 8, 0], [4, 4, 6, 6], [0, 5, 0, 8], [-4, 4, -6, 6], [-5, 0, -8, 0], [-4, -4, -6, -6], [0, -5, 0, -8], [4, -4, 6, -6]];
    const STAIRS = [[-8, 6], [-8, 1], [-3, 1], [-3, -4], [3, -4], [3, -9], [8, -9]];

    // returns [text, fraction 0..1 (bars/arcs) or null]
    function value(t as Number) as Array {
        var act = ActivityMonitor.getInfo();
        var stats = System.getSystemStats();
        if (t == 0) {          // steps
            var steps = (act != null && act.steps != null) ? act.steps : 0;
            var goal = (act != null && act.stepGoal != null && act.stepGoal > 0) ? act.stepGoal : 10000;
            return [steps.format("%d"), steps.toFloat() / goal];
        } else if (t == 1) {   // heart rate
            return [fmt(heartRate()), null];
        } else if (t == 2) {   // Body Battery
            var bb = bodyBattery();
            return [fmt(bb), bb != null ? bb / 100.0 : null];
        } else if (t == 3) {   // calories
            return [fmt(act != null ? act.calories : null), null];
        } else if (t == 4) {   // stress
            var st = stress();
            return [fmt(st), st != null ? st / 100.0 : null];
        } else if (t == 5) {   // altitude
            var alt = altitude();
            return [alt != null ? alt.format("%d") + "m" : "--", null];
        } else if (t == 6) {   // battery
            var b = stats.battery;
            return [b.format("%d") + "%", b / 100.0];
        } else if (t == 7) {   // floors
            var fl = (act != null && (act has :floorsClimbed)) ? act.floorsClimbed : null;
            var fg = (act != null && (act has :floorsClimbedGoal) && act.floorsClimbedGoal != null && act.floorsClimbedGoal > 0) ? act.floorsClimbedGoal : 10;
            return [fmt(fl), fl != null ? fl.toFloat() / fg : null];
        } else if (t == 8) {   // intensity minutes (week)
            var am = null;
            var ag = 150;
            if (act != null && (act has :activeMinutesWeek) && act.activeMinutesWeek != null) { am = act.activeMinutesWeek.total; }
            if (act != null && (act has :activeMinutesWeekGoal) && act.activeMinutesWeekGoal != null && act.activeMinutesWeekGoal > 0) { ag = act.activeMinutesWeekGoal; }
            return [fmt(am), am != null ? am.toFloat() / ag : null];
        } else if (t == 9) {   // today's distance (the API gives centimetres)
            if (act != null && act.distance != null) {
                return [(act.distance / 100000.0).format("%.1f") + "km", null];
            }
            return ["--", null];
        } else if (t == 10) {  // notifications
            return [System.getDeviceSettings().notificationCount.format("%d"), null];
        } else if (t == 11) {  // solar intensity
            var sol = (stats has :solarIntensity) ? stats.solarIntensity : null;
            if (sol != null && sol >= 0) { return [sol.format("%d") + "%", sol / 100.0]; }
            return ["--", null];
        }
        return ["", null];
    }

    // fraction 0..1 of an arc/ring data value (or null)
    function fraction(t) {
        if (t == FaceOptions.DATA_NONE) { return null; }
        return value(t)[1];
    }

    function fmt(v) { return v != null ? v.toNumber().format("%d") : "--"; }

    function heartRate() {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) { return info.currentHeartRate; }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            if (it != null) {
                var s = it.next();
                if (s != null && s.heartRate != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) { return s.heartRate; }
            }
        }
        return null;
    }

    function bodyBattery() {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            return firstValue(SensorHistory.getBodyBatteryHistory({:period => new Time.Duration(7200), :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    // current stress: ActivityMonitor (API 5+) first, then the newest valid sample of the last 2 hours
    // (the newest sample is often empty: stress is not measured while moving)
    function stress() {
        var act = ActivityMonitor.getInfo();
        if (act != null && (act has :stressScore) && act.stressScore != null && act.stressScore >= 0) {
            return act.stressScore;
        }
        if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
            return firstValue(SensorHistory.getStressHistory({:period => new Time.Duration(7200), :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    // location for the sunrise/sunset times: the activity GPS position, else the weather location, else the last
    // known one (kept in Application.Storage), so the times do not disappear when both sources are empty
    function location() {
        var loc = null;
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentLocation != null) { loc = ai.currentLocation; }
        if (loc == null && (Toybox has :Weather)) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.observationLocationPosition != null) { loc = cc.observationLocationPosition; }
        }
        if (loc != null) {
            var d = loc.toDegrees();
            var old = Application.Storage.getValue("lastLoc");
            // write only when it moved (about 1 km), to keep storage writes rare
            if (!(old instanceof Lang.Array) || (old as Array).size() != 2
                || ((old[0] as Float) - (d[0] as Float)).abs() > 0.01 || ((old[1] as Float) - (d[1] as Float)).abs() > 0.01) {
                Application.Storage.setValue("lastLoc", [d[0].toFloat(), d[1].toFloat()]);
            }
            return loc;
        }
        var s = Application.Storage.getValue("lastLoc");
        if (s instanceof Lang.Array && (s as Array).size() == 2) {
            return new Position.Location({:latitude => s[0], :longitude => s[1], :format => :degrees});
        }
        return null;
    }

    function altitude() {
        var info = Activity.getActivityInfo();
        if (info != null && info.altitude != null) { return info.altitude.toNumber(); }
        if ((Toybox has :SensorHistory) && (SensorHistory has :getElevationHistory)) {
            return firstValue(SensorHistory.getElevationHistory({:period => 1}));
        }
        return null;
    }

    // newest valid sample of a sensor history (skips empty samples, at most 120)
    function firstValue(it) {
        if (it == null) { return null; }
        for (var i = 0; i < 120; i++) {
            var s = it.next();
            if (s == null) { return null; }
            if (s.data != null && s.data >= 0) { return s.data.toNumber(); }
        }
        return null;
    }

    // outside temperature of the phone weather, in the unit of the watch
    function temperature() as String {
        var cc = (Toybox has :Weather) ? Weather.getCurrentConditions() : null;
        if (cc == null || cc.temperature == null) { return "--"; }
        var t = (cc.temperature as Numeric).toFloat();
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) { t = t * 9 / 5 + 32; }
        return Math.round(t).toNumber().format("%d") + "°";
    }

    // icon size in device pixels
    function u(v as Number) as Number { return FaceScale.px(v) as Number; }

    // top and bottom of each icon around its centre, in pixels of the 260 px design
    const ICON_TOP = [7, 5, 9, 9, 5, 6, 5, 10, 9, 8, 6, 8];
    const ICON_BOT = [6, 7, 9, 8, 5, 6, 5, 7, 7, 8, 8, 8];

    // icon no higher than h (260 px design), with its middle on y: clear of what is above and below it
    function drawIconIn(dc, t, x, y, h) {
        var top = ICON_TOP[t] as Number;
        var bot = ICON_BOT[t] as Number;
        var f = h.toFloat() / (top + bot);
        if (f > 0.9) { f = 1.0; }
        drawIconK(dc, t, x, y + Math.round((top - bot) * f * (FaceScale.k > 1.2 ? FaceScale.k : 1.0) / 2).toNumber(), f);
    }

    // smaller icon (f below 1), where the full size would touch what is beside it
    function drawIconK(dc, t, x, y, f) {
        FaceScale.iconK = f;
        drawIcon(dc, t, x, y);
        FaceScale.iconK = 1.0;
    }

    // icon of each data type, centred on (x, y)
    function drawIcon(dc, t, x, y) {
        dc.setColor(FaceScale.mono ? Graphics.COLOR_WHITE : DATA_COLORS[t], Graphics.COLOR_TRANSPARENT);
        if (t == 0) {          // steps
            dc.fillEllipse(x - u(4), y - u(3), u(3), u(5));
            dc.fillEllipse(x + u(4), y + u(1), u(3), u(5));
        } else if (t == 1) {   // heart
            dc.fillCircle(x - u(3), y - u(1), u(4));
            dc.fillCircle(x + u(3), y - u(1), u(4));
            dc.fillPolygon([[x - u(7), y], [x + u(7), y], [x, y + u(7)]]);
        } else if (t == 2) {   // bolt (Body Battery)
            dc.fillPolygon([[x + u(3), y - u(9)], [x - u(5), y + u(1)], [x, y + u(1)], [x - u(3), y + u(9)], [x + u(5), y - u(1)], [x, y - u(1)]]);
        } else if (t == 3) {   // flame (calories)
            dc.fillCircle(x, y + u(3), u(5));
            dc.fillPolygon([[x - u(5), y + u(3)], [x + u(5), y + u(3)], [x + u(1), y - u(9)]]);
        } else if (t == 4) {   // wave (stress)
            polyline(dc, x, y, WAVE);
        } else if (t == 5) {   // mountain (altitude)
            dc.fillPolygon([[x - u(9), y + u(6)], [x - u(3), y - u(6)], [x + u(1), y - u(1)], [x + u(4), y - u(4)], [x + u(9), y + u(6)]]);
        } else if (t == 6) {   // battery icon
            drawBatteryIcon(dc, x, y, System.getSystemStats().battery, FaceScale.mono ? Graphics.COLOR_WHITE : DATA_COLORS[6]);
        } else if (t == 7) {   // stairs (floors)
            polyline(dc, x, y, STAIRS);
        } else if (t == 8) {   // stopwatch (intensity minutes)
            dc.setPenWidth(u(2));
            dc.drawCircle(x, y + u(1), u(6));
            dc.drawLine(x, y + u(1), x, y - u(3));
            dc.setPenWidth(1);
            dc.fillRectangle(x - u(2), y - u(9), u(5), u(2));
        } else if (t == 9) {   // pin (distance)
            dc.fillCircle(x, y - u(3), u(5));
            dc.fillPolygon([[x - u(5), y - u(1)], [x + u(5), y - u(1)], [x, y + u(8)]]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y - u(3), u(2));
        } else if (t == 10) {  // bell (notifications)
            dc.fillCircle(x, y - u(1), u(5));
            dc.fillRectangle(x - u(5), y - u(1), u(11), u(4));
            dc.fillRectangle(x - u(7), y + u(3), u(15), u(2));
            dc.fillCircle(x, y + u(6), u(2));
        } else if (t == 11) {  // sun (solar intensity)
            dc.fillCircle(x, y, u(3));
            dc.setPenWidth(u(2));
            var rays = FaceScale.pxs(RAYS);
            for (var i = 0; i < rays.size(); i++) {
                dc.drawLine(x + rays[i][0], y + rays[i][1], x + rays[i][2], y + rays[i][3]);
            }
            dc.setPenWidth(1);
        }
    }

    function polyline(dc, x, y, points as Array<Array<Number>>) {
        var pts = FaceScale.pxs(points);
        dc.setPenWidth(u(2));
        for (var i = 1; i < pts.size(); i++) {
            dc.drawLine(x + pts[i - 1][0], y + pts[i - 1][1], x + pts[i][0], y + pts[i][1]);
        }
        dc.setPenWidth(1);
    }

    function drawBatteryIcon(dc, x, y, batt, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawRectangle(x - u(6), y - u(5), u(12), u(10));
        dc.setPenWidth(1);
        dc.fillRectangle(x + u(6), y - u(2), u(2), u(4));
        var bw = (u(8) * batt / 100).toNumber();
        if (bw > 0) { dc.fillRectangle(x - u(4), y - u(3), bw, u(6)); }
    }

    // progress bar (grey track + filled part)
    function drawBar(dc, x, y, w, pct, color) {
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, w, u(3));
        if (pct == null || pct <= 0.0) { return; }
        if (pct > 1.0) { pct = 1.0; }
        var fw = (w * pct).toNumber();
        if (fw < 2) { fw = 2; }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, fw, u(3));
    }

    // side arc that fills from bottom to top (Garmin angles: 0 = 3 o'clock, counter-clockwise)
    function drawSideArc(dc, cx, cy, r, w, isLeft, pct, color) {
        if (pct == null || pct <= 0.01) { return; }
        if (pct > 1.0) { pct = 1.0; }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(w);
        var span = (90 * pct).toNumber();
        if (isLeft) {
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 225, norm(225 - span));
        } else {
            dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, 315, norm(315 + span));
        }
        dc.setPenWidth(1);
    }

    function norm(a) {
        while (a < 0) { a += 360; }
        while (a >= 360) { a -= 360; }
        return a;
    }
}

// ===================================================================
// Time font: 0 Segments, 1 Garmin (watch font), 2 Condensed, 3 Italic
// (Segments/Condensed/Italic are project fonts generated by gen_fonts)
// ===================================================================
class FaceHourFont {
    var font = null;
    var idx = -1;

    function initialize() { }

    function get(letra) {
        if (letra == 1) { return FaceFont.hot(); }
        if (letra != idx) {
            font = null;    // free the previous one
            if (letra == 0) { font = WatchUi.loadResource(Rez.Fonts.HoraLcd); }
            else if (letra == 2) { font = WatchUi.loadResource(Rez.Fonts.HoraCond); }
            else { font = WatchUi.loadResource(Rez.Fonts.HoraItal); }
            idx = letra;
        }
        return font;
    }

    // "HH:MM" on one line, centred on (x, y), with its own colour for hours, colon and minutes
    function drawTime(dc, x, y, letra, hh, mm, colH, colC, colM) {
        var f = get(letra);
        var wH = dc.getTextWidthInPixels(hh, f);
        var wC = dc.getTextWidthInPixels(":", f);
        var wM = dc.getTextWidthInPixels(mm, f);
        var x0 = x - (wH + wC + wM) / 2;
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(colH, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0, y, f, hh, lm);
        dc.setColor(colC, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + wH, y, f, ":", lm);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + wH + wC, y, f, mm, lm);
        return x0 + wH + wC + wM;     // end of the text (for the seconds)
    }

    // hours in the watch format (12/24 h)
    static function hourText(clock) {
        var h = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        return h.format("%02d");
    }
}

// 90° arc (grey track + value) on one side of the screen, with the data chosen in the menu
// opt = index of the arc setting; returns the data type (or DATA_NONE)
module FaceArc {
    function draw(dc, cx, cy, r, w, isLeft, opt) {
        var t = FaceOptions.arcData(opt);
        if (t == FaceOptions.DATA_NONE) { return t; }
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(w);
        if (isLeft) {
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 225, 135);
        } else {
            dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, 315, 45);
        }
        dc.setPenWidth(1);
        var color = FaceData.DATA_COLORS[t];
        if (t == 6) {   // battery: green / yellow / red
            var b = System.getSystemStats().battery;
            color = b <= 20 ? 0xFF0000 : (b <= 50 ? 0xFFFF00 : 0x00FF00);
        }
        FaceData.drawSideArc(dc, cx, cy, r, w, isLeft, FaceData.fraction(t), color);
        return t;
    }
}
