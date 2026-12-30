// Brasa for the Instinct watches (black and white, see FaceMono.mc)
// Author: Ivo Barbosa
//
// Same layout as the colour version: week, slanted capsule with the date, time, slanted frame with two rows of three
// data, and battery, calories and solar below. The ring of marks moves to the round window, with its percentage,
// and the capsule goes above the week, where there is room for it.
// The icons take the place of the names, which do not fit at a readable size.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

(:mono)
class BrasaView extends FaceMonoView {
    const MARKS = 32;            // marks of the ring in the window

    function initialize() { FaceMonoView.initialize(); }

    // the letters sit a little low in their box: up by one pixel, level with the icons
    function text(dc, x as Number, y as Number, t as String, just as Number) as Void { FaceMonoView.text(dc, x, y - 1, t, just); }

    // the flame one pixel higher, clear of the value under it
    function icon(dc, t as Number, x as Number, y as Number) as Void { FaceMonoView.icon(dc, t, x, t == 3 ? y - 1 : y); }

    // middle of the capsule, of the week and of the time, top of the frame, middle of the line below, for each screen.
    // The letters have the same size on the three screens, so the smaller ones only lose the empty space; on the
    // Instinct 2S there is no room for the week, and the capsule has the day of the week too
    function rows() as Array<Number> {
        if (C == 78) { return [12, 0, 42, 64, 140]; }          // Instinct 2S
        if (C == 83) { return [10, 27, 54, 75, 150]; }         // Instinct E 40 mm
        return [12, 29, 58, 80, 156];
    }

    function onUpdate(dc) {
        var clock = start(dc);
        var r = rows();

        drawRing(dc);
        drawCapsule(dc, s(68), r[0], r[1] == 0);
        if (r[1] > 0) { drawWeek(dc, s(58), r[1]); }

        // time, seconds beside the bottom of the minutes
        var end = hourFont.drawTime(dc, s(54), r[2], FaceOptions.get(FaceConfig.LETRAHORA),
            FaceHourFont.hourText(clock), clock.min.format("%02d"), WHITE, WHITE, WHITE) as Number;
        if (awake) { text(dc, end + 3, r[3] - 9, clock.sec.format("%02d"), LEFT); }

        // slanted frame, two rows of three
        var y0 = r[3];
        var y1 = y0 + 66;
        var ym = y0 + 33;
        var fw = s(74);
        dc.setPenWidth(2);
        para(dc, C - fw, y0, C + fw, y1, 5);
        dc.setPenWidth(1);
        dc.fillRectangle(C - fw + 7, ym, 2 * fw - 13, 1);
        for (var d = -1; d <= 1; d += 2) {
            var x = C + d * s(23);
            dc.drawLine(x + 3, y0 + 5, x + 1, ym - 4);
            dc.drawLine(x, ym + 5, x - 2, y1 - 5);
        }
        for (var p = 0; p < 6; p++) {
            var row = p / 3;
            var cx = C + (p % 3 - 1) * s(47) + (row == 0 ? 1 : -2);
            var y = (row == 0 ? y0 : ym) + 10;
            var w = s(43) - (p % 3 == 1 ? 5 : 2);
            if (p < 5) { stack(dc, cx, y, 14, FaceOptions.get(FaceConfig.DADO1 + p) as Number, w); }
            else {
                var next = nextSun();
                if (next == null) { stack(dc, cx, y, 14, 9, w); }        // no sunrise or sunset on this watch: distance
                else {
                    sunIcon(dc, cx, y, next[1] as Boolean);
                    text(dc, cx, y + 14, next[0] as String, CENTRE);
                }
            }
        }

        lastLine(dc, r[4]);
    }

