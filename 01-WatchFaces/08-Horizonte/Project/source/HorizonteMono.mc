// Horizonte for the Instinct watches (black and white, see FaceMono.mc)
// Author: Ivo Barbosa
//
// Same layout as the colour version: battery, steps and date at the top, the segmented heart rate ring (here the round
// window), a field on each side of the time, sun | last 12 hours | weather under it, the two segmented gauges on the
// lower edges and the strip with its marker. There is no room left on the edge for the minute marks.
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.UserProfile;
import Toybox.WatchUi;

(:mono)
class HorizonteView extends FaceMonoView {
    var hist as Array<Number>? = null;       // last 12 hours of the centre field (not for the steps)
    // own record of the steps of the last 12 hours (the watch has no hourly steps)
    var steps12 as Array<Number> = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array<Number>;
    var stepHour as Number = 0;
    var lastSteps as Number = -1;
    var lastMin as Number = -1;
    var histType as Number = -1;

    function initialize() { FaceMonoView.initialize(); loadSteps(); }

    function onEnterSleep() { saveSteps(); FaceMonoView.onEnterSleep(); }
    function onHide() { saveSteps(); }

    function onUpdate(dc) {
        var centre = FaceOptions.get(FaceConfig.SOBCENTRO) as Number;
        if (centre != histType) { histType = centre; lastSlow = -100; }
        var clock = start(dc);
        if (clock.min != lastMin) { trackSteps(clock); lastMin = clock.min; }

        drawHeart(dc);

        // battery, steps with the goal bar, date
        pair(dc, s(69), s(19), 6, s(60));
        var st = FaceData.value(0);
        var x0 = s(38);
        icon(dc, 0, x0 + 6, s(35));
        text(dc, x0 + 16, s(35), st[0] as String, LEFT);
        var w = s(60);
        dc.fillRectangle(x0, s(46), w, 3);
        grey(dc, x0, s(46), w, 3);
        var f = st[1] as Float;
        dc.fillRectangle(x0, s(46), (w * (f > 1.0 ? 1.0 : f)).toNumber(), 3);
        text(dc, s(k < 1.0 ? 64 : 61), s(56), dateText(true), CENTRE);

        // time with a field on each side
        hourFont.drawTime(dc, C, s(87), FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min.format("%02d"), WHITE, WHITE, WHITE);
        stack(dc, s(21), s(80), s(15), FaceOptions.get(FaceConfig.LADOESQ) as Number, s(26));
        stack(dc, 2 * C - s(21), s(80), s(15), FaceOptions.get(FaceConfig.LADODIR) as Number, s(30));

        // under the time
        var t = FaceOptions.get(FaceConfig.SOBESQ) as Number;
        var next = nextSun();
        if (t != FaceOptions.DATA_NONE || next == null) { stack(dc, C - s(40), s(116), s(15), t != FaceOptions.DATA_NONE ? t : 3, s(36)); }
        else {
            sunIcon(dc, C - s(40), s(117), next[1] as Boolean);
            text(dc, C - s(40), s(131), next[0] as String, CENTRE);
        }
        if (centre == 0 || centre == 1 || centre == 2 || centre == 4 || centre == 5) { drawHistory(dc, centre); }
        else { stack(dc, C, s(116), s(15), centre, s(40)); }
        t = FaceOptions.get(FaceConfig.SOBDIR) as Number;
        if (t != FaceOptions.DATA_NONE) { stack(dc, C + s(43), s(116), s(15), t, s(36)); }
        else {
            weatherIcon(dc, C + s(41), s(118));
            text(dc, C + s(43), s(131), fit(dc, temp, s(34)), CENTRE);
        }

        drawGauge(dc, true, FaceOptions.arcData(FaceConfig.ARCOESQ) as Number);
        drawGauge(dc, false, FaceOptions.arcData(FaceConfig.ARCODIR) as Number);
        drawStrip(dc, FaceOptions.arcData(FaceConfig.FAIXA) as Number);
        if (awake) { text(dc, C, s(163), clock.sec.format("%02d"), CENTRE); }
    }

    // ring of 20 segments that fills with the heart rate, between zone 1 and the maximum
    function drawHeart(dc) as Void {
        var hr = FaceData.heartRate() as Number?;
        var f = null as Float?;
        if (hr != null) {
            var lo = 65;
            var hi = 190;
            if (UserProfile has :getHeartRateZones) {
                var z = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
                if (z != null && z.size() >= 6) { lo = z[0] - 30; hi = z[5]; }
            }
            f = (hr - lo).toFloat() / (hi - lo);
            if (f < 0.05) { f = 0.05; }
            if (f > 1.0) { f = 1.0; }
        }
        windowRing(dc, f);
        dc.setColor(BLACK, CLEAR);
        for (var g = 0; g < 20; g++) { mark(dc, wx, wy, g * 18, wr - 8, wr, 2); }
        dc.setColor(WHITE, CLEAR);
        windowValue(dc, 1, FaceData.fmt(hr) as String);
    }

