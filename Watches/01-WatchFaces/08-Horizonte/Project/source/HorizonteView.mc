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
    // histogram label of each data type (only steps, HR, Body Battery, stress, altitude have a history)
    const HIST_LABELS = ["STEPS", "HR", "BB", "", "STRESS", "ALT"];

    // precomputed geometry (device pixels, set in onLayout)
    var ticks as Array<Array<Number>> = [] as Array<Array<Number>>;    // [x1, y1, x2, y2] per minute
    var nums as Array<Array<Number>> = [] as Array<Array<Number>>;     // [x, y] of 10, 20 .. 50
    var hrGaps as Array<Array<Number>> = [] as Array<Array<Number>>;   // gaps that split the heart rate ring
    var HX = 176;
    var HY = 70;
    var HR_R = 22;

    var hourFont;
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
            var r2 = C - 1;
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
        HX = C + s(46); HY = s(70); HR_R = s(22);
        hrGaps = new Array<Array<Number>>[20];
        for (var g = 0; g < 20; g++) {
            var a = Math.toRadians(g * 18);
            var r1 = HR_R - s(4);
            var r2 = HR_R + s(4);
            hrGaps[g] = [Math.round(HX + r1 * Math.sin(a)).toNumber(), Math.round(HY - r1 * Math.cos(a)).toNumber(),
                         Math.round(HX + r2 * Math.sin(a)).toNumber(), Math.round(HY - r2 * Math.cos(a)).toNumber()];
        }
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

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
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

        // ---- Background: black, navy disc, minute ring and numbers ----
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(COL_BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(C, C, s(99));
        drawRing(dc, colA);

        // ---- Gauges (lower edges) and bottom strip ----
        drawGauge(dc, true, FaceConfig.ARCOESQ);
        drawGauge(dc, false, FaceConfig.ARCODIR);
        drawStrip(dc);
        if (awake) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C, s(217), Graphics.FONT_XTINY, clock.sec.format("%02d"), mm);
        }

        // ---- Top: battery ----
        var batt = System.getSystemStats().battery;
        var bt = batt.format("%d") + "%";
        var bw = dc.getTextWidthInPixels(bt, Graphics.FONT_XTINY);
        var bx = C - (bw + 12) / 2;
        drawBolt(dc, bx + 4, s(26), batt <= 20 ? 0xFF0000 : (batt <= 50 ? 0xFFFF00 : 0x00FF00));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(bx + 12, s(26), Graphics.FONT_XTINY, bt, lm);

        // ---- Steps + goal bar ----
        var st = FaceData.value(0);
        FaceData.drawIcon(dc, 0, C - s(36), s(46));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(26), s(46), Graphics.FONT_XTINY, st[0], lm);
        FaceData.drawBar(dc, C - s(44), s(58), s(60), st[1], COL_ORANGE);

        // ---- Date: MMM DD WEEKDAY (day in the accent colour), in the watch language ----
        drawDate(dc, colA);

        // ---- Heart rate ring ----
        drawHeart(dc);

        // ---- Time + side fields ----
        hourFont.drawTime(dc, C, s(122), FaceOptions.get(FaceConfig.LETRAHORA),
                          FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, colA, colM);
        drawSide(dc, s(38), FaceOptions.get(FaceConfig.LADOESQ));
        drawSide(dc, C * 2 - s(38), FaceOptions.get(FaceConfig.LADODIR));

        // ---- Under the time: 3 slots ----
        var t = FaceOptions.get(FaceConfig.SOBESQ);
        if (t == FaceOptions.DATA_NONE) { drawSun(dc, C - s(48)); } else { drawField(dc, C - s(48), t); }
        if (centre != FaceOptions.DATA_NONE) {
            if (centre < HIST_LABELS.size() && centre != 3) { drawHistogram(dc, centre); } else { drawField(dc, C, centre); }
        }
        t = FaceOptions.get(FaceConfig.SOBDIR);
        if (t == FaceOptions.DATA_NONE) { drawWeather(dc, C + s(48)); } else { drawField(dc, C + s(48), t); }
    }

    // ---------- Drawing ----------

    function drawRing(dc, colA) {
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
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
            dc.drawText(nums[n][0], nums[n][1], Graphics.FONT_XTINY, ((n + 1) * 10).format("%d"), mm);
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
            dc.fillRectangle(x0 + i * zw, y, zw - 1, h);
        }
        var pct = FaceData.fraction(t);
        if (pct == null) { return; }
        if (pct < 0.0) { pct = 0.0; }
        if (pct > 1.0) { pct = 1.0; }
        var mx = x0 + (pct * (4 * zw - 1)).toNumber();
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[mx - s(4), y - s(7)], [mx + s(4), y - s(7)], [mx, y - 1]]);
    }

    function drawBolt(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[x + 2, y - 8], [x - 4, y + 1], [x, y + 1], [x - 2, y + 8], [x + 4, y - 1], [x, y - 1]]);
    }

    function drawDate(dc, colA) {
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var mon = info.month.toString().toUpper() + " ";
        var day = info.day.format("%02d");
        var dow = " " + info.day_of_week.toString().toUpper();
        var f = Graphics.FONT_TINY;
        var w = dc.getTextWidthInPixels(mon + day + dow, f);
        // keep clear of the heart-rate ring (its left edge is at about C + 21)
        if (w > s(92)) {
            f = Graphics.FONT_XTINY;
            w = dc.getTextWidthInPixels(mon + day + dow, f);
        }
        var x = C - s(30) - w / 2;
        if (x + w > C + s(16)) { x = C + s(16) - w; }
        var y = s(80);
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, mon, lm);
        x += dc.getTextWidthInPixels(mon, f);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, day, lm);
        x += dc.getTextWidthInPixels(day, f);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, dow, lm);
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
        dc.setPenWidth(2);
        dc.setColor(COL_BG, Graphics.COLOR_TRANSPARENT);
        for (var g = 0; g < 20; g++) {
            var k = hrGaps[g];
            dc.drawLine(k[0], k[1], k[2], k[3]);
        }
        dc.setPenWidth(1);
        FaceData.drawIcon(dc, 1, HX, HY - s(8));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(HX, HY + s(8), Graphics.FONT_XTINY, FaceData.fmt(hr),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // side field: icon above the value
    function drawSide(dc, x, t) {
        if (t == FaceOptions.DATA_NONE) { return; }
        FaceData.drawIcon(dc, t, x, s(110));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, s(134), Graphics.FONT_XTINY, FaceData.value(t)[0],
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // under-time slot with a data field: icon above the value
    function drawField(dc, x, t) {
        FaceData.drawIcon(dc, t, x, s(160));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, s(180), Graphics.FONT_XTINY, FaceData.value(t)[0],
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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
        dc.setPenWidth(6);
        dc.drawArc(x, y, 3, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - 9, y + 1, 19, 1);
        if (up) {
            dc.fillPolygon([[x, y - 13], [x - 3, y - 10], [x + 3, y - 10]]);
        } else {
            dc.fillPolygon([[x, y - 9], [x - 3, y - 12], [x + 3, y - 12]]);
        }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, s(180), Graphics.FONT_XTINY, txt, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawWeather(dc, x) {
        var y = s(160);
        var c = wCond;
        if (c == null) {
            drawCloud(dc, x, y, COL_DARK);
        } else if (c == 0 || c == 23 || c == 40) {                         // clear
            FaceData.drawIcon(dc, 11, x, y);
        } else if (c == 1 || c == 22 || c == 52) {                         // partly cloudy
            FaceData.drawIcon(dc, 11, x + 4, y - 4);
            drawCloud(dc, x - 2, y + 2, COL_WHITE);
        } else if (isSnow(c)) {
            drawCloud(dc, x, y - 2, COL_GREY);
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x - 5, y + 7, 1); dc.fillCircle(x, y + 9, 1); dc.fillCircle(x + 5, y + 7, 1);
        } else if (isRain(c)) {
            drawCloud(dc, x, y - 2, COL_GREY);
            dc.setColor(0x00AAFF, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            for (var i = -1; i <= 1; i++) { dc.drawLine(x + i * 5 + 1, y + 5, x + i * 5 - 1, y + 9); }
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
        dc.drawText(x, s(180), Graphics.FONT_XTINY, txt, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawCloud(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 4, y + 1, 4);
        dc.fillCircle(x + 1, y - 2, 5);
        dc.fillCircle(x + 5, y + 1, 4);
        dc.fillRectangle(x - 8, y + 1, 17, 4);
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
        dc.drawText(C, s(154), Graphics.FONT_XTINY, HIST_LABELS[t], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var bw = s(4);
        var x0 = C - (12 * bw - 1) / 2;
        var yb = s(189);
        var hMax = s(22);
        if (vals == null) {
            dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x0, yb - 1, 12 * bw - 1, 1);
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
            var h = 1;
            if (v[i] != null) {
                h = 2 + ((hMax - 2) * ((v[i] as Number) - lo) / (hi - lo)).toNumber();
                if (h > hMax) { h = hMax; }
                if (h < 2) { h = 2; }
                dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
            }
            dc.fillRectangle(x0 + i * bw, yb - h, bw - 1, h);
        }
    }

    // ---------- Slow data ----------

    function updateSun() {
        srSec = null; ssSec = null; sr2Sec = null;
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
        var sr2 = Weather.getSunrise(loc, now.add(new Time.Duration(86400)));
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
