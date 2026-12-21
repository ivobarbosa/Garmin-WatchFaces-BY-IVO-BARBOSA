// Brasa - customisable warm-toned watch face for the fēnix 7 Pro (260x260 MIP)
// Author: Ivo Barbosa
//
//  - 60-tick ring: lights up from yellow to red with the chosen data (default: step goal)
//  - Days of the week (Portuguese initials) with today in the accent colour
//  - Time: font and colours chosen in the menu; seconds while the wrist is raised
//  - Row of 3 data fields chosen in the menu (default: altitude, heart rate, steps)
//  - Battery and solar intensity (fixed)
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class BrasaView extends WatchUi.WatchFace {

    var cx = 130;
    var cy = 130;
    var awake = true;
    var hourFont;

    const C_WHITE  = 0xFFFFFF;
    const C_GREY   = 0xAAAAAA;
    const C_DARK   = 0x555555;
    const C_ORANGE = 0xFF5500;
    const C_AMBER  = 0xFFAA00;
    const C_YELLOW = 0xFFFF00;
    const C_RED    = 0xFF0000;

    // texts on the face: Portuguese on a watch set to Portuguese, English on the others
    var dayLetters as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["D", "S", "T", "Q", "Q", "S", "S"] : ["S", "M", "T", "W", "T", "F", "S"];

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        cx = dc.getWidth() / 2;
        cy = dc.getHeight() / 2;
        FaceScale.init(dc);
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);
        var just = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        // ---- Tick ring ----
        var ringT = FaceOptions.arcData(FaceConfig.ANEL);
        var pct = FaceData.fraction(ringT);
        drawTickRing(dc, pct != null ? pct : 0.0);

        // ---- Days of the week ----
        var shortInfo = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var today = shortInfo.day_of_week - 1; // 0 = Sunday
        for (var i = 0; i < 7; i++) {
            dc.setColor(i == today ? colA : C_DARK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + s((i - 3) * 17), s(42), Graphics.FONT_XTINY, dayLetters[i], center);
        }
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(cx + s((today - 3) * 17) - 5, s(52), 10, 2);

        // ---- Date ----
        var medInfo = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        dc.setColor(C_GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, s(70), Graphics.FONT_TINY, (medInfo.day.format("%d") + " " + medInfo.month).toUpper(), center);

        // ---- Time ----
        var clock = System.getClockTime();
        var ty = cy - s(2);
        var xEnd = hourFont.drawTime(dc, cx, ty, FaceOptions.get(FaceConfig.LETRAHORA),
            FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, C_DARK, colM);
        if (awake) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(xEnd + 3, ty - s(22), Graphics.FONT_XTINY, clock.sec.format("%02d"), just);
        }

        // ---- Data row (3 fields) ----
        for (var p = 0; p < 3; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            var x = cx + s((p - 1) * 62);
            FaceData.drawIcon(dc, t, x, s(172));
            var txt = (t == 0) ? formatSteps(FaceData.value(t)[0].toNumber()) : FaceData.value(t)[0];
            dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, s(192), Graphics.FONT_TINY, txt, center);
        }

        // ---- Battery + solar (fixed) ----
        var stats = System.getSystemStats();
        var batt = stats.battery;
        var bCol = batt <= 20 ? C_RED : (batt <= 50 ? C_AMBER : C_WHITE);
        drawBattery(dc, cx - s(50), s(224), batt, bCol);
        dc.setColor(bCol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - s(34), s(224), Graphics.FONT_XTINY, batt.format("%d") + "%", just);

        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        drawSun(dc, cx + s(16), s(224), C_YELLOW);
        dc.setColor(C_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + s(28), s(224), Graphics.FONT_XTINY,
            (solar != null && solar >= 0) ? solar.format("%d") + "%" : "--", just);
    }

    // ---------- Drawing ----------

    function drawTickRing(dc, pct) {
        if (pct > 1.0) { pct = 1.0; }
        var lit = (pct * 60).toNumber();
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6 - 90);
            var rIn = s((i % 5 == 0) ? 114 : 119);
            var col = C_DARK;
            if (i < lit) {
                if (i < 15)      { col = C_YELLOW; }
                else if (i < 30) { col = C_AMBER; }
                else if (i < 45) { col = C_ORANGE; }
                else             { col = C_RED; }
            }
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(i % 5 == 0 ? 4 : 3);
            dc.drawLine(cx + rIn * Math.cos(a), cy + rIn * Math.sin(a),
                        cx + s(128) * Math.cos(a), cy + s(128) * Math.sin(a));
        }
        dc.setPenWidth(1);
    }

    function drawBattery(dc, x, y, pct, col) {
        dc.setColor(C_GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(x - 10, y - 5, 18, 10);
        dc.fillRectangle(x + 8, y - 2, 2, 4);
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        var w = (14 * pct / 100.0).toNumber();
        if (w > 0) { dc.fillRectangle(x - 8, y - 3, w, 6); }
    }

    function drawSun(dc, x, y, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, 3);
        dc.setPenWidth(2);
        for (var i = 0; i < 8; i++) {
            var a = Math.PI * i / 4;
            dc.drawLine(x + 5 * Math.cos(a), y + 5 * Math.sin(a),
                        x + 8 * Math.cos(a), y + 8 * Math.sin(a));
        }
        dc.setPenWidth(1);
    }

    function formatSteps(n) {
        if (n == null) { return "--"; }
        if (n >= 10000) {
            return (n / 1000.0).format("%.1f") + "k";
        }
        return n.format("%d");
    }
}
