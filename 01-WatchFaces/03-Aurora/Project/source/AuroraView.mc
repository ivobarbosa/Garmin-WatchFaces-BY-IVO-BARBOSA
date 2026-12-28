// Aurora - customisable watch face for the fēnix 7 Pro (47 mm, 260x260 MIP)
// Author: Ivo Barbosa
//
// v3 layout (approved 19/12/2026): stacked time on the left; a column of 4 data rows on the right (small label above
// a big value, thin bar with the goal %, heart rate with the last hour as bars); footer with three labelled cells:
// solar intensity | temperature | next sunrise/sunset. Thin dividers between the areas.
// Customisation: see settings.txt (defaults: steps, heart rate, Body Battery, battery; ring = step goal).
// Small fonts (rotulo/valor/valorp) come from aurora_fonts.py (Roboto, SIL OFL).
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class AuroraView extends WatchUi.WatchFace {

    var hourFont;
    var fLabel;           // small labels (caps)
    var fValue;           // row values
    var fSmall;           // footer values and seconds
    var awake = true;

    var C = 130;          // screen centre (device pixels)
    const COL_VALUE = 0xFFFFFF;
    const COL_SUN   = 0xFFFF00;
    const COL_LABEL = 0xAAAAAA;
    const COL_LINE  = 0x555555;
    const HR_BARS = 20;

    // next sunrise/sunset and temperature, recalculated every 10 minutes
    var lastSlow = -100;
    var sunTxt = "--:--";
    var sunUp = true;
    var sunAt = null;
    var tempC = null;     // last valid temperature (°C)

    // heart rate of the last hour (HR_BARS bins), recalculated once a minute
    var lastHrMin = -1;
    var hrBins as Array<Number?> = [] as Array<Number?>;

    // texts on the face: Portuguese on a watch set to Portuguese, English on the others
    var days as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    var months as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"]
        : ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
    // label of each data type (same order as FaceOptions.DATA_NAMES)
    var labels as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["PASSOS", "FREQ. CARDÍACA", "BODY BATTERY", "CALORIAS", "STRESS", "ALTITUDE", "BATERIA", "ANDARES", "MIN INT", "DIST.", "NOTIF.", "SOLAR", ""]
        : ["STEPS", "HEART RATE", "BODY BATTERY", "CALORIES", "STRESS", "ALTITUDE", "BATTERY", "FLOORS", "INT MIN", "DIST.", "NOTIF.", "SOLAR", ""];
    // footer legends: solar, temperature, sunset, sunrise
    var footer as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR ? ["SOLAR", "TEMP.", "OCASO", "NASCER"] : ["SOLAR", "TEMP.", "SUNSET", "SUNRISE"];

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
        fLabel = WatchUi.loadResource(Rez.Fonts.Rotulo);
        fValue = WatchUi.loadResource(Rez.Fonts.Valor);
        fSmall = WatchUi.loadResource(Rez.Fonts.Valorp);
    }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    // text whose baseline sits on y (design-independent placement of the small fonts)
    function textBase(dc, x, y, font, txt, color, just) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - dc.getFontAscent(font), font, txt, just);
    }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);
        var right = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
        var leftT = Graphics.TEXT_JUSTIFY_LEFT;
        var rightT = Graphics.TEXT_JUSTIFY_RIGHT;
        var centerT = Graphics.TEXT_JUSTIFY_CENTER;

        // ---- Lit ring ----
        var pct = FaceData.fraction(FaceOptions.arcData(FaceConfig.ANEL));
        drawTicks(dc, pct != null ? pct : 0.0, colA);

        // ---- Date, with a thin line under it ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(37), Graphics.FONT_TINY,
            days[info.day_of_week - 1] + " " + info.day.format("%d") + " " + months[info.month - 1],
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(COL_LINE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C - s(70), s(52), s(140), 1);

        // ---- Time: hours above minutes, right-aligned at C-12 ----
        var clock = System.getClockTime();
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        dc.setColor(colH, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(12), C - s(41), f, FaceHourFont.hourText(clock), right);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(12), C + s(25), f, clock.min.format("%02d"), right);
        if (awake) {
            textBase(dc, C - s(6), C + s(57), fSmall, clock.sec.format("%02d"), colA, leftT);
        }

        // ---- Vertical divider between time and data column ----
        dc.setColor(0x005555, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C + s(1), s(59), 1, s(110));     // ends above the seconds

        // ---- Data rows: icon | label above, value below, bar (or last-hour heart rate) ----
        var nowMin = clock.hour * 60 + clock.min;
        var xI = C + s(11);
        var xL = C + s(22);
        var xR = C + s(84);
        var pitch = s(31);
        for (var p = 0; p < 4; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            // the third row was the battery before there was a fourth one
            if (p == 2 && t == 6 && FaceOptions.get(FaceConfig.DADO4) == 6) { t = 2; }
            if (t == FaceOptions.DATA_NONE) { continue; }
            var y = s(59) + p * pitch;
            var v = FaceData.value(t);
            var txt = t == 0 ? formatSteps(v[0].toNumber()) : v[0];
            FaceData.drawIcon(dc, t, xI, y + s(16));
            textBase(dc, xL, y + s(8), fLabel, labels[t], COL_LABEL, leftT);
            // goal % on the label line, only where the value is not a % already
            if ((t == 0 || t == 7 || t == 8) && v[1] != null) {
                var gp = (v[1] * 100).toNumber();
                textBase(dc, xR, y + s(8), fLabel, gp.format("%d") + "%", FaceData.DATA_COLORS[t], rightT);
            }
            textBase(dc, xL, y + s(22), fValue, txt, COL_VALUE, leftT);
            if (t == 1 || t == 3) {
                var unit = t == 1 ? "bpm" : "kcal";
                textBase(dc, xL + dc.getTextWidthInPixels(txt, fValue) + s(3), y + s(22), fLabel, unit, COL_LABEL, leftT);
            }
            if (t == 1) {
                if (nowMin != lastHrMin) { updateHr(); lastHrMin = nowMin; }
                drawHrBars(dc, xL, y + s(29), xR - xL, s(5));
            } else if (v[1] != null) {
                FaceData.drawBar(dc, xL, y + s(25), xR - xL, v[1], FaceData.DATA_COLORS[t]);
            }
        }

        // ---- Footer: solar | temperature | next sunrise/sunset, each with a legend ----
        if (nowMin < lastSlow || nowMin - lastSlow >= 10 || (sunAt != null && Time.now().value() >= sunAt)) {
            updateSun();
            updateTemp();
            lastSlow = nowMin;
        }
        dc.setColor(COL_LINE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C - s(78), s(190), s(156), 1);
        dc.fillRectangle(C - s(24), s(197), 1, s(21));
        dc.fillRectangle(C + s(24), s(197), 1, s(21));

        var stats = System.getSystemStats();
        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        var solTxt = (solar != null && solar >= 0) ? solar.format("%d") + "%" : "--";
        var tTxt = "--";
        if (tempC != null) {
            var tv = tempC;
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) { tv = tv * 9 / 5 + 32; }
            tTxt = tv.toNumber().format("%d") + "°";
        }
        var yv = s(206);       // value baseline
        var yi = s(201) + 1;   // icon centre (icons are not scaled: keeps them clear of the line at 240 px)
        var yl = s(219);       // legend baseline (clear of the thermometer bulb)

        // solar (cell centred on C-50)
        var x = cellStart(dc, C - s(50), 16, solTxt);
        // "100%" fills the cell at 240 px: keep the group clear of the divider
        var xMax = C - s(24) - 4 - (16 + s(4) + dc.getTextWidthInPixels(solTxt, fSmall));
        if (x > xMax) { x = xMax; }
        FaceData.drawIcon(dc, 11, x + 8, yi);
        textBase(dc, x + 16 + s(4), yv, fSmall, solTxt, COL_SUN, leftT);
        textBase(dc, C - s(50), yl, fLabel, footer[0], COL_LABEL, centerT);
        // temperature (cell centred on C)
        x = cellStart(dc, C, 8, tTxt);
        drawThermo(dc, x + 4, yi);
        textBase(dc, x + 8 + s(4), yv, fSmall, tTxt, COL_VALUE, leftT);
        textBase(dc, C, yl, fLabel, footer[1], COL_LABEL, centerT);
        // next sunrise/sunset (cell centred on C+50)
        x = cellStart(dc, C + s(50), 19, sunTxt);
        drawSunEvent(dc, x + 9, yi + 4, sunUp);
        textBase(dc, x + 19 + s(4), yv, fSmall, sunTxt, COL_VALUE, leftT);
        textBase(dc, C + s(50), yl, fLabel, sunUp ? footer[3] : footer[2], COL_LABEL, centerT);
    }

    // left x of an icon (iw px) + gap + value group centred on cx
    function cellStart(dc, cx, iw, txt) {
        return cx - (iw + s(4) + dc.getTextWidthInPixels(txt, fSmall)) / 2;
    }

    // thermometer: stem and bulb
    function drawThermo(dc, x, y) {
        dc.setColor(COL_VALUE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - 2, y - 9, 5, 11, 2);
        dc.fillCircle(x, y + 4, 3);
    }

    // last hour of heart rate as thin bars (dark red, newest bright red); grey track when there is no data
    function drawHrBars(dc, x, yBase, w, h) {
        dc.setColor(COL_LINE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, yBase - 1, w, 1);
        if (!awake || hrBins.size() != HR_BARS) { return; }
        var lo = 999;
        var hi = 0;
        for (var i = 0; i < HR_BARS; i++) {
            var b = hrBins[i];
            if (b != null) { if (b < lo) { lo = b; } if (b > hi) { hi = b; } }
        }
        if (hi == 0) { return; }
        var step = w.toFloat() / HR_BARS;
        var bw = (step - 1).toNumber();
        if (bw < 1) { bw = 1; }
        for (var i = 0; i < HR_BARS; i++) {
            var b = hrBins[i];
            if (b == null) { continue; }
            var bh = hi > lo ? 1 + ((h - 1) * (b - lo) / (hi - lo)).toNumber() : h / 2;
            dc.setColor(i == HR_BARS - 1 ? 0xFF0000 : 0xAA0000, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x + (i * step).toNumber(), yBase - bh, bw, bh);
        }
    }

    // highest heart rate of each 3-minute slot of the last hour (oldest first)
    function updateHr() {
        hrBins = new Array<Number?>[HR_BARS];
        if (!(ActivityMonitor has :getHeartRateHistory)) { return; }
        var it = ActivityMonitor.getHeartRateHistory(new Time.Duration(3600), true);
        var now = Time.now().value();
        var slot = 3600 / HR_BARS;
        var smp = it.next();
        while (smp != null) {
            if (smp.heartRate != null && smp.heartRate != ActivityMonitor.INVALID_HR_SAMPLE && smp.when != null) {
                var age = now - smp.when.value();
                if (age >= 0 && age < 3600) {
                    var i = HR_BARS - 1 - age / slot;
                    var cur = hrBins[i];
                    var hr = smp.heartRate as Number;
                    if (cur == null || hr > cur) { hrBins[i] = hr; }
                }
            }
            smp = it.next();
        }
    }

    // current temperature (°C) from the phone's weather; keeps the last valid value
    function updateTemp() {
        if (!(Toybox has :Weather)) { return; }
        var cc = Weather.getCurrentConditions();
        if (cc != null && cc.temperature != null) { tempC = cc.temperature; }
    }

    // half sun on the horizon with an arrow up (sunrise) or down (sunset)
    function drawSunEvent(dc, x, y, up) {
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(6);
        dc.drawArc(x, y, 3, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - 9, y + 1, 19, 1);
        if (up) {
            dc.fillPolygon([[x, y - 13], [x - 3, y - 10], [x + 3, y - 10]]);
        } else {
            dc.fillPolygon([[x, y - 9], [x - 3, y - 12], [x + 3, y - 12]]);
        }
    }

    // next sunrise or sunset (times given by the watch, see FaceSun)
    function updateSun() {
        sunTxt = "--:--";
        sunUp = true;
        sunAt = null;
        var sun = FaceSun.times();
        var next = null;
        var now = Time.now().value();
        for (var i = 0; i < 3 && next == null; i++) {
            var m = sun[i] as Time.Moment?;
            if (m != null && m.value() > now) {
                next = m;
                sunUp = i != 1;
            }
        }
        if (next == null) { return; }
        sunAt = next.value();
        var g = Gregorian.info(next, Time.FORMAT_SHORT);
        sunTxt = FaceHourFont.hourText(g) + ":" + (g.min as Number).format("%02d");
    }

    // 60-tick ring: the first ones (pct) lit in the accent colour, the rest unlit
    function drawTicks(dc, pct, color) {
        if (pct > 1.0) { pct = 1.0; }
        var lit = (pct * 60).toNumber();
        var rOut = s(126);
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6 - 90);
            var major = (i % 5 == 0);
            var r1 = s(major ? 113 : 118);
            dc.setColor(i < lit ? color : (major ? 0x555555 : 0x005555), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(major ? 3 : 2);
            dc.drawLine(C + r1 * Math.cos(a), C + r1 * Math.sin(a),
                        C + rOut * Math.cos(a), C + rOut * Math.sin(a));
        }
        dc.setPenWidth(1);
    }

    function formatSteps(n) {
        if (n == null) { return "--"; }
        if (n >= 100000) { return (n / 1000).format("%d") + "k"; }
        return n.format("%d");
    }
}
