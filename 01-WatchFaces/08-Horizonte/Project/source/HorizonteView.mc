// Horizonte - customisable "stylish" watch face for fēnix / tactix / Enduro MIP watches (240/260/280 px)
// Author: Ivo Barbosa
//
// Everything is drawn in code, designed for 260x260 and scaled with FaceScale.s():
// navy disc inside a white minute ring with accent ticks every 5 minutes; battery, steps and date at the top;
// heart rate ring (filled by HR zone) at the upper right; large time with a data field on each side;
// three slots under the time (sunrise/sunset, 12-hour histogram, weather); two segmented gauges at the
// lower edges and a 4-zone colour strip at the bottom with the seconds under it (only when awake).
// Customisable: time font and colours, accent colour, side fields, under-time slots, gauges and strip
// (see settings.txt).
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.Weather;
import Toybox.WatchUi;

(:color)
class HorizonteView extends WatchUi.WatchFace {

    var C = 130;          // screen centre (device pixels)
    const COL_BG     = 0x000055;   // navy inner disc
    const COL_WHITE  = 0xFFFFFF;
    const COL_GREY   = 0xAAAAAA;
    const COL_DARK   = 0x555555;
    const COL_ORANGE = 0xFFAA00;

    // gauge segments, from the bottom end outwards
    const GAUGE_L = [0xFFFF00, 0xFFFF00, 0xFFFF00, 0xFFAA00, 0xFFAA00, 0xFFAA00, 0xFF5500, 0xFF5500];
    const GAUGE_R = [0x55FFFF, 0x00FFFF, 0x00FFFF, 0x00AAFF, 0x00AAFF, 0x00AAFF, 0x0055FF, 0x0055FF];
    const GAUGE_N = 8;
    // bottom strip zones
    const STRIP = [0x00AAFF, 0x00FF00, 0xFFFF00, 0xFF0000];
    // heart rate zone colours (below zone 1 .. zone 5)
    const HR_COLS = [0x555555, 0xAAAAAA, 0x00AAFF, 0x00FF00, 0xFFAA00, 0xFF0000];
    // histogram label of each data type (only steps, HR, Body Battery, stress, altitude have a history):
    // Portuguese on a watch set to Portuguese, English on the others
    var histLabels as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["PASSOS", "BPM", "BODY BAT", "", "STRESS", "ALTITUDE"] : ["STEPS", "BPM", "BODY BAT", "", "STRESS", "ALTITUDE"];

    // precomputed geometry (device pixels, set in onLayout)
    var ticks as Array<Array<Number>> = [] as Array<Array<Number>>;    // [x1, y1, x2, y2] per minute
    var nums as Array<Array<Number>> = [] as Array<Array<Number>>;     // [x, y] of 10, 20 .. 50
    var hrGaps as Array<Array<Number>> = [] as Array<Array<Number>>;   // gaps that split the heart rate ring
    var HX = 176;
    var HY = 70;
    var HR_R = 22;

    var hourFont;
    var text as FaceText;      // medium size values
    var awake = true;

    // values recalculated only every 10 minutes
    var lastSlow = -100;
    var srSec = null;          // today's sunrise / sunset / tomorrow's sunrise (epoch seconds)
    var ssSec = null;
    var sr2Sec = null;
    var srTxt = "--:--";
    var ssTxt = "--:--";
    var sr2Txt = "--:--";
    var wTemp = null;          // weather temperature (°C) and condition
    var wCond = null;
    var hrZones = null;        // Array of 6 values (UserProfile)
    var hist = null;           // 12 hourly values of the centre slot (sensor history) or null
    var histType = -1;

