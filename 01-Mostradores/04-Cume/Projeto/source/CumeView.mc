// Cume – mostrador outdoor personalizável para fēnix 7 Pro Solar (47 mm, 260x260 MIP)
// Autor: Ivo Barbosa
//
// O fundo (marcas, trilhos dos arcos, nascer/pôr do sol, círculo da FC, sol, sino, eixo do gráfico)
// é uma imagem com cores da paleta (gen.py). Aqui desenha-se o que muda e o que é personalizável:
// letra e cores da hora, linha e segundos (destaque), 4 dados da coluna esquerda, 2 dados em baixo
// e os 2 arcos (ver definicoes.txt; omissões = aspeto original).
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class CumeView extends WatchUi.WatchFace {

    const C = 130;
    const COL_WHITE  = 0xFFFFFF;
    const COL_ORANGE = 0xFFAA00;
    const COL_TEAL   = 0x00FFAA;
    const COL_YELLOW = 0xFFFF00;
    const COL_GREY   = 0xAAAAAA;
    const COL_CHART_FILL = 0x005555;

    // coluna esquerda: ícone em x=38, valor em x=48
    const ROWS = [80, 106, 132, 158];
    // perfil de elevação
    const CH_X0 = 50;
    const CH_X1 = 210;
    const CH_YB = 206;
    const CH_H = 20;

    var bg;
    var hourFont;
    var awake = true;

    // valores que só se recalculam de 10 em 10 minutos
    var lastSlow = -100;
    var sunriseTxt = "--:--";
    var sunsetTxt = "--:--";
    var elevPts as Array<Array<Number>>? = null;     // Array de [x, y] para o gráfico
    var lastElev = null;

    var days as Array<String> = ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"];
    var months as Array<String> = ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"];

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        bg = WatchUi.loadResource(Rez.Drawables.Bg);
    }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var clock = System.getClockTime();
        var nowMin = clock.hour * 60 + clock.min;
        if (nowMin < lastSlow || nowMin - lastSlow >= 10) {
            updateSun();
            updateElevation();
            lastSlow = nowMin;
        }

        var stats = System.getSystemStats();
        var settings = System.getDeviceSettings();
        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var rm = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.drawBitmap(0, 0, bg);

        // ---- Arcos (enchem de baixo para cima) ----
        FaceArc.draw(dc, C, C, 120, 8, true, FaceConfig.ARCOESQ);
        FaceArc.draw(dc, C, C, 120, 8, false, FaceConfig.ARCODIR);

        // ---- Nascer / pôr do sol ----
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - 44, 38, Graphics.FONT_XTINY, sunriseTxt, lm);
        dc.setColor(COL_GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + 24, 38, Graphics.FONT_XTINY, sunsetTxt, lm);

        // ---- Data ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.setColor(COL_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, 60, Graphics.FONT_TINY, days[info.day_of_week - 1] + " " + info.day.format("%d") + " " + months[info.month - 1], mm);

        // ---- Hora: horas por cima dos minutos, centradas em C-6, com linha de destaque entre elas ----
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        dc.setColor(colH, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - 6, C - 30, f, FaceHourFont.hourText(clock), mm);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - 6, C + 30, f, clock.min.format("%02d"), mm);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C - 34, C - 1, 61, 4);
        if (awake) {
            dc.drawText(C + 62, C - 22, Graphics.FONT_XTINY, clock.sec.format("%02d"), mm);
        }

        // ---- FC (círculo, fixo) ----
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + 64, C + 16, Graphics.FONT_TINY, FaceData.value(1)[0], mm);

        // ---- Coluna esquerda (4 dados) ----
        for (var p = 0; p < 4; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            FaceData.drawIcon(dc, t, 38, ROWS[p] + 2);
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(48, ROWS[p], Graphics.FONT_XTINY, FaceData.value(t)[0], lm);
        }

        // ---- Solar + notificações (fixos; ícones no fundo) ----
        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + 53, C + 44, Graphics.FONT_XTINY, (solar != null && solar >= 0) ? solar.format("%d") + "%" : "--", lm);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + 104, C + 45, Graphics.FONT_XTINY, settings.notificationCount.format("%d"), lm);

        // ---- Perfil de elevação ----
        drawElevation(dc);

        // ---- Em baixo: esquerda (ícone + valor) e direita (valor + ícone) ----
        var t = FaceOptions.get(FaceConfig.BAIXOESQ);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIcon(dc, t, C - 66, 222);
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C - 56, 222, Graphics.FONT_XTINY, valueText(t), lm);
        }
        t = FaceOptions.get(FaceConfig.BAIXODIR);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIcon(dc, t, C + 46, 222);
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C + 36, 222, Graphics.FONT_XTINY, valueText(t), rm);
        }
    }

    // altitude: usa também o último valor do histórico de elevação
    function valueText(t) {
        if (t == 5) {
            var alt = getAltitude();
            return alt != null ? alt.format("%d") + "m" : "--";
        }
        return FaceData.value(t)[0];
    }

    // ---------- Desenho ----------

    function drawElevation(dc) {
        if (elevPts == null) { return; }
        var ep = elevPts as Array<Array<Number>>;
        var n = ep.size();
        var poly = [[CH_X0, CH_YB]];
        for (var i = 0; i < n; i++) { poly.add(ep[i]); }
        poly.add([CH_X1, CH_YB]);
        dc.setColor(COL_CHART_FILL, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(poly);
        dc.setColor(COL_TEAL, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var i = 1; i < n; i++) {
            dc.drawLine(ep[i - 1][0], ep[i - 1][1], ep[i][0], ep[i][1]);
        }
        dc.setPenWidth(1);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(ep[n - 1][0], ep[n - 1][1], 3);
    }

    // ---------- Dados lentos ----------

    function updateSun() {
        sunriseTxt = "--:--";
        sunsetTxt = "--:--";
        if (!(Toybox has :Weather) || !(Weather has :getSunrise)) { return; }
        var loc = null;
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentLocation != null) { loc = ai.currentLocation; }
        if (loc == null) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.observationLocationPosition != null) { loc = cc.observationLocationPosition; }
        }
        if (loc == null) { return; }
        var now = Time.now();
        var sr = Weather.getSunrise(loc, now);
        var ss = Weather.getSunset(loc, now);
        if (sr != null) { sunriseTxt = fmtMoment(sr); }
        if (ss != null) { sunsetTxt = fmtMoment(ss); }
    }

    function fmtMoment(m) {
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        return i.hour.format("%02d") + ":" + i.min.format("%02d");
    }

    // Últimas 4 horas de elevação, reduzidas a 41 pontos
    function updateElevation() {
        elevPts = null;
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getElevationHistory)) { return; }
        var it = SensorHistory.getElevationHistory({
            :period => new Time.Duration(4 * 3600),
            :order => SensorHistory.ORDER_OLDEST_FIRST
        });
        var vals = [];
        var s = it.next();
        while (s != null) {
            if (s.data != null) { vals.add(s.data.toFloat()); }
            s = it.next();
        }
        var n = vals.size();
        if (n < 2) { return; }
        lastElev = vals[n - 1];

        var buckets = 41;
        var pts = new [buckets];
        var mn = 99999.0;
        var mx = -99999.0;
        for (var b = 0; b < buckets; b++) {
            var i0 = (b * n) / buckets;
            var i1 = ((b + 1) * n) / buckets;
            if (i1 <= i0) { i1 = i0 + 1; }
            if (i1 > n) { i1 = n; }
            var sum = 0.0;
            for (var i = i0; i < i1; i++) { sum += vals[i]; }
            var v = sum / (i1 - i0);
            pts[b] = v;
            if (v < mn) { mn = v; }
            if (v > mx) { mx = v; }
        }
        var range = mx - mn;
        if (range < 20.0) { mn -= (20.0 - range) / 2; range = 20.0; }

        var w = CH_X1 - CH_X0;
        var h = CH_H - 3;
        elevPts = new Array<Array<Number>>[buckets];
        for (var b = 0; b < buckets; b++) {
            var x = CH_X0 + (w * b) / (buckets - 1);
            var y = CH_YB - 2 - (h * (pts[b] - mn) / range).toNumber();
            elevPts[b] = [x, y];
        }
    }

    function getAltitude() {
        var info = Activity.getActivityInfo();
        if (info != null && info.altitude != null) { return info.altitude.toNumber(); }
        if (lastElev != null) { return lastElev.toNumber(); }
        return null;
    }
}
