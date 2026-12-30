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

(:color)
class CumeView extends WatchUi.WatchFace {

    var C = 130;          // screen centre (device pixels)
    const COL_WHITE  = 0xFFFFFF;
    const COL_ORANGE = 0xFFAA00;
    const COL_TEAL   = 0x00FFAA;
    const COL_YELLOW = 0xFFFF00;
    const COL_GREY   = 0xAAAAAA;
    const COL_CHART_FILL = 0x005555;

    // left column (260 px design): icon at x=36, value at x=49
    const ROWS = [83, 108, 133, 158];
    // elevation profile (device pixels, set in onLayout)
    var CH_X0 = 50;
    var CH_X1 = 210;
    var CH_YB = 206;
    var CH_H = 20;

    var hourFont;
    var text as FaceText;      // medium size values
    var awake = true;

    // values recalculated only every 10 minutes
    var lastSlow = -100;
    var hasSun as Boolean = Toybox has :Complications;     // sunrise and sunset, not on the fēnix 6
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
        text = new FaceText();
    }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
        CH_X0 = s(50); CH_X1 = s(210); CH_YB = s(206); CH_H = s(20);
        lastSlow = -100;     // recompute the elevation points at this scale
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    // pixel size of the original -> device pixels: unchanged on the MIP screens, scaled on the AMOLED ones (390 px and more)
    function u(v as Numeric) as Numeric { return FaceScale.px(v); }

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
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        // resting screen, only on the AMOLED watches
        if (!awake) {
            if (FaceRest.draw(dc, FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min, colH, colM, true)) { return; }
        }

        drawBackground(dc);

        // ---- Arcs (fill from bottom to top) ----
        FaceArc.draw(dc, C, C, s(120), s(8), true, FaceConfig.ARCOESQ);
        FaceArc.draw(dc, C, C, s(120), s(8), false, FaceConfig.ARCODIR);

        // ---- Sunrise / sunset ----
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        if (hasSun) {
            text.draw(dc, C - s(47), s(44), sunriseTxt, Graphics.TEXT_JUSTIFY_LEFT, s(50));
            text.draw(dc, C + s(25), s(44), sunsetTxt, Graphics.TEXT_JUSTIFY_LEFT, s(50));
        } else {        // the fēnix 6 does not give the sun: distance and intensity minutes
            text.draw(dc, C - s(53), s(44), FaceData.value(9)[0], Graphics.TEXT_JUSTIFY_LEFT, s(50));
            text.draw(dc, C + s(27), s(44), FaceData.value(8)[0], Graphics.TEXT_JUSTIFY_LEFT, s(50));
        }

        // ---- Date ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.setColor(COL_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(61), FaceFont.tiny(), days[info.day_of_week - 1] + " " + info.day.format("%d") + " " + months[info.month - 1], mm);

        // ---- Time: hours above minutes, centred at C-6, with an accent line between them ----
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        dc.setColor(colH, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(6), C - s(30), f, FaceHourFont.hourText(clock), mm);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(6), C + s(30), f, clock.min.format("%02d"), mm);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C - s(34), C - u(1), s(61), u(4));
        if (awake) {
            text.draw(dc, C + s(60), C - s(24), clock.sec.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER, s(40));
        }

        // ---- Heart rate (circle, fixed) ----
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        var hrTxt = FaceData.value(1)[0] as String;
        if (hrTxt.length() < 3) {
            dc.drawText(C + s(60), C + s(16), FaceFont.tiny(), hrTxt, mm);
        } else {      // 3 digits: a little smaller, clear of the circle
            text.draw(dc, C + s(60), C + s(17), hrTxt, Graphics.TEXT_JUSTIFY_CENTER, s(40));
        }

        // ---- Left column (4 data fields); the room ends at the hours, wider in some time fonts ----
        var colW = C - s(6) - dc.getTextWidthInPixels("00", f) / 2 - s(49) - u(4) + (FaceOptions.get(FaceConfig.LETRAHORA) == 0 ? s(4) : 0);     // the LCD digits have a wider margin
        for (var p = 0; p < 4; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            FaceData.drawIcon(dc, t, s(36), s(ROWS[p] + 2));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            drawValue(dc, s(49), s(ROWS[p] + 2), FaceData.value(t)[0] as String, Graphics.TEXT_JUSTIFY_LEFT, colW);
        }

        // ---- Solar + notifications (fixed) ----
        // the AMOLED watches have no solar charging: outside temperature beside the sun instead
        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, C + s(54), C + s(44), FaceScale.k > 1.2 ? FaceData.temperature() : (solar != null && solar >= 0) ? solar.format("%d") + "%" : "--", Graphics.TEXT_JUSTIFY_LEFT, s(46));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        text.draw(dc, C + s(99), C + s(23), settings.notificationCount > 99 ? "99" : settings.notificationCount.format("%d"), Graphics.TEXT_JUSTIFY_CENTER, s(24));      // three digits touch the arc

        // ---- Elevation profile ----
        drawElevation(dc);

        // ---- Bottom: left (icon + value) and right (value + icon) ----
        var t = FaceOptions.get(FaceConfig.BAIXOESQ);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIconK(dc, t, C - s(66), s(217), bottomK(t));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            drawValue(dc, C - s(66) + u(12), s(217), valueText(t) as String, Graphics.TEXT_JUSTIFY_LEFT, s(51));
        }
        t = FaceOptions.get(FaceConfig.BAIXODIR);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIconK(dc, t, C + s(66), s(217), bottomK(t));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            drawValue(dc, C + s(66) - u(12), s(217), valueText(t) as String, Graphics.TEXT_JUSTIFY_RIGHT, s(51));
        }
    }

    // icons of the bottom fields: the wide and the tall ones a little smaller, clear of the value and of the ticks
    function bottomK(t) as Float { return t == 0 || t == 1 || t == 6 ? 1.0 : 0.8; }

    // value that never goes past maxW: in the smaller font, then without its unit (km, m, %), then in thousands
    function drawValue(dc, x, y, txt as String, just, maxW) as Void {
        var xt = FaceFont.xt();
        if (text.width(dc, txt) > maxW && dc.getTextWidthInPixels(txt, xt) > maxW) {
            var n = txt.length();
            while (n > 1 && "km%".find(txt.substring(n - 1, n) as String) != null) { n -= 1; }
            txt = txt.substring(0, n) as String;
            var v = txt.toNumber();
            if (dc.getTextWidthInPixels(txt, xt) > maxW + 1 && v != null && v >= 10000) {
                txt = (v / 1000.0).format("%.1f") + "k";
                if (dc.getTextWidthInPixels(txt, xt) > maxW) { txt = (v / 1000).format("%d") + "k"; }
            } else if (dc.getTextWidthInPixels(txt, xt) > maxW && v != null && txt.find(".") != null) { txt = v.format("%d"); }
        }
        text.draw(dc, x, y, txt, just, maxW);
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
            dc.setPenWidth(u(major ? 2 : 1));
            dc.drawLine(C + r1 * Math.cos(a), C + r1 * Math.sin(a), C + rOut * Math.cos(a), C + rOut * Math.sin(a));
        }
        dc.setPenWidth(1);
        if (hasSun) {
            drawSunrise(dc, C - s(59), s(49), COL_ORANGE, true);
            drawSunrise(dc, C + s(13), s(49), COL_GREY, false);
        } else {
            FaceData.drawIcon(dc, 9, C - s(62), s(43));
            FaceData.drawIcon(dc, 8, C + s(16), s(42));
        }
        // heart rate circle
        var hx = C + s(60);
        var hy = C + s(10);
        dc.setColor(0xFF5500, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawCircle(hx, hy, s(22));
        dc.setPenWidth(1);
        FaceData.drawIcon(dc, 1, hx, hy - s(9) - u(2));
        FaceData.drawIconK(dc, 11, C + s(44), C + s(44), 0.86);
        FaceData.drawIcon(dc, 10, C + s(99), C + s(3) - u(1));     // bell above the number, both clear of the right arc
        // elevation chart axis
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(1));
        dc.drawLine(CH_X0, CH_YB, CH_X1, CH_YB);
        dc.setPenWidth(1);
    }

    // half sun on the horizon with an arrow up (sunrise) or down (sunset)
    function drawSunrise(dc, x, y, color, up) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(6));
        dc.drawArc(x, y, u(3), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - u(9), y + u(1), u(19), u(1));
        if (up) {
            dc.fillPolygon([[x, y - u(13)], [x - u(3), y - u(10)], [x + u(3), y - u(10)]]);
        } else {
            dc.fillPolygon([[x, y - u(9)], [x - u(3), y - u(12)], [x + u(3), y - u(12)]]);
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
        dc.setPenWidth(u(2));
        for (var i = 1; i < n; i++) {
            dc.drawLine(ep[i - 1][0], ep[i - 1][1], ep[i][0], ep[i][1]);
        }
        dc.setPenWidth(1);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(ep[n - 1][0], ep[n - 1][1], u(3));
    }

    // ---------- Slow data ----------

    function updateSun() {
        sunriseTxt = "--:--";
        sunsetTxt = "--:--";
        var sun = FaceSun.times();
        var sr = sun[0];
        var ss = sun[1];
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
        var h = CH_H - u(3);
        elevPts = new Array<Array<Number>>[buckets];
        for (var b = 0; b < buckets; b++) {
            var x = CH_X0 + (w * b) / (buckets - 1);
            var y = CH_YB - u(2) - (h * (pts[b] - mn) / range).toNumber();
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
