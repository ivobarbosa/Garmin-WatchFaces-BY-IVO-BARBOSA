// Cume - customisable outdoor watch face for the fēnix 7 Pro (47 mm, 260x260 MIP)
// Author: Ivo Barbosa
//
// Everything is drawn in code (scaled to 240/260/280 px screens): fixed parts (ticks, sunrise/sunset icons,
// heart rate circle, sun, bell, chart axis) and what is customisable:
// time font and colours, line and seconds (accent), 4 data fields in the left column, 2 at the bottom
// and the 2 arcs (see settings.txt; defaults = original look).
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class CumeView extends WatchUi.WatchFace {

    var C = 130;          // screen centre (device pixels)
    const COL_WHITE  = 0xFFFFFF;
    const COL_ORANGE = 0xFFAA00;
    const COL_TEAL   = 0x00FFAA;
    const COL_YELLOW = 0xFFFF00;
    const COL_GREY   = 0xAAAAAA;
    const COL_CHART_FILL = 0x005555;

    // left column (260 px design): icon at x=38, value at x=48
    const ROWS = [80, 106, 132, 158];
    // elevation profile (device pixels, set in onLayout)
    var CH_X0 = 50;
    var CH_X1 = 210;
    var CH_YB = 206;
    var CH_H = 20;

    var hourFont;
    var awake = true;

    // values recalculated only every 10 minutes
    var lastSlow = -100;
    var sunriseTxt = "--:--";
    var sunsetTxt = "--:--";
    var elevPts as Array<Array<Number>>? = null;     // Array of [x, y] for the chart
    var lastElev = null;

    // texts on the face: Portuguese on a watch set to Portuguese, English on the others
    var days as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    var months as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"]
        : ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
        CH_X0 = s(50); CH_X1 = s(210); CH_YB = s(206); CH_H = s(20);
        lastSlow = -100;     // recompute the elevation points at this scale
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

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

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        drawBackground(dc);

        // ---- Arcs (fill from bottom to top) ----
        FaceArc.draw(dc, C, C, s(120), s(8), true, FaceConfig.ARCOESQ);
        FaceArc.draw(dc, C, C, s(120), s(8), false, FaceConfig.ARCODIR);

        // ---- Sunrise / sunset ----
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(44), s(38), Graphics.FONT_XTINY, sunriseTxt, lm);
        dc.setColor(COL_GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + s(24), s(38), Graphics.FONT_XTINY, sunsetTxt, lm);

        // ---- Date ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.setColor(COL_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(60), Graphics.FONT_TINY, days[info.day_of_week - 1] + " " + info.day.format("%d") + " " + months[info.month - 1], mm);

        // ---- Time: hours above minutes, centred at C-6, with an accent line between them ----
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        dc.setColor(colH, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(6), C - s(30), f, FaceHourFont.hourText(clock), mm);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(6), C + s(30), f, clock.min.format("%02d"), mm);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C - s(34), C - 1, s(61), 4);
        if (awake) {
            dc.drawText(C + s(62), C - s(22), Graphics.FONT_XTINY, clock.sec.format("%02d"), mm);
        }

        // ---- Heart rate (circle, fixed) ----
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + s(64), C + s(16), Graphics.FONT_TINY, FaceData.value(1)[0], mm);

        // ---- Left column (4 data fields) ----
        for (var p = 0; p < 4; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            FaceData.drawIcon(dc, t, s(38), s(ROWS[p] + 2));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(s(48), s(ROWS[p]), Graphics.FONT_XTINY, FaceData.value(t)[0], lm);
        }

        // ---- Solar + notifications (fixed) ----
        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + s(53), C + s(44), Graphics.FONT_XTINY, (solar != null && solar >= 0) ? solar.format("%d") + "%" : "--", lm);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C + s(104), C + s(45), Graphics.FONT_XTINY, settings.notificationCount.format("%d"), lm);

        // ---- Elevation profile ----
        drawElevation(dc);

        // ---- Bottom: left (icon + value) and right (value + icon) ----
        var t = FaceOptions.get(FaceConfig.BAIXOESQ);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIcon(dc, t, C - s(66), s(222));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C - s(56), s(222), Graphics.FONT_XTINY, valueText(t), lm);
        }
        t = FaceOptions.get(FaceConfig.BAIXODIR);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIcon(dc, t, C + s(46), s(222));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C + s(36), s(222), Graphics.FONT_XTINY, valueText(t), rm);
        }
    }

    // altitude: also uses the last value of the elevation history
    function valueText(t) {
        if (t == 5) {
            var alt = getAltitude();
            return alt != null ? alt.format("%d") + "m" : "--";
        }
        return FaceData.value(t)[0];
    }

    // ---------- Drawing ----------

    // fixed background: ticks (not over the arcs), sunrise/sunset icons, heart rate circle, sun, bell, chart axis
    function drawBackground(dc) {
        var rOut = s(124);
        for (var i = 0; i < 60; i++) {
            var deg = i * 6;
            if ((deg >= 45 && deg <= 135) || (deg >= 225 && deg <= 315)) { continue; }
            var a = Math.toRadians(deg - 90);
            var major = (i % 5 == 0);
            var r1 = s(major ? 112 : 117);
            dc.setColor(major ? 0xAAAAAA : 0x555555, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(major ? 2 : 1);
            dc.drawLine(C + r1 * Math.cos(a), C + r1 * Math.sin(a), C + rOut * Math.cos(a), C + rOut * Math.sin(a));
        }
        dc.setPenWidth(1);
        drawSunrise(dc, C - s(54), s(40), COL_ORANGE, true);
        drawSunrise(dc, C + s(14), s(40), COL_GREY, false);
        // heart rate circle
        var hx = C + s(64);
        var hy = C + s(10);
        dc.setColor(0xFF5500, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawCircle(hx, hy, s(20));
        dc.setPenWidth(1);
        FaceData.drawIcon(dc, 1, hx, hy - s(9));
        FaceData.drawIcon(dc, 11, C + s(44), C + s(44));
        FaceData.drawIcon(dc, 10, C + s(96), C + s(44));
        // elevation chart axis
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(CH_X0, CH_YB, CH_X1, CH_YB);
    }

    // half sun on the horizon with an arrow up (sunrise) or down (sunset)
    function drawSunrise(dc, x, y, color, up) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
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

    // ---------- Slow data ----------

    function updateSun() {
        sunriseTxt = "--:--";
        sunsetTxt = "--:--";
        if (!(Toybox has :Weather) || !(Weather has :getSunrise)) { return; }
        var loc = FaceData.location();   // GPS, weather or the last known location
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

    // Last 4 hours of elevation, reduced to 41 points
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
