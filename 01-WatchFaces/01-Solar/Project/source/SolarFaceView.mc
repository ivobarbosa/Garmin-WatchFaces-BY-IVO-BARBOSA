// Solar Face - customisable watch face for the fēnix 7 Pro (47 mm, 260x260 MIP)
// Author: Ivo Barbosa
//
// Customisation (watch menu or Connect IQ app; see settings.txt):
//  - time font, hour, minute and accent colours (date)
//  - data at the top, left, right and bottom
//  - data of the left and right arcs
// Defaults = original look: solar intensity at the top, heart rate and Body Battery, steps,
// battery arc (left) and step goal arc (right).
// v2 layout (17/12/2026, approved by the author): metric row with icon, value and label,
// scale around the edge, legend at the end of each arc, steps of the last 7 days, battery with icon.
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

(:color)
class SolarFaceView extends WatchUi.WatchFace {

    const C_TEXT = 0xFFFFFF;
    const C_DIM  = 0xAAAAAA;
    const C_LINE = 0x555555;

    // layout (260 px design values)
    const Y_DATE = 56;
    const Y_TIME = 96;
    const Y_LINE1 = 128;
    const Y_ICON = 139;
    const Y_VALUE = 157;
    const Y_LABEL = 175;
    const Y_LINE2 = 186;
    const Y_LEG = 197;
    const Y_WEEK = 215;
    const Y_BATT = 243;
    const CELL = 63;

    const LABELS_PT = ["PASSOS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALT.", "BATERIA", "ANDARES", "MIN INT", "DIST.", "NOTIF.", "SOLAR", ""];
    const LABELS_EN = ["STEPS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALT.", "BATTERY", "FLOORS", "INT MIN", "DIST.", "NOTIF.", "SOLAR", ""];
    // short forms, only where two labels side by side would touch
    const SHORT_PT = ["PASSOS", "BPM", "BODY", "KCAL", "STRESS", "ALT.", "BAT.", "AND.", "MIN", "DIST.", "NOTIF.", "SOLAR", ""];
    const SHORT_EN = ["STEPS", "BPM", "BODY", "KCAL", "STRESS", "ALT.", "BATT.", "FLRS", "MIN", "DIST.", "NOTIF.", "SOLAR", ""];

