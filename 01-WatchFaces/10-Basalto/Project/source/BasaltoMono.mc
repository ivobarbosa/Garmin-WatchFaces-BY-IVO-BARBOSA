// Basalto for the Instinct watches (black and white, see FaceMono.mc)
// Author: Ivo Barbosa
//
// Same layout as the colour version: hexagon with the hours above the minutes and six sectors around it. The upper right
// sector is the round window, with its level as a ring; the other three keep the arc on the edge.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:mono)
class BasaltoView extends FaceMonoView {
    const BARS = 16;             // heart rate of the last 4 hours, 15 minutes each
    var hr as Array<Number>? = null;
    var altLow as Float? = null;
    var altHigh as Float? = null;
    var font as BasaltoHourFont;

    function initialize() {
        FaceMonoView.initialize();
        font = new BasaltoHourFont();
    }

    function onUpdate(dc) {
        var clock = start(dc);
        var cy = C + s(4);

        // arcs on the edge first: the grey part clears every other pixel around it
        field(dc, FaceConfig.DADOCIMAESQ, s(33), s(52), 132, 40);
        field(dc, FaceConfig.DADOBAIXOESQ, s(36), s(107), 186, 40);
        field(dc, FaceConfig.DADOBAIXODIR, 2 * C - s(36), s(107), 354, -40);

        // upper right sector: the window
        var t = FaceOptions.get(FaceConfig.DADOCIMADIR) as Number;
        if (t != FaceOptions.DATA_NONE) {
            windowRing(dc, level(t));
            windowValue(dc, t, fit(dc, value(t), 2 * wr - 18));
        }

        // hexagon and the lines to the edge
        var r = s(43);
        var px = 0;
        var py = 0;
        for (var i = 0; i <= 6; i++) {
            var p = polar(C, cy, 90 + i * 60, r);
            if (i > 0) {
                if (i != 5) {        // the window takes the place of the upper right line
                    mark(dc, C, cy, 90 + i * 60, r, s(i == 3 || i == 6 ? 84 : (i == 4 ? 51 : 78)), 1);
                }
                dc.setPenWidth(2);
                dc.drawLine(px, py, p[0], p[1]);
                dc.setPenWidth(1);
            }
            px = p[0];
            py = p[1];
        }
        var f = font.get(dc, BasaltoOptions.font(), s(50));
        dc.drawText(C, cy - s(17), f, FaceHourFont.hourText(clock), CENTRE);
        dc.drawText(C, cy + s(16), f, clock.min.format("%02d"), CENTRE);

        // top: weather and date
        weatherIcon(dc, s(58), s(19));
        text(dc, s(71), s(19), temp, LEFT);
        text(dc, s(74), s(36), dateText(false), CENTRE);

        // bottom: heart rate and the next sunrise or sunset (calories where the watch gives none)
        var v = hr;
        var n = k < 1.0 ? 14 : BARS;        // the smaller screens show the last 3.5 hours
        if (v != null) { bars(dc, v.slice(BARS - n, null) as Array<Number>, C - n * 3 / 2, s(147), 2, 1, s(15), false); }
        else { dc.fillRectangle(C - n * 3 / 2, s(146), 3 * n, 1); }
        var next = nextSun();
        if (next != null) {
            sunIcon(dc, C - s(17), s(159), next[1] as Boolean);
            text(dc, C - s(9), s(159), next[0] as String, LEFT);
        } else { pair(dc, C, s(159), 3, s(60)); }
    }

    // icon above the value, and the arc of its level on the edge
    function field(dc, opt as Number, x as Number, y as Number, a0 as Number, span as Number) as Void {
        var t = FaceOptions.get(opt) as Number;
        if (t == FaceOptions.DATA_NONE) { return; }
        edgeArc(dc, a0, span, level(t), x < C ? 0 : 2 * C - s(26), y - s(27), s(26), s(70));
        stack(dc, x, y, s(15), t, s(37));
    }

    // level 0..1: goal or percentage; heart rate 40 to 190 bpm; altitude within the last 4 hours
    function level(t as Number) as Float? {
        if (t == 1) {
            var h = FaceData.heartRate() as Number?;
            return h != null ? (h - 40) / 150.0 : null;
        }
        if (t == 5) {
            var a = FaceData.altitude() as Number?;
            var lo = altLow;
            var hi = altHigh;
            if (a == null || lo == null || hi == null || hi - lo < 5.0) { return null; }
            var f = (a - lo) / (hi - lo);
            return f < 0.0 ? 0.0 : f;
        }
        return FaceData.fraction(t) as Float?;
    }

    function slow() as Void {
        hr = null;
        altLow = null;
        altHigh = null;
        if (!(Toybox has :SensorHistory)) { return; }
        if (SensorHistory has :getElevationHistory) {
            var e = SensorHistory.getElevationHistory({:period => new Time.Duration(4 * 3600)});
            var lo = e.getMin();
            var hi = e.getMax();
            if (lo != null && hi != null) { altLow = lo.toFloat(); altHigh = hi.toFloat(); }
        }
        if (!(SensorHistory has :getHeartRateHistory)) { return; }
        var it = SensorHistory.getHeartRateHistory({:period => new Time.Duration(4 * 3600), :order => SensorHistory.ORDER_NEWEST_FIRST});
        var out = new Array<Number>[BARS];
        for (var i = 0; i < BARS; i++) { out[i] = 0; }
        var now = Time.now().value();
        var lo = 300;
        var p = it.next();
        for (var g = 0; p != null && g < 400; g++) {        // highest of each bar
            var d = p.data as Number?;
            var i = BARS - 1 - (now - p.when.value()) / 900;
            if (d != null && d > 0 && d < 250 && i >= 0 && i < BARS) {
                if (d > out[i]) { out[i] = d; }
                if (d < lo) { lo = d; }
            }
            p = it.next();
        }
        if (lo == 300) { return; }
        for (var i = 0; i < BARS; i++) { out[i] = out[i] == 0 ? 0 : out[i] - lo + 10; }
        hr = out;
    }
}
