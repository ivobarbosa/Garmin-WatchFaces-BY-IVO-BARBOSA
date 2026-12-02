// Cumeada v3 – mostrador personalizável para Garmin fēnix 7 Pro Solar (47 mm, 260x260 MIP)
// Autor: Ivo Barbosa
//
// Personalização (menu no relógio ou app Connect IQ): cor das horas, dos minutos e de destaque,
// dado de cada uma das 4 posições da grelha e dos 2 arcos (ver CumeadaOptions.mc).
// Regras de legibilidade (ecrã MIP de 64 cores): só cores da paleta, letras do relógio,
// nada junto à borda. Os números da hora são polígonos (CumeadaLayout.mc, gerados por gen.py).
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class CumeadaView extends WatchUi.WatchFace {

    const C = 130;
    const COL_WHITE = 0xFFFFFF;
    const COL_GREY  = 0xAAAAAA;
    const COL_DARK  = 0x555555;
    const COL_RED   = 0xFF0000;
    const COL_BLUE  = 0x00AAFF;
    const COL_CHART = 0x005555;
    const ARC_R = 121;
    const ARC_W = 7;

    // cor do ícone/barra de cada tipo de dado (mesma ordem de CumeadaOptions.DATA_NAMES)
    const DATA_COLORS = [0x00FFAA, 0xFF0000, 0x00AAFF, 0xFF5500, 0xFFAA00, 0xAAAAAA, 0x00FF00,
                         0xAAFF55, 0xFFFF00, 0xFF55AA, 0xFFFFFF, 0xFFFF00, 0x555555];

    // posições da grelha 2x2: [x, y] do canto da célula
    const CELLS = [[34, 162], [138, 162], [34, 192], [138, 192]];

    const WAVE = [[-8, 0], [-7, 4], [-5, 3], [-4, -2], [-3, -4], [-2, -1], [0, 3], [1, 3], [2, -1], [4, -4], [5, -2], [6, 2], [8, 4]];
    const RAYS = [[5, 0, 8, 0], [4, 4, 6, 6], [0, 5, 0, 8], [-4, 4, -6, 6], [-5, 0, -8, 0], [-4, -4, -6, -6], [0, -5, 0, -8], [4, -4, 6, -6]];

    var bg;
    var hourFont = null;      // tipo de letra próprio carregado (Condensada/Itálico)
    var hourFontIdx = -1;
    var awake = true;
    var lastSlow = -100;
    var elevPts as Array<Array<Number>>? = null;
    var lastElev = null;

    var dayLetters as Array<String> = ["D", "S", "T", "Q", "Q", "S", "S"];   // domingo..sábado
    var days as Array<String> = ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"];
    var months as Array<String> = ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"];

    function initialize() { WatchFace.initialize(); }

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
            updateElevation();
            lastSlow = nowMin;
        }
        var stats = System.getSystemStats();
        var act = ActivityMonitor.getInfo();
        var settings = System.getDeviceSettings();
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        // cores escolhidas no menu
        var colH = CumeadaOptions.color(CumeadaOptions.COR_HORAS);
        var colM = CumeadaOptions.color(CumeadaOptions.COR_MINUTOS);
        var colA = CumeadaOptions.color(CumeadaOptions.COR_DESTAQUE);

        dc.drawBitmap(0, 0, bg);

        // ---- Arcos (dado escolhido no menu) ----
        var arcL = CumeadaOptions.ARC_TO_DATA[CumeadaOptions.get(CumeadaOptions.ARCO_ESQ)];
        var arcR = CumeadaOptions.ARC_TO_DATA[CumeadaOptions.get(CumeadaOptions.ARCO_DIR)];
        if (arcL != CumeadaOptions.DATA_NONE) { drawSideArc(dc, true, dataValue(arcL, act, stats, settings)[1], colA); }
        if (arcR != CumeadaOptions.DATA_NONE) { drawSideArc(dc, false, dataValue(arcR, act, stats, settings)[1], colM); }

        // ---- Dias da semana (S T Q Q S S D) + data ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var todayPos = (info.day_of_week + 5) % 7;     // segunda = 0
        for (var i = 0; i < 7; i++) {
            dc.setColor(i == todayPos ? colA : COL_GREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C + (i - 3) * 16, 35, Graphics.FONT_XTINY, dayLetters[(i + 1) % 7], mm);
        }
        var tx = C + (todayPos - 3) * 16;
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[tx - 4, 45], [tx + 4, 45], [tx, 49]]);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, 62, Graphics.FONT_TINY,
            days[info.day_of_week - 1] + " " + info.day.format("%d") + " " + months[info.month - 1], mm);

        // ---- Hora (tipo de letra e cores escolhidos no menu) ----
        var hour = clock.hour;
        if (!settings.is24Hour) {
            hour = hour % 12;
            if (hour == 0) { hour = 12; }
        }
        var letra = CumeadaOptions.get(CumeadaOptions.LETRA_HORA);
        var secX = CumeadaLayout.SEC_X;
        if (letra == 0) {
            // segmentos LCD (polígonos)
            drawDigit(dc, 0, hour / 10, colH);
            drawDigit(dc, 1, hour % 10, colH);
            drawDigit(dc, 2, clock.min / 10, colM);
            drawDigit(dc, 3, clock.min % 10, colM);
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            for (var k = 0; k < 2; k++) {
                var r = CumeadaLayout.COLON[k];
                dc.fillRectangle(r[0], r[1], r[2], r[3]);
            }
        } else {
            secX = drawTimeText(dc, letra, hour.format("%02d"), clock.min.format("%02d"), colH, colM, colA);
        }
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        if (awake) {
            dc.drawText(secX, CumeadaLayout.SEC_Y, Graphics.FONT_XTINY, clock.sec.format("%02d"), lm);
        }
        dc.fillRectangle(C - 104, 144, 208, 1);

        // ---- Grelha 2x2 (dado escolhido no menu para cada posição) ----
        for (var p = 0; p < 4; p++) {
            var t = CumeadaOptions.get(CumeadaOptions.DADO1 + p);
            if (t == CumeadaOptions.DATA_NONE) { continue; }
            var x0 = CELLS[p][0];
            var y0 = CELLS[p][1];
            var v = dataValue(t, act, stats, settings);
            drawIcon(dc, t, x0 + 8, y0 - 1);
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + 20, y0, Graphics.FONT_SMALL, v[0], lm);
            if (v[1] != null) { drawBar(dc, x0 + 20, y0 + 12, v[1], DATA_COLORS[t]); }
        }

        // ---- Bluetooth (à esquerda do perfil de elevação) ----
        drawBluetooth(dc, CumeadaLayout.CH_X0 - 10, 219, settings.phoneConnected ? COL_BLUE : COL_DARK);

        // ---- Perfil de elevação + altitude ----
        drawElevation(dc, colA);
        var alt = getAltitude();
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CumeadaLayout.CH_X1 + 6, 219, Graphics.FONT_XTINY, alt != null ? alt.format("%d") + "m" : "--", lm);

        // ---- Estado: notificações e bateria ----
        var by = CumeadaLayout.BY;
        drawIcon(dc, 10, C - 26, by);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - 17, by, Graphics.FONT_XTINY, settings.notificationCount.format("%d"), lm);
        var batt = stats.battery;
        var bcol = batt <= 20 ? COL_RED : 0x00FFAA;
        drawBatteryIcon(dc, C + 8, by, batt, bcol);
        dc.setColor(bcol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + 19, by, Graphics.FONT_XTINY, batt.format("%d") + "%", lm);
    }

    // ---------- Dados ----------

    // devolve [texto, fração 0..1 para barras/arcos ou null]
    function dataValue(t, act, stats, settings) as Array {
        if (t == 0) {          // passos
            var steps = (act != null && act.steps != null) ? act.steps : 0;
            var goal = (act != null && act.stepGoal != null && act.stepGoal > 0) ? act.stepGoal : 10000;
            return [steps.format("%d"), steps.toFloat() / goal];
        } else if (t == 1) {   // frequência cardíaca
            return [fmt(getHeartRate()), null];
        } else if (t == 2) {   // Body Battery
            var bb = getBodyBattery();
            return [fmt(bb), bb != null ? bb / 100.0 : null];
        } else if (t == 3) {   // calorias
            return [fmt(act != null ? act.calories : null), null];
        } else if (t == 4) {   // stress
            var st = getStress();
            return [fmt(st), st != null ? st / 100.0 : null];
        } else if (t == 5) {   // altitude
            var alt = getAltitude();
            return [alt != null ? alt.format("%d") + "m" : "--", null];
        } else if (t == 6) {   // bateria
            var b = stats.battery;
            return [b.format("%d") + "%", b / 100.0];
        } else if (t == 7) {   // andares
            var fl = (act != null && (act has :floorsClimbed)) ? act.floorsClimbed : null;
            var fg = (act != null && (act has :floorsClimbedGoal) && act.floorsClimbedGoal != null && act.floorsClimbedGoal > 0) ? act.floorsClimbedGoal : 10;
            return [fmt(fl), fl != null ? fl.toFloat() / fg : null];
        } else if (t == 8) {   // minutos de intensidade (semana)
            var am = null;
            var ag = 150;
            if (act != null && (act has :activeMinutesWeek) && act.activeMinutesWeek != null) { am = act.activeMinutesWeek.total; }
            if (act != null && (act has :activeMinutesWeekGoal) && act.activeMinutesWeekGoal != null && act.activeMinutesWeekGoal > 0) { ag = act.activeMinutesWeekGoal; }
            return [fmt(am), am != null ? am.toFloat() / ag : null];
        } else if (t == 9) {   // distância (hoje, em cm na API)
            if (act != null && act.distance != null) {
                return [(act.distance / 100000.0).format("%.1f") + "km", null];
            }
            return ["--", null];
        } else if (t == 10) {  // notificações
            return [settings.notificationCount.format("%d"), null];
        } else if (t == 11) {  // intensidade solar
            var sol = (stats has :solarIntensity) ? stats.solarIntensity : null;
            if (sol != null && sol >= 0) { return [sol.format("%d") + "%", sol / 100.0]; }
            return ["--", null];
        }
        return ["", null];
    }

    function fmt(v) { return v != null ? v.toNumber().format("%d") : "--"; }

    // ---------- Desenho ----------

    // Hora com tipo de letra (Garmin, Condensada ou Itálico); devolve o x para os segundos
    function drawTimeText(dc, letra, hStr, mStr, colH, colM, colA) {
        var font = Graphics.FONT_NUMBER_HOT;
        if (letra != 1) {
            if (hourFontIdx != letra) {
                hourFont = null;   // liberta o anterior antes de carregar o novo
                hourFont = WatchUi.loadResource(letra == 2 ? Rez.Fonts.HoraCond : Rez.Fonts.HoraItal);
                hourFontIdx = letra;
            }
            font = hourFont;
        }
        var wH = dc.getTextWidthInPixels(hStr, font);
        var wC = dc.getTextWidthInPixels(":", font);
        var wM = dc.getTextWidthInPixels(mStr, font);
        var x = C - 8 - (wH + wC + wM) / 2;
        var y = 106;                                   // centro vertical da zona da hora
        var just = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(colH, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, hStr, just);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + wH, y, font, ":", just);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + wH + wC, y, font, mStr, just);
        return x + wH + wC + wM + 3;
    }

    function drawDigit(dc, pos, d, color) {
        var mask = CumeadaLayout.DIGIT_MASK[d];
        var polys = CumeadaLayout.SEG_POLYS[pos];
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var s = 0; s < 7; s++) {
            if ((mask & (1 << s)) != 0) { dc.fillPolygon(polys[s]); }
        }
    }

    // Arco lateral que enche de baixo para cima (ângulos do Garmin: 0 = 3h, sentido anti-horário)
    function drawSideArc(dc, isLeft, pct, color) {
        if (pct == null) { return; }
        if (pct > 1.0) { pct = 1.0; }
        if (pct <= 0.01) { return; }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(ARC_W);
        var span = (90 * pct).toNumber();
        if (isLeft) {
            dc.drawArc(C, C, ARC_R, Graphics.ARC_CLOCKWISE, 225, norm(225 - span));
        } else {
            dc.drawArc(C, C, ARC_R, Graphics.ARC_COUNTER_CLOCKWISE, 315, norm(315 + span));
        }
        dc.setPenWidth(1);
    }

    function norm(a) {
        while (a < 0) { a += 360; }
        while (a >= 360) { a -= 360; }
        return a;
    }

    function drawBar(dc, x, y, pct, color) {
        dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, CumeadaLayout.BAR_W, 3);
        if (pct > 1.0) { pct = 1.0; }
        if (pct <= 0.0) { return; }
        var w = (CumeadaLayout.BAR_W * pct).toNumber();
        if (w < 2) { w = 2; }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, w, 3);
    }

    // ícone de cada tipo de dado, centrado em (x, y)
    function drawIcon(dc, t, x, y) {
        dc.setColor(DATA_COLORS[t], Graphics.COLOR_TRANSPARENT);
        if (t == 0) {          // passos: duas pegadas
            dc.fillEllipse(x - 4, y - 3, 3, 5);
            dc.fillEllipse(x + 4, y + 1, 3, 5);
        } else if (t == 1) {   // coração
            dc.fillCircle(x - 3, y - 1, 4);
            dc.fillCircle(x + 3, y - 1, 4);
            dc.fillPolygon([[x - 7, y], [x + 7, y], [x, y + 7]]);
        } else if (t == 2) {   // raio (Body Battery)
            dc.fillPolygon([[x + 3, y - 9], [x - 5, y + 1], [x, y + 1], [x - 3, y + 9], [x + 5, y - 1], [x, y - 1]]);
        } else if (t == 3) {   // chama (calorias)
            dc.fillCircle(x, y + 3, 5);
            dc.fillPolygon([[x - 5, y + 3], [x + 5, y + 3], [x + 1, y - 9]]);
        } else if (t == 4) {   // onda (stress)
            dc.setPenWidth(2);
            for (var i = 1; i < WAVE.size(); i++) {
                dc.drawLine(x + WAVE[i - 1][0], y + WAVE[i - 1][1], x + WAVE[i][0], y + WAVE[i][1]);
            }
            dc.setPenWidth(1);
        } else if (t == 5) {   // montanha (altitude)
            dc.fillPolygon([[x - 9, y + 6], [x - 3, y - 6], [x + 1, y - 1], [x + 4, y - 4], [x + 9, y + 6]]);
        } else if (t == 6) {   // pilha (bateria)
            drawBatteryIcon(dc, x, y, System.getSystemStats().battery, DATA_COLORS[6]);
        } else if (t == 7) {   // escada (andares)
            dc.setPenWidth(2);
            var st = [[-8, 6], [-8, 1], [-3, 1], [-3, -4], [3, -4], [3, -9], [8, -9]];
            for (var i = 1; i < st.size(); i++) {
                dc.drawLine(x + st[i - 1][0], y + st[i - 1][1], x + st[i][0], y + st[i][1]);
            }
            dc.setPenWidth(1);
        } else if (t == 8) {   // cronómetro (minutos de intensidade)
            dc.setPenWidth(2);
            dc.drawCircle(x, y + 1, 6);
            dc.drawLine(x, y + 1, x, y - 3);
            dc.setPenWidth(1);
            dc.fillRectangle(x - 2, y - 9, 5, 2);
        } else if (t == 9) {   // marcador (distância)
            dc.fillCircle(x, y - 3, 5);
            dc.fillPolygon([[x - 5, y - 1], [x + 5, y - 1], [x, y + 8]]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y - 3, 2);
        } else if (t == 10) {  // sino (notificações)
            dc.fillCircle(x, y - 1, 5);
            dc.fillRectangle(x - 5, y - 1, 11, 4);
            dc.fillRectangle(x - 7, y + 3, 15, 2);
            dc.fillCircle(x, y + 6, 2);
        } else if (t == 11) {  // sol (intensidade solar)
            dc.fillCircle(x, y, 3);
            dc.setPenWidth(2);
            for (var i = 0; i < RAYS.size(); i++) {
                dc.drawLine(x + RAYS[i][0], y + RAYS[i][1], x + RAYS[i][2], y + RAYS[i][3]);
            }
            dc.setPenWidth(1);
        }
    }

    function drawBatteryIcon(dc, x, y, batt, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRectangle(x - 6, y - 5, 12, 10);
        dc.setPenWidth(1);
        dc.fillRectangle(x + 6, y - 2, 2, 4);
        var bw = (8 * batt / 100).toNumber();
        if (bw > 0) { dc.fillRectangle(x - 4, y - 3, bw, 6); }
    }

    function drawBluetooth(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(x - 3, y - 4, x + 4, y + 3);
        dc.drawLine(x + 4, y + 3, x, y + 7);
        dc.drawLine(x, y + 7, x, y - 7);
        dc.drawLine(x, y - 7, x + 4, y - 3);
        dc.drawLine(x + 4, y - 3, x - 3, y + 4);
        dc.setPenWidth(1);
    }

    function drawElevation(dc, lineColor) {
        if (elevPts == null) { return; }
        var ep = elevPts as Array<Array<Number>>;
        var n = ep.size();
        var poly = [[CumeadaLayout.CH_X0, CumeadaLayout.CH_YB]];
        for (var i = 0; i < n; i++) { poly.add(ep[i]); }
        poly.add([CumeadaLayout.CH_X1, CumeadaLayout.CH_YB]);
        dc.setColor(COL_CHART, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(poly);
        dc.setColor(lineColor, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var i = 1; i < n; i++) {
            dc.drawLine(ep[i - 1][0], ep[i - 1][1], ep[i][0], ep[i][1]);
        }
        dc.setPenWidth(1);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(ep[n - 1][0], ep[n - 1][1], 3);
    }

    // ---------- Elevação (de 10 em 10 minutos) ----------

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
        var buckets = 33;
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
        var w = CumeadaLayout.CH_X1 - CumeadaLayout.CH_X0;
        var h = CumeadaLayout.CH_H - 3;
        elevPts = new Array<Array<Number>>[buckets];
        for (var b = 0; b < buckets; b++) {
            var x = CumeadaLayout.CH_X0 + (w * b) / (buckets - 1);
            var y = CumeadaLayout.CH_YB - 2 - (h * (pts[b] - mn) / range).toNumber();
            elevPts[b] = [x, y];
        }
    }

    // ---------- Leituras ----------

    function getBodyBattery() {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            return firstValue(SensorHistory.getBodyBatteryHistory({:period => 1}));
        }
        return null;
    }

    function getStress() {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
            return firstValue(SensorHistory.getStressHistory({:period => 1}));
        }
        return null;
    }

    function firstValue(it) {
        if (it == null) { return null; }
        var s = it.next();
        if (s != null && s.data != null) { return s.data.toNumber(); }
        return null;
    }

    function getHeartRate() {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) { return info.currentHeartRate; }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            if (it != null) {
                var s = it.next();
                if (s != null && s.heartRate != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    return s.heartRate;
                }
            }
        }
        return null;
    }

    function getAltitude() {
        var info = Activity.getActivityInfo();
        if (info != null && info.altitude != null) { return info.altitude.toNumber(); }
        if (lastElev != null) { return lastElev.toNumber(); }
        return null;
    }
}