    var cx = 130;
    var cy = 130;
    var hourFont;
    var awake = true;
    var ticks as Array<Array<Number>> = [] as Array<Array<Number>>;   // scale around the edge: [x1, y1, x2, y2, long]

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        cx = dc.getWidth() / 2;
        cy = dc.getHeight() / 2;
        FaceScale.init(dc);
        // 60 thin marks near the edge, a longer one every 5 (the side arcs sit inside them)
        ticks = [] as Array<Array<Number>>;
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6);
            var long = i % 5 == 0;
            var r1 = cx - s(long ? 11 : 7);
            var r2 = cx - s(3);
            ticks.add([Math.round(cx + r1 * Math.sin(a)).toNumber(), Math.round(cy - r1 * Math.cos(a)).toNumber(),
                       Math.round(cx + r2 * Math.sin(a)).toNumber(), Math.round(cy - r2 * Math.cos(a)).toNumber(), long ? 1 : 0]);
        }
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    // pixel size of the original -> device pixels: unchanged on the MIP screens, scaled on the AMOLED ones (390 px and more)
    function u(v as Numeric) as Numeric { return FaceScale.px(v); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);

        var clock = System.getClockTime();
        // resting screen, only on the AMOLED watches
        if (!awake) {
            if (FaceRest.draw(dc, FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min, colH, colM, false)) { return; }
        }

        // ---- Side arcs + legend (icon and value inside the lower end of each arc) ----
        var tl = FaceArc.draw(dc, cx, cy, cx - s(16), s(7), true, FaceConfig.ARCOESQ);
        var tr = FaceArc.draw(dc, cx, cy, cx - s(16), s(7), false, FaceConfig.ARCODIR);
        // a legend of four digits (1280%) next to the bars of the week: thinner bars and the legends a little further out
        var wide = dc.getTextWidthInPixels(legendText(tl), FaceFont.xt()) > s(36) || dc.getTextWidthInPixels(legendText(tr), FaceFont.xt()) > s(36);
        var lx = s(47) + (wide ? u(1) : 0);
        drawLegend(dc, tl, cx - lx);
        drawLegend(dc, tr, cx + lx);
        drawTicks(dc, tl != 6 && tr != 6);

        // ---- Top ----
        var t = FaceOptions.get(FaceConfig.TOPO);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIcon(dc, t, cx - s(20), s(32));
            dc.setColor(FaceData.DATA_COLORS[t], Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx - s(6), s(32), FaceFont.xt(), FaceData.value(t)[0], lm);
        }

        // ---- Date ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$ $2$ $3$", [info.day_of_week, info.day, info.month]).toUpper();
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, s(Y_DATE), FaceFont.tinyFor(dateStr), dateStr, mm);

        // ---- Time ----
        hourFont.drawTime(dc, cx, s(Y_TIME), FaceOptions.get(FaceConfig.LETRAHORA),
            FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, colH, colM);

        // ---- Thin lines around the metric row ----
        dc.setColor(C_LINE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(1));
        dc.drawLine(cx - s(80), s(Y_LINE1), cx + s(80), s(Y_LINE1));
        dc.drawLine(cx - s(60), s(Y_LINE2), cx + s(60), s(Y_LINE2));
        var row = [FaceOptions.get(FaceConfig.ESQUERDA), FaceOptions.get(FaceConfig.BAIXO), FaceOptions.get(FaceConfig.DIREITA)] as Array<Number>;
        var names = rowLabels(dc, row);
        var mid = middle(names);
        dc.drawLine(mid - s(CELL / 2), s(Y_LINE1 + 6), mid - s(CELL / 2), s(Y_LABEL - 9));
        dc.drawLine(mid + s(CELL / 2), s(Y_LINE1 + 6), mid + s(CELL / 2), s(Y_LABEL - 9));
        dc.setPenWidth(1);

        // ---- Metric row: left, bottom (centre) and right fields; icon, value and label ----
        drawCell(dc, row[0], cx - s(CELL), names[0]);
        drawCell(dc, row[1], mid, names[1]);
        drawCell(dc, row[2], cx + s(CELL), names[2]);

        // ---- Steps of the last 7 days ----
        drawWeek(dc, wide);

        // ---- Battery: only when no arc already shows it ----
        if (tl != 6 && tr != 6) {
            var batt = System.getSystemStats().battery;
            var bc = batt <= 20 ? 0xFF0000 : (batt <= 50 ? 0xFFFF00 : 0x00FF00);
            var bt = batt.format("%d") + "%";
            var bw = s(16) + dc.getTextWidthInPixels(bt, FaceFont.xt());
            var bx = cx - bw / 2;
            FaceData.drawBatteryIcon(dc, bx + s(6), s(Y_BATT), batt, bc);
            dc.setColor(bc, Graphics.COLOR_TRANSPARENT);
            dc.drawText(bx + s(16), s(Y_BATT), FaceFont.xt(), bt, lm);
        }
    }

    // scale around the edge; the marks at the bottom are left out when the battery is written there
    function drawTicks(dc, batteryBelow) {
        dc.setPenWidth(u(1));
        for (var i = 0; i < ticks.size(); i++) {
            if (batteryBelow && i >= 28 && i <= 32) { continue; }
            var k = ticks[i];
            dc.setColor(k[4] == 1 ? C_DIM : C_LINE, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(k[0], k[1], k[2], k[3]);
        }
        dc.setPenWidth(1);
    }

    // legend of a side arc: icon of its data and the value, in the colour of the arc
    function drawLegend(dc, t, x) {
        if (t == FaceOptions.DATA_NONE) { return; }
        var color = FaceData.DATA_COLORS[t];
        if (t == 6) {
            var b = System.getSystemStats().battery;
            color = b <= 20 ? 0xFF0000 : (b <= 50 ? 0xFFFF00 : 0x00FF00);
            FaceData.drawBatteryIcon(dc, x, s(Y_LEG), b, color);
        } else {
            FaceData.drawIcon(dc, t, x, s(Y_LEG));
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, s(Y_LEG + 14), FaceFont.xt(), legendText(t), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // goal-based data (steps, floors, intensity minutes): percentage of the goal
    function legendText(t) as String {
        if (t == FaceOptions.DATA_NONE) { return ""; }
        var v = FaceData.value(t);
        if ((t == 0 || t == 7 || t == 8) && v[1] != null) { return ((v[1] as Float) * 100).toNumber().format("%d") + "%"; }
        return v[0] as String;
    }

    // one cell of the metric row: icon above, value, label (word or unit) below
    function drawCell(dc, t, x, lb as String) {
        if (t == FaceOptions.DATA_NONE) { return; }
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        FaceData.drawIcon(dc, t, x, s(Y_ICON));
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        var v = FaceData.value(t)[0] as String;
        // from 100 km (or miles) up, without decimals
        var dot = t == 9 ? v.find(".") : null;
        if (dot != null && dot >= 3) { v = (v.substring(0, dot) as String) + v.substring(dot + 2, v.length()); }
        // a value wider than the cell (e.g. 42.2km) goes in the smaller font
        var f = dc.getTextWidthInPixels(v, FaceFont.tiny()) > s(CELL) - u(3) ? FaceFont.xt() : FaceFont.tiny();
        dc.drawText(x, s(Y_VALUE), f, v, mm);
        dc.setColor(C_DIM, Graphics.COLOR_TRANSPARENT);
        var w = dc.getTextWidthInPixels(lb, FaceFont.xt());
        if ((x - cx).abs() > s(CELL) / 2 && w > s(CELL) - u(2) && lb.equals("BODY BAT")) {
            // "BODY BAT" is wider than the cell: narrower space and clear of both the side arc and the next label
            var w1 = dc.getTextWidthInPixels("BODY", FaceFont.xt());
            var w2 = dc.getTextWidthInPixels("BAT", FaceFont.xt());
            w = w1 + u(3) + w2;
            var x0 = x > cx ? cx + s(95) - w : cx - s(95);
            var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
            dc.drawText(x0, s(Y_LABEL), FaceFont.xt(), "BODY", lm);
            dc.drawText(x0 + w1 + u(3), s(Y_LABEL), FaceFont.xt(), "BAT", lm);
            return;
        }
        dc.drawText(x, s(Y_LABEL), FaceFont.xt(), lb, mm);
    }

    // short label of each data type, in the watch language
    function label(t) {
        if (t == 2 && cx < 130) { return "BODY"; }      // 240 px: "BODY BAT" would touch the arc
        var pt = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR;
        return (pt ? LABELS_PT : LABELS_EN)[t];
    }

    // centre of the middle cell; 260 px: a wide "BODY BAT" in an outer cell needs room, so it moves 3 px away from it
    function middle(names as Array<String>) {
        var mid = cx;
        if (cx == 130) {
            if (names[2].equals("BODY BAT")) { mid -= 3; }
            if (names[0].equals("BODY BAT")) { mid += 3; }
        }
        return mid;
    }

    // labels of the metric row; where two of them would touch, the wider one takes its short form, then the other one
    function rowLabels(dc, row as Array<Number>) as Array<String> {
        var names = [label(row[0]), label(row[1]), label(row[2])] as Array<String>;
        var pt = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR;
        var brief = (pt ? SHORT_PT : SHORT_EN) as Array<String>;
        // 240 px: the longest names (floors, battery in English) would touch the side arcs
        for (var i = 0; i < 3; i += 2) {
            if (cx < 130 && dc.getTextWidthInPixels(names[i], FaceFont.xt()) > 60) { names[i] = brief[row[i]]; }
        }
        for (var i = 0; i < 2; i++) {
            if (!touching(dc, names, i)) { continue; }
            var a = dc.getTextWidthInPixels(names[i], FaceFont.xt()) >= dc.getTextWidthInPixels(names[i + 1], FaceFont.xt()) ? i : i + 1;
            names[a] = brief[row[a]];
            if (touching(dc, names, i)) { a = 2 * i + 1 - a; names[a] = brief[row[a]]; }
        }
        return names;
    }

    // less than 3 px between the labels of cells i and i + 1
    function touching(dc, names as Array<String>, i as Number) as Boolean {
        var a = names[i];
        var b = names[i + 1];
        if (a.length() == 0 || b.length() == 0) { return false; }
        var mid = middle(names);
        var side = s(CELL);
        var outer = i == 0 ? a : b;
        var w = dc.getTextWidthInPixels(outer, FaceFont.xt());
        // inner end of the outer label, from the centre ("BODY BAT" ends at the side arc, see drawCell)
        var from = side - w / 2;
        if (outer.equals("BODY BAT") && w > side - u(2)) {
            from = s(95) - dc.getTextWidthInPixels("BODY", FaceFont.xt()) - u(3) - dc.getTextWidthInPixels("BAT", FaceFont.xt());
        }
        var half = dc.getTextWidthInPixels(i == 0 ? b : a, FaceFont.xt()) / 2;
        return from - half - (i == 0 ? cx - mid : mid - cx) < u(3);
    }

    // steps of the last 6 days + today as bars (today in the steps colour), with a caption
    function drawWeek(dc, thin as Boolean) {
        var vals = new Array<Number>[7];
        var hist = ActivityMonitor.getHistory();
        for (var i = 0; i < 6; i++) {
            var st = 0;
            if (hist != null && i < hist.size() && hist[i] != null && hist[i].steps != null) { st = hist[i].steps; }
            vals[5 - i] = st;
        }
        var act = ActivityMonitor.getInfo();
        vals[6] = (act != null && act.steps != null) ? act.steps : 0;
        var mx = (act != null && act.stepGoal != null && act.stepGoal > 0) ? act.stepGoal : 10000;
        for (var i = 0; i < 7; i++) { if (vals[i] > mx) { mx = vals[i]; } }
        var bw = s(5) - (thin ? u(1) : 0);
        var gap = u(2);
        var x0 = cx - (7 * bw + 6 * gap) / 2;
        var yb = s(Y_WEEK);
        var hMax = s(20);
        for (var i = 0; i < 7; i++) {
            var h = (hMax * vals[i] / mx).toNumber();
            if (h < 1) { h = 1; }
            dc.setColor(i == 6 ? FaceData.DATA_COLORS[0] : C_DIM, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x0 + i * (bw + gap), yb - h, bw, h);
        }
        var pt = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR;
        dc.setColor(C_DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, s(Y_WEEK + 13), FaceFont.xt(), pt ? "PASSOS 7 DIAS" : "STEPS 7 DAYS",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
