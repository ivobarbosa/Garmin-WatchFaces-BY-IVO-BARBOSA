// Aurora for the Instinct watches (black and white, see FaceMono.mc)
// Author: Ivo Barbosa
//
// Same layout as the colour version: date over a line, hours above the minutes on the left, data column on the right and
// the footer under a line. The first row of the column is the round window, with its bar as a ring; the icons take the
// place of the names, which do not fit at a readable size. Footer: solar | temperature, and the next sunrise or sunset below
// (calories where the watch does not give the sun).
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:mono)
class AuroraView extends FaceMonoView {
    const HR_BARS = 16;          // last hour of heart rate
    var hrBins as Array<Number?> = [] as Array<Number?>;
    var lastHrMin as Number = -1;

    function initialize() { FaceMonoView.initialize(); }

    function onUpdate(dc) {
        var clock = start(dc);

        // first row: the window
        var t = FaceOptions.get(FaceConfig.DADO1) as Number;
        if (t != FaceOptions.DATA_NONE) {
            windowRing(dc, FaceData.fraction(t) as Float?);
            windowValue(dc, t, fit(dc, value(t), 2 * wr - (k < 1.0 ? 22 : 18)));
        }

        // date over a line
        drawDate(dc, s(k < 1.0 ? 61 : 58), s(34));
        dc.fillRectangle(s(14), s(45), s(88), 1);

        // time: hours above the minutes, seconds beside them
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        dc.drawText(s(65), s(69), f, FaceHourFont.hourText(clock), RIGHT);
        dc.drawText(s(65), s(112), f, clock.min.format("%02d"), RIGHT);
        if (awake) { text(dc, s(66) - (k < 1.0 ? 1 : 0), s(127), clock.sec.format("%02d"), LEFT); }
        dc.fillRectangle(s(80), s(76), 1, s(42));

        // data column: icon, value and bar
        for (var p = 1; p < 4; p++) {
            t = FaceOptions.get(FaceConfig.DADO1 + p) as Number;
            // the third row was the battery before there was a fourth one
            if (p == 2 && t == 6 && FaceOptions.get(FaceConfig.DADO4) == 6) { t = 2; }
            if (t == FaceOptions.DATA_NONE) { continue; }
            var y = s(82 + (p - 1) * 21);
            var dx = p == 3 && k < 1.0 ? 1 : 0;      // clear of the seconds on the small screens
            var x = s(105) + dx;
            var w = s(p == 3 ? 51 : 56);
            icon(dc, t, s(94) + dx, y);
            text(dc, x, y, fit(dc, value(t), w), LEFT);
            var v = FaceData.fraction(t) as Float?;
            if (t == 1) { drawHeartBars(dc, x, y + s(13), w, clock.min); }
            else if (v != null) {
                var lit = (w * (v > 1.0 ? 1.0 : v)).toNumber();
                dc.fillRectangle(x, y + s(10), w, 2);
                grey(dc, x + lit, y + s(10), w - lit, 2);
            }
        }

        // footer
        dc.fillRectangle(s(22), s(138), s(132), 1);
        dc.fillRectangle(C, s(143), 1, s(12));
        var solar = value(11);
        if (solar.equals("--") && nextSun() != null) { pair(dc, C - s(k < 1.0 ? 30 : 27), s(149), 3, s(50)); }        // Instinct E: no solar charging
        else { pair(dc, C - s(k < 1.0 ? 30 : 27), s(149), 11, s(50)); }
        dc.fillRectangle(C + s(12), s(143), 3, s(9));
        dc.fillCircle(C + s(13), s(153), 3);
        text(dc, C + s(20), s(149), temp, LEFT);
        var next = nextSun();
        if (next != null) {
            sunIcon(dc, C - s(17), s(166), next[1] as Boolean);
            text(dc, C - s(8), s(166), next[0] as String, LEFT);
        } else { pair(dc, k < 1.0 ? C + s(14) : C, s(166), 3, s(56)); }
    }

    // the whole date, with narrow spaces to fit beside the window
    function drawDate(dc, cx as Number, y as Number) as Void {
        var txt = dateText(true);
        var a = txt.find(" ") as Number;
        var rest = txt.substring(a + 1, txt.length()) as String;
        var b = rest.find(" ") as Number;
        var p = [txt.substring(0, a) as String, rest.substring(0, b) as String, rest.substring(b + 1, rest.length()) as String];
        var x = cx - 4;
        for (var i = 0; i < 3; i++) { x -= dc.getTextWidthInPixels(p[i], X) / 2; }
        for (var i = 0; i < 3; i++) {
            text(dc, x, y, p[i], LEFT);
            x += dc.getTextWidthInPixels(p[i], X) + 4;
        }
    }

    // heart rate of the last hour as thin bars over a line
    function drawHeartBars(dc, x as Number, yb as Number, w as Number, now as Number) as Void {
        if (now != lastHrMin) { updateHr(); lastHrMin = now; }
        dc.fillRectangle(x, yb, w, 1);
        if (hrBins.size() == 0) { return; }
        var lo = 999;
        var hi = 0;
        for (var i = 0; i < HR_BARS; i++) {
            var b = hrBins[i];
            if (b != null) { if (b < lo) { lo = b; } if (b > hi) { hi = b; } }
        }
        for (var i = 0; i < HR_BARS; i++) {
            var b = hrBins[i];
            if (b == null) { continue; }
            var h = hi > lo ? 1 + 3 * (b - lo) / (hi - lo) : 2;
            dc.fillRectangle(x + i * w / HR_BARS, yb - h, 2, h);
        }
    }

    // highest heart rate of each slot of the last hour (oldest first)
    function updateHr() {
        hrBins = new Array<Number?>[HR_BARS];
        if (!(ActivityMonitor has :getHeartRateHistory)) { return; }
        var it = ActivityMonitor.getHeartRateHistory(new Time.Duration(3600), true);
        var now = Time.now().value();
        var smp = it.next();
        while (smp != null) {
            var hr = smp.heartRate;
            if (hr != null && hr != ActivityMonitor.INVALID_HR_SAMPLE && smp.when != null) {
                var age = now - (smp.when as Time.Moment).value();
                if (age >= 0 && age < 3600) {
                    var i = HR_BARS - 1 - age * HR_BARS / 3600;
                    var cur = hrBins[i];
                    if (cur == null || hr > cur) { hrBins[i] = hr; }
                }
            }
            smp = it.next();
        }
    }
}