    // 8 segments that fill from the bottom, with the icon of the data beside the lower end
    function drawGauge(dc, left as Boolean, t as Number) as Void {
        if (t == FaceOptions.DATA_NONE) { return; }
        var f = FaceData.fraction(t) as Float?;
        var lit = f == null ? 0 : Math.round((f > 1.0 ? 1.0 : f) * 8).toNumber();
        if (lit == 0 && f != null && f > 0.02) { lit = 1; }
        for (var i = 0; i < 8; i++) {
            var a = left ? 240 - 6 * i : 300 + 6 * i;
            dc.setPenWidth(i < lit ? 6 : 2);
            var r = C - 6;
            if (left) { dc.drawArc(C, C, r, Graphics.ARC_CLOCKWISE, a, a - 4); }
            else { dc.drawArc(C, C, r, Graphics.ARC_COUNTER_CLOCKWISE, a, a + 4); }
        }
        dc.setPenWidth(1);
        icon(dc, t, left ? C - s(29) : C + s(29), s(157));
    }

    // strip of four zones, denser from left to right, with the marker at the value
    function drawStrip(dc, t as Number) as Void {
        if (t == FaceOptions.DATA_NONE) { return; }
        var zw = s(10);
        var x0 = C - 2 * zw;
        var y = s(149);
        for (var i = 0; i < 4; i++) { dc.fillRectangle(x0 + i * zw, y + 3 - i, zw - 2, 2 + i); }
        var f = FaceData.fraction(t) as Float?;
        if (f == null) { return; }
        var x = x0 + ((f > 1.0 ? 1.0 : f) * (4 * zw - 2)).toNumber();
        dc.fillPolygon([[x - 4, y - 6], [x + 4, y - 6], [x, y - 1]]);
    }

    // 12 bars, one per hour, with the icon of the data above
    function drawHistory(dc, t as Number) as Void {
        icon(dc, t, C, s(114));
        var v = t == 0 ? steps12 : hist;
        if (v == null) { dc.fillRectangle(C - 17, s(136), 35, 1); return; }
        bars(dc, v, C - 17, s(137), 2, 1, s(15), false);
    }

    // hourly averages of the last 12 hours
    function slow() as Void {
        hist = null;
        saveSteps();
        var t = histType;
        if (!(Toybox has :SensorHistory)) { return; }
        var opt = {:period => new Time.Duration(12 * 3600), :order => SensorHistory.ORDER_NEWEST_FIRST};
        var it = null;
        if (t == 1 && (SensorHistory has :getHeartRateHistory)) { it = SensorHistory.getHeartRateHistory(opt); }
        else if (t == 2 && (SensorHistory has :getBodyBatteryHistory)) { it = SensorHistory.getBodyBatteryHistory(opt); }
        else if (t == 4 && (SensorHistory has :getStressHistory)) { it = SensorHistory.getStressHistory(opt); }
        else if (t == 5 && (SensorHistory has :getElevationHistory)) { it = SensorHistory.getElevationHistory(opt); }
        if (it == null) { return; }
        var sum = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array<Float>;
        var cnt = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array<Number>;
        var now = Time.now().value();
        var p = it.next();
        for (var g = 0; p != null && g < 600; g++) {
            if (p.data != null) {
                var i = 11 - (now - p.when.value()) / 3600;
                if (i >= 0 && i < 12) { sum[i] += (p.data as Numeric).toFloat(); cnt[i] += 1; }
            }
            p = it.next();
        }
        var lo = 999999;
        var out = new Array<Number>[12];
        for (var i = 0; i < 12; i++) {
            out[i] = cnt[i] > 0 ? (sum[i] / cnt[i]).toNumber() : -1;
            if (out[i] >= 0 && out[i] < lo) { lo = out[i]; }
        }
        if (lo == 999999) { return; }
        lo = t == 1 || t == 5 ? lo - (t == 1 ? 10 : 20) : 0;       // heart rate and altitude: from just below the lowest
        for (var i = 0; i < 12; i++) { out[i] = out[i] < 0 ? 0 : out[i] - lo; }
        hist = out;
    }

    // ---------- Hourly steps (own record, kept in Storage as in the colour version) ----------

    function trackSteps(clock) as Void {
        var key = (Time.now().value() + clock.timeZoneOffset) / 3600;
        var shift = key - stepHour;
        if (shift != 0) {
            for (var i = 0; i < 12; i++) { steps12[i] = (shift > 0 && i + shift < 12) ? steps12[i + shift] : 0; }
        }
        stepHour = key;
        var n = ActivityMonitor.getInfo().steps;
        if (n == null) { return; }
        if (lastSteps >= 0) { steps12[11] += n >= lastSteps ? n - lastSteps : n; }     // the counter restarts at midnight
        lastSteps = n;
    }

    function loadSteps() as Void {
        var b = Application.Storage.getValue("sb");
        var h = Application.Storage.getValue("sh");
        var l = Application.Storage.getValue("ls");
        if (b instanceof Array && b.size() == 12 && h instanceof Number && l instanceof Number) {
            steps12 = b as Array<Number>;
            stepHour = h;
            lastSteps = l;
        }
    }

    function saveSteps() as Void {
        try {
            Application.Storage.setValue("sb", steps12);
            Application.Storage.setValue("sh", stepHour);
            Application.Storage.setValue("ls", lastSteps);
        } catch (e) { }     // storage not available: the record restarts on the next load
    }
}