    // battery, calories and solar (temperature on the Instinct E, without solar charging) centred on one line,
    // without % when they would be too wide
    function lastLine(dc, y as Number) as Void {
        var solar = value(11);
        var v = [value(6), fit(dc, value(3), s(34)), solar.equals("--") ? temp : solar] as Array<String>;
        var last = solar.equals("--") ? 12 : 16;       // the thermometer is narrower
        var n = 3;
        var gap = 6;
        var w = 0;
        // the Instinct 3 is round and shows less at the bottom: without %, closer together, then without the solar
        var room = C == 88 ? 124 : s(150);
        for (var step = 0; step < 4; step++) {
            for (var i = 0; step == 1 && i < 3; i += 2) {
                var l = v[i].length() - 1;
                if (l > 0 && v[i].substring(l, l + 1).equals("%")) { v[i] = v[i].substring(0, l) as String; }
            }
            if (step == 2) { gap = 3; }
            if (step == 3) { gap = 8; n = 2; }
            w = 32 + (n == 3 ? last : 0) + (n - 1) * gap;
            for (var i = 0; i < n; i++) { w += dc.getTextWidthInPixels(v[i], X); }
            if (w <= room) { break; }
        }
        var x = C - w / 2;
        for (var i = 0; i < n; i++) {
            if (i == 2 && solar.equals("--")) {         // thermometer
                dc.fillRectangle(x + 4, y - 6, 3, 9);
                dc.fillCircle(x + 5, y + 4, 3);
            }
            else { icon(dc, [6, 3, 11][i], x + 7, y); }
            var iw = i == 2 ? last : 16;
            text(dc, x + iw, y, v[i], LEFT);
            x += iw + gap + dc.getTextWidthInPixels(v[i], X);
        }
    }

    // round window: the ring of marks, thick up to the chosen data, with its icon and percentage
    function drawRing(dc) as Void {
        var t = FaceOptions.arcData(FaceConfig.ANEL) as Number;
        var f = FaceData.fraction(t) as Float?;
        var part = f == null ? 0.0 : (f > 1.0 ? 1.0 : f);
        var lit = (part * MARKS + 0.5).toNumber();
        for (var i = 0; i < MARKS; i++) {
            if (i < lit) { mark(dc, wx, wy, i * 360.0 / MARKS, wr - 6, wr - 1, C == 88 ? 3 : 2); }
            else { mark(dc, wx, wy, i * 360.0 / MARKS, wr - 3, wr - 1, 1); }
        }
        if (t == FaceOptions.DATA_NONE || f == null) { return; }
        windowValue(dc, t, fit(dc, (f * 100).toNumber().format("%d") + "%", 2 * wr - 24));
    }

    // initials of the days, today underlined
    function drawWeek(dc, cx as Number, y as Number) as Void {
        var d = por ? ["D", "S", "T", "Q", "Q", "S", "S"] : ["S", "M", "T", "W", "T", "F", "S"];
        var today = (Gregorian.info(Time.now(), Time.FORMAT_SHORT).day_of_week as Number) - 1;
        var gap = 2;
        var w = 6 * gap;
        for (var i = 0; i < 7; i++) { w += dc.getTextWidthInPixels(d[i], X); }
        var x = cx - w / 2;
        for (var i = 0; i < 7; i++) {
            var n = dc.getTextWidthInPixels(d[i], X);
            text(dc, x, y, d[i], LEFT);
            if (i == today) { dc.fillRectangle(x, y + 9, n, 2); }
            x += n + gap;
        }
    }

    // slanted capsule: day and month (the day of the week is underlined below), or the whole date when there is no week
    function drawCapsule(dc, cx as Number, y as Number, whole as Boolean) as Void {
        var p = parts(dateText(true));
        if (!whole) { p = p.slice(1, null) as Array<String>; }
        var w = 4 * (p.size() - 1);
        for (var i = 0; i < p.size(); i++) { w += dc.getTextWidthInPixels(p[i], X); }
        var x = cx - w / 2;
        for (var i = 0; i < p.size(); i++) {
            text(dc, x, y - 1, p[i], LEFT);
            x += dc.getTextWidthInPixels(p[i], X) + 4;
        }
        var hw = w / 2 + (whole ? 6 : 9);
        dc.setPenWidth(2);
        para(dc, cx - hw, y - 9, cx + hw, y + 9, 4);
        dc.setPenWidth(1);
    }

    function parts(txt as String) as Array<String> {
        var a = txt.find(" ") as Number;
        var rest = txt.substring(a + 1, txt.length()) as String;
        var b = rest.find(" ") as Number;
        return [txt.substring(0, a) as String, rest.substring(0, b) as String, rest.substring(b + 1, rest.length()) as String];
    }

    // parallelogram slanted to the right
    function para(dc, x0 as Number, y0 as Number, x1 as Number, y1 as Number, sk as Number) as Void {
        dc.drawLine(x0 + sk, y0, x1, y0);
        dc.drawLine(x1, y0, x1 - sk, y1);
        dc.drawLine(x1 - sk, y1, x0, y1);
        dc.drawLine(x0, y1, x0 + sk, y0);
    }
}
