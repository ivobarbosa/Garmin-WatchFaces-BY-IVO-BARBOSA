// Brasa – mostrador personalizável em tons quentes para fēnix 7 Pro Solar (260x260 MIP)
// Autor: Ivo Barbosa
//
//  - Anel de 60 marcas: acende de amarelo a vermelho com o dado escolhido (omissão: objetivo de passos)
//  - Dias da semana (D S T Q Q S S) com o dia atual na cor de destaque
//  - Hora: letra e cores escolhidas no menu; segundos quando o pulso está levantado
//  - Linha de 3 dados escolhidos no menu (omissão: altitude, FC, passos)
//  - Bateria e intensidade solar (fixos)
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

    var dayLetters as Array<String> = ["D", "S", "T", "Q", "Q", "S", "S"];

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        cx = dc.getWidth() / 2;
        cy = dc.getHeight() / 2;
    }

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

        // ---- Anel de marcas ----
        var ringT = FaceOptions.arcData(FaceConfig.ANEL);
        var pct = FaceData.fraction(ringT);
        drawTickRing(dc, pct != null ? pct : 0.0);

        // ---- Dias da semana ----
        var shortInfo = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var today = shortInfo.day_of_week - 1; // 0 = domingo
        for (var i = 0; i < 7; i++) {
            dc.setColor(i == today ? colA : C_DARK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + (i - 3) * 17, 42, Graphics.FONT_XTINY, dayLetters[i], center);
        }
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(cx + (today - 3) * 17 - 5, 52, 10, 2);

        // ---- Data ----
        var medInfo = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        dc.setColor(C_GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 70, Graphics.FONT_TINY, (medInfo.day.format("%d") + " " + medInfo.month).toUpper(), center);

        // ---- Hora ----
        var clock = System.getClockTime();
        var ty = cy - 2;
        var xEnd = hourFont.drawTime(dc, cx, ty, FaceOptions.get(FaceConfig.LETRAHORA),
            FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, C_DARK, colM);
        if (awake) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(xEnd + 3, ty - 22, Graphics.FONT_XTINY, clock.sec.format("%02d"), just);
        }

        // ---- Linha de dados (3 posições) ----
        for (var p = 0; p < 3; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            var x = cx + (p - 1) * 62;
            FaceData.drawIcon(dc, t, x, 172);
            var txt = (t == 0) ? formatSteps(FaceData.value(t)[0].toNumber()) : FaceData.value(t)[0];
            dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, 192, Graphics.FONT_TINY, txt, center);
        }

        // ---- Bateria + solar (fixos) ----
        var stats = System.getSystemStats();
        var batt = stats.battery;
        var bCol = batt <= 20 ? C_RED : (batt <= 50 ? C_AMBER : C_WHITE);
        drawBattery(dc, cx - 50, 224, batt, bCol);
        dc.setColor(bCol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - 34, 224, Graphics.FONT_XTINY, batt.format("%d") + "%", just);

        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        drawSun(dc, cx + 16, 224, C_YELLOW);
        dc.setColor(C_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + 28, 224, Graphics.FONT_XTINY,
            (solar != null && solar >= 0) ? solar.format("%d") + "%" : "--", just);
    }

    // ---------- Desenho ----------

    function drawTickRing(dc, pct) {
        if (pct > 1.0) { pct = 1.0; }
        var lit = (pct * 60).toNumber();
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6 - 90);
            var rIn = (i % 5 == 0) ? 114 : 119;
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
                        cx + 128 * Math.cos(a), cy + 128 * Math.sin(a));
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