    // own record of the steps of the last 12 hours (the API has no hourly steps)
    var stepBuckets as Array<Number> = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array<Number>;
    var stepHour = 0;          // hour key of the last bucket
    var lastSteps = -1;
    var lastMin = -1;

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
        text = new FaceText();
        loadSteps();
    }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
        // minute ring
        ticks = new Array<Array<Number>>[60];
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6);
            var r1 = s(i % 5 == 0 ? 116 : 122);
            var r2 = C - u(1);
            ticks[i] = [Math.round(C + r1 * Math.sin(a)).toNumber(), Math.round(C - r1 * Math.cos(a)).toNumber(),
                        Math.round(C + r2 * Math.sin(a)).toNumber(), Math.round(C - r2 * Math.cos(a)).toNumber()];
        }
        nums = new Array<Array<Number>>[5];
        for (var n = 0; n < 5; n++) {
            var a = Math.toRadians((n + 1) * 60);
            var r = s(107);
            nums[n] = [Math.round(C + r * Math.sin(a)).toNumber(), Math.round(C - r * Math.cos(a)).toNumber()];
        }
        // heart rate ring
        HX = C + s(50); HY = s(68); HR_R = s(24);
        hrGaps = new Array<Array<Number>>[20];
        for (var g = 0; g < 20; g++) {
            var a = Math.toRadians(g * 18);
            var r1 = HR_R - s(3);
            var r2 = HR_R + s(3);
            hrGaps[g] = [Math.round(HX + r1 * Math.sin(a)).toNumber(), Math.round(HY - r1 * Math.cos(a)).toNumber(),
                         Math.round(HX + r2 * Math.sin(a)).toNumber(), Math.round(HY - r2 * Math.cos(a)).toNumber(), COL_BG];
            // the ring goes a little beyond the navy disc: black gaps there
            var dx = hrGaps[g][2] - C;
            var dy = hrGaps[g][3] - C;
            if (dx * dx + dy * dy > s(99) * s(99)) { hrGaps[g][4] = Graphics.COLOR_BLACK; }
        }
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    // pixel size of the original -> device pixels: unchanged on the MIP screens, scaled on the AMOLED ones (390 px and more)
    function u(v as Numeric) as Numeric { return FaceScale.px(v); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; saveSteps(); WatchUi.requestUpdate(); }
    function onHide() { saveSteps(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var clock = System.getClockTime();
        if (clock.min != lastMin) {          // once a minute
            trackSteps(clock);
            lastMin = clock.min;
        }
        var nowMin = clock.hour * 60 + clock.min;
        var centre = FaceOptions.get(FaceConfig.SOBCENTRO);
        if (nowMin < lastSlow || nowMin - lastSlow >= 10 || centre != histType) {
            updateSun();
            updateWeather();
            updateZones();
            updateHistory(centre);
            saveSteps();
            lastSlow = nowMin;
        }

        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);

        // ---- Background: black, navy disc, minute ring and numbers ----
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        // resting screen, only on the AMOLED watches
        if (!awake) {
            if (FaceRest.draw(dc, FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min, colH, colM, false)) { return; }
        }

        dc.setColor(COL_BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(C, C, s(99));
        drawRing(dc, colA);

        // ---- Gauges (lower edges) and bottom strip ----
        drawGauge(dc, true, FaceConfig.ARCOESQ);
        drawGauge(dc, false, FaceConfig.ARCODIR);
        drawStrip(dc);
        if (awake) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            text.draw(dc, C, s(218), clock.sec.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER, s(40));
        }

        // ---- Top: battery ----
        var batt = System.getSystemStats().battery;
        var bt = batt.format("%d") + "%";
        var bw = text.width(dc, bt);
        var bx = C - (bw + u(17)) / 2;
        FaceData.drawBatteryIcon(dc, bx + u(6), s(26), batt, batt <= 20 ? 0xFF0000 : (batt <= 50 ? 0xFFFF00 : 0x00FF00));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, bx + u(17), s(27), bt, Graphics.TEXT_JUSTIFY_LEFT, s(60));

        // ---- Steps + goal bar ----
        var st = FaceData.value(0);
        FaceData.drawIcon(dc, 0, C - s(40), s(48));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, C - s(30), s(47), st[0], Graphics.TEXT_JUSTIFY_LEFT, s(51));
        FaceData.drawBar(dc, C - s(44), s(58), s(60), st[1], COL_ORANGE);

        // ---- Date: WEEKDAY DD MMM (day in the accent colour), in the watch language ----
        drawDate(dc, colA);

        // ---- Heart rate ring ----
        drawHeart(dc);

        // ---- Time + side fields ----
        hourFont.drawTime(dc, C, s(122), FaceOptions.get(FaceConfig.LETRAHORA),
                          FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, colA, colM);
        // room of the side values: up to the time, wider in some fonts
        var sideW = 2 * (C - dc.getTextWidthInPixels("00:00", hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA))) / 2 - s(38) - u(3));
        if (sideW > s(43)) { sideW = s(43); }
        drawSide(dc, s(38), FaceOptions.get(FaceConfig.LADOESQ), sideW);
        drawSide(dc, C * 2 - s(38), FaceOptions.get(FaceConfig.LADODIR), sideW);

        // ---- Under the time: 3 slots ----
        var t = FaceOptions.get(FaceConfig.SOBESQ);
        if (t == FaceOptions.DATA_NONE && !(Toybox has :Complications)) { t = 3; }     // the fēnix 6 does not give the sun: calories
        if (t == FaceOptions.DATA_NONE) { drawSun(dc, C - s(45)); } else { drawField(dc, C - s(45), t); }
        if (centre != FaceOptions.DATA_NONE) {
            if (centre < histLabels.size() && centre != 3) { drawHistogram(dc, centre); } else { drawField(dc, C, centre); }
        }
        t = FaceOptions.get(FaceConfig.SOBDIR);
        if (t == FaceOptions.DATA_NONE) { drawWeather(dc, C + s(45)); } else { drawField(dc, C + s(45), t); }
    }

    // ---------- Drawing ----------

    function drawRing(dc, colA) {
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(1));
        for (var i = 0; i < 60; i++) {
            if (i % 5 == 0) { continue; }
            var k = ticks[i];
            dc.drawLine(k[0], k[1], k[2], k[3]);
        }
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(s(3));
        for (var i = 0; i < 60; i += 5) {
            var k = ticks[i];
            dc.drawLine(k[0], k[1], k[2], k[3]);
        }
        dc.setPenWidth(1);
        dc.setColor(COL_GREY, Graphics.COLOR_TRANSPARENT);
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        for (var n = 0; n < 5; n++) {
            dc.drawText(nums[n][0], nums[n][1], FaceFont.xt(), ((n + 1) * 10).format("%d"), mm);
        }
    }

    // segmented gauge on the lower left (200°..240°) or lower right (300°..340°), filling from the bottom
    function drawGauge(dc, isLeft, opt) {
        var t = FaceOptions.arcData(opt);
        if (t == FaceOptions.DATA_NONE) { return; }
        var pct = FaceData.fraction(t);
        var lit = 0;
        if (pct != null) {
            if (pct > 1.0) { pct = 1.0; }
            lit = Math.round(pct * GAUGE_N).toNumber();
            if (lit == 0 && pct > 0.02) { lit = 1; }
        }
        var r = s(92);
        dc.setPenWidth(s(8));
        for (var i = 0; i < GAUGE_N; i++) {
            dc.setColor(i < lit ? (isLeft ? GAUGE_L[i] : GAUGE_R[i]) : COL_DARK, Graphics.COLOR_TRANSPARENT);
            if (isLeft) {
                var a = 240 - 5 * i;
                dc.drawArc(C, C, r, Graphics.ARC_CLOCKWISE, a, a - 4);
            } else {
                var a = 300 + 5 * i;
                dc.drawArc(C, C, r, Graphics.ARC_COUNTER_CLOCKWISE, a, a + 4);
            }
        }
        dc.setPenWidth(1);
        // icon of the data just past the bottom end of the gauge
        var ia = Math.toRadians(isLeft ? 250 : 290);
        FaceData.drawIcon(dc, t, C + (r * Math.cos(ia)).toNumber(), C - (r * Math.sin(ia)).toNumber());
    }

    // 4-zone strip (blue, green, yellow, red) with a white marker at the value of the chosen data
    function drawStrip(dc) {
        var t = FaceOptions.arcData(FaceConfig.FAIXA);
        if (t == FaceOptions.DATA_NONE) { return; }
        var x0 = C - s(26);
        var zw = s(13);
        var y = s(200);
        var h = s(4);
        for (var i = 0; i < 4; i++) {
            dc.setColor(STRIP[i], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x0 + i * zw, y, zw - u(1), h);
        }
        var pct = FaceData.fraction(t);
        if (pct == null) { return; }
        if (pct < 0.0) { pct = 0.0; }
        if (pct > 1.0) { pct = 1.0; }
        var mx = x0 + (pct * (4 * zw - u(1))).toNumber();
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[mx - s(4), y - s(7)], [mx + s(4), y - s(7)], [mx, y - u(1)]]);
    }

    function drawDate(dc, colA) {
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dow = info.day_of_week.toString().toUpper() + " ";
        var day = info.day.format("%02d");
        var mon = " " + info.month.toString().toUpper();
        var known = FaceText.known(dow + mon);     // months in an alphabet that our font does not have: the watch font
        var f = known ? text.font as Graphics.FontType : FaceFont.xtFor(dow + mon);
        var y = s(82) - u(known ? 3 : 2);
        var w = dc.getTextWidthInPixels(dow + day + mon, f);
        // between the number 50 of the minute ring and the heart-rate ring
        if (known && w > s(103)) {
            f = FaceFont.xt();
            y += u(1);
            w = dc.getTextWidthInPixels(dow + day + mon, f);
        }
        var x = C - s(30) - w / 2;
        if (x + w > C + s(20)) { x = C + s(20) - w; }
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, dow, lm);
        x += dc.getTextWidthInPixels(dow, f);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, day, lm);
        x += dc.getTextWidthInPixels(day, f);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, mon, lm);
    }

    // ring split into 20 segments, filled clockwise from the top by the heart rate (zone colour)
    function drawHeart(dc) {
        var hr = FaceData.heartRate();
        var z = ((hrZones != null) ? hrZones : [95, 114, 133, 152, 171, 190]) as Array<Number>;
        var w = s(5);
        dc.setPenWidth(w);
        dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(HX, HY, HR_R);
        if (hr != null) {
            var zone = 0;
            for (var i = 0; i < 5; i++) { if (hr >= z[i]) { zone = i + 1; } }
            var lo = z[0] - 30;
            var pct = (hr - lo).toFloat() / (z[5] - lo);
            if (pct < 0.05) { pct = 0.05; }
            dc.setColor(HR_COLS[zone], Graphics.COLOR_TRANSPARENT);
            if (pct >= 1.0) {
                dc.drawCircle(HX, HY, HR_R);
            } else {
                dc.drawArc(HX, HY, HR_R, Graphics.ARC_CLOCKWISE, 90, FaceData.norm(90 - (360 * pct).toNumber()));
            }
        }
        dc.setPenWidth(u(2));
        for (var g = 0; g < 20; g++) {
            var k = hrGaps[g];
            dc.setColor(k[4], Graphics.COLOR_TRANSPARENT);
            dc.drawLine(k[0], k[1], k[2], k[3]);
        }
        dc.setPenWidth(1);
        FaceData.drawIcon(dc, 1, HX, HY - s(9));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, HX, HY + s(7), FaceData.fmt(hr), Graphics.TEXT_JUSTIFY_CENTER, s(34));
    }

    // side field: icon above the value
    function drawSide(dc, x, t, maxW) {
        if (t == FaceOptions.DATA_NONE) { return; }
        FaceData.drawIcon(dc, t, x, s(110));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, x, s(136), FaceData.value(t)[0], Graphics.TEXT_JUSTIFY_CENTER, maxW);
    }

    // under-time slot with a data field: icon above the value
    function drawField(dc, x, t) {
        FaceData.drawIcon(dc, t, x, s(158));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, x, s(176), FaceData.value(t)[0], Graphics.TEXT_JUSTIFY_CENTER, s(47));
    }

    // next sun event: sunrise (orange, arrow up) or sunset (red-orange, arrow down)
    function drawSun(dc, x) {
        var now = Time.now().value();
        var up = true;
        var txt = "--:--";
        if (srSec != null && now < srSec) { txt = srTxt; }
        else if (ssSec != null && now < ssSec) { txt = ssTxt; up = false; }
        else if (sr2Sec != null) { txt = sr2Txt; }
        var y = s(162);
        dc.setColor(up ? COL_ORANGE : 0xFF5500, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(6));
        dc.drawArc(x, y, u(3), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - u(9), y + u(1), u(19), u(1));
        if (up) {
            dc.fillPolygon([[x, y - u(13)], [x - u(3), y - u(10)], [x + u(3), y - u(10)]]);
        } else {
            dc.fillPolygon([[x, y - u(9)], [x - u(3), y - u(12)], [x + u(3), y - u(12)]]);
        }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, x, s(176), txt, Graphics.TEXT_JUSTIFY_CENTER, s(47));
    }

    function drawWeather(dc, x) {
        var y = s(158);
        var c = wCond;
        if (c == null) {
            drawCloud(dc, x, y, COL_DARK);
        } else if (c == 0 || c == 23 || c == 40) {                         // clear
            FaceData.drawIcon(dc, 11, x, y);
        } else if (c == 1 || c == 22 || c == 52) {                         // partly cloudy
            FaceData.drawIcon(dc, 11, x + u(4), y - u(3));
            drawCloud(dc, x - u(2), y + u(1), COL_WHITE);
        } else if (isSnow(c)) {
            drawCloud(dc, x, y - u(2), COL_GREY);
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x - u(5), y + u(7), u(1)); dc.fillCircle(x, y + u(9), u(1)); dc.fillCircle(x + u(5), y + u(7), u(1));
        } else if (isRain(c)) {
            drawCloud(dc, x, y - u(2), COL_GREY);
            dc.setColor(0x00AAFF, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(u(2));
            for (var i = -1; i <= 1; i++) { dc.drawLine(x + i * u(5) + u(1), y + u(5), x + i * u(5) - u(1), y + u(9)); }
            dc.setPenWidth(1);
        } else {                                                            // cloudy, fog, other
            drawCloud(dc, x, y, COL_GREY);
        }
        var txt = "--";
        if (wTemp != null) {
            var tv = wTemp;
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) { tv = tv * 9 / 5 + 32; }
            txt = tv.toNumber().format("%d") + "°";
        }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, x, s(176), txt, Graphics.TEXT_JUSTIFY_CENTER, s(47));
    }

    function drawCloud(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - u(4), y + u(1), u(4));
        dc.fillCircle(x + u(1), y - u(2), u(5));
        dc.fillCircle(x + u(5), y + u(1), u(4));
        dc.fillRectangle(x - u(8), y + u(1), u(17), u(4));
    }

    function isSnow(c) {
        return c == 4 || c == 7 || (c >= 16 && c <= 19) || c == 21 || c == 34 || (c >= 43 && c <= 44)
            || (c >= 46 && c <= 51);
    }

    function isRain(c) {
        return c == 3 || c == 6 || (c >= 10 && c <= 15) || (c >= 24 && c <= 28) || c == 31 || c == 45;
    }

    // 12 bars, one per hour (oldest on the left), with the data name above
    function drawHistogram(dc, t) {
        var vals = (t == 0) ? stepBuckets : hist;
        var col = (t == 0) ? COL_ORANGE : FaceData.DATA_COLORS[t];
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, C, s(157), histLabels[t], Graphics.TEXT_JUSTIFY_CENTER, s(60));
        var bw = s(3);
        var x0 = C - (12 * bw - u(1)) / 2;
        var yb = s(189);
        var hMax = s(22);
        if (vals == null) {
            dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x0, yb - u(1), 12 * bw - u(1), u(1));
            return;
        }
        var v = vals as Array;
        // scale: steps from 0, BB/stress 0..100, HR/altitude between min and max
        var lo = 0;
        var hi = (t == 2 || t == 4) ? 100 : 0;
        if (t == 1 || t == 5) { lo = 999999; }
        for (var i = 0; i < 12; i++) {
            if (v[i] == null) { continue; }
            var n = v[i] as Number;
            if (n > hi) { hi = n; }
            if ((t == 1 || t == 5) && n < lo) { lo = n; }
        }
        if (t == 1 || t == 5) { lo -= (t == 1) ? 10 : 20; }
        if (hi - lo < 10) { hi = lo + 10; }
        for (var i = 0; i < 12; i++) {
            var h = u(1);
            if (v[i] != null) {
                h = u(2) + ((hMax - u(2)) * ((v[i] as Number) - lo) / (hi - lo)).toNumber();
                if (h > hMax) { h = hMax; }
                if (h < u(2)) { h = u(2); }
                dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
            }
            dc.fillRectangle(x0 + i * bw, yb - h, bw - u(1), h);
        }
    }

    // ---------- Slow data ----------

    function updateSun() {
        srSec = null; ssSec = null; sr2Sec = null;
        var sun = FaceSun.times();
        var sr = sun[0];
        var ss = sun[1];
        var sr2 = sun[2];
        if (sr != null) { srSec = sr.value(); srTxt = fmtMoment(sr); }
        if (ss != null) { ssSec = ss.value(); ssTxt = fmtMoment(ss); }
        if (sr2 != null) { sr2Sec = sr2.value(); sr2Txt = fmtMoment(sr2); }
    }

    function fmtMoment(m) {
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        var h = i.hour as Number;
        if (!System.getDeviceSettings().is24Hour) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        return h.format("%02d") + ":" + (i.min as Number).format("%02d");
    }

    function updateWeather() {
        wTemp = null; wCond = null;
        if (!(Toybox has :Weather)) { return; }
        var cc = Weather.getCurrentConditions();
        if (cc == null) { return; }
        wTemp = cc.temperature;
        wCond = cc.condition;
    }

    function updateZones() {
        hrZones = null;
        if ((Toybox has :UserProfile) && (UserProfile has :getHeartRateZones)) {
            var z = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
            if (z != null && z.size() >= 6) { hrZones = z; }
        }
    }

    // hourly averages of the last 12 hours from the sensor history (HR, Body Battery, stress, altitude)
    function updateHistory(t) {
        hist = null;
        histType = t;
        if (!(Toybox has :SensorHistory)) { return; }
        var opt = {:period => new Time.Duration(12 * 3600), :order => SensorHistory.ORDER_NEWEST_FIRST};
        var it = null;
        if (t == 1 && (SensorHistory has :getHeartRateHistory)) { it = SensorHistory.getHeartRateHistory(opt); }
        else if (t == 2 && (SensorHistory has :getBodyBatteryHistory)) { it = SensorHistory.getBodyBatteryHistory(opt); }
        else if (t == 4 && (SensorHistory has :getStressHistory)) { it = SensorHistory.getStressHistory(opt); }
        else if (t == 5 && (SensorHistory has :getElevationHistory)) { it = SensorHistory.getElevationHistory(opt); }
        if (it == null) { return; }
        var sum = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
        var cnt = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        var now = Time.now().value();
        var smp = it.next();
        var guard = 0;
        while (smp != null && guard < 900) {        // keep the work bounded
            if (smp.data != null && smp.when != null) {
                var idx = 11 - (now - smp.when.value()) / 3600;
                if (idx < 0) { break; }
                if (idx <= 11) {
                    sum[idx] += smp.data.toFloat();
                    cnt[idx] += 1;
                }
            }
            smp = it.next();
            guard++;
        }
        var out = new Array<Number?>[12];
        var any = false;
        for (var i = 0; i < 12; i++) {
            if (cnt[i] > 0) { out[i] = (sum[i] / cnt[i]).toNumber(); any = true; }
        }
        if (any) { hist = out; }
    }

    // ---------- Hourly steps (own record, kept in Storage) ----------

    function trackSteps(clock) {
        var key = (Time.now().value() + clock.timeZoneOffset) / 3600;
        var shift = key - stepHour;
        if (shift < 0 || shift >= 12) {
            for (var i = 0; i < 12; i++) { stepBuckets[i] = 0; }
        } else if (shift > 0) {
            for (var i = 0; i < 12; i++) { stepBuckets[i] = (i + shift < 12) ? stepBuckets[i + shift] : 0; }
        }
        stepHour = key;
        var act = ActivityMonitor.getInfo();
        if (act == null || act.steps == null) { return; }
        var steps = act.steps as Number;
        if (lastSteps >= 0) {
            var d = steps - lastSteps;
            if (d < 0) { d = steps; }      // counter reset at midnight
            stepBuckets[11] += d;
        }
        lastSteps = steps;
    }

    function loadSteps() {
        try {
            var b = Application.Storage.getValue("sb");
            var h = Application.Storage.getValue("sh");
            var l = Application.Storage.getValue("ls");
            if (b instanceof Array && (b as Array).size() == 12 && h instanceof Number && l instanceof Number) {
                for (var i = 0; i < 12; i++) {
                    var v = (b as Array)[i];
                    stepBuckets[i] = (v instanceof Number) ? v : 0;
                }
                stepHour = h;
                lastSteps = l;
            }
        } catch (e) {
            stepHour = 0;
        }
    }

    function saveSteps() {
        try {
            Application.Storage.setValue("sb", stepBuckets);
            Application.Storage.setValue("sh", stepHour);
            Application.Storage.setValue("ls", lastSteps);
        } catch (e) {
            // storage not available: the record restarts on the next load
        }
    }
}
