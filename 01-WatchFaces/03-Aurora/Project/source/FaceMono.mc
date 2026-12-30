// Shared base of the Instinct versions: 1-bit black and white screen (176x176, 166x166, 163x156) with a round window
// Author: Ivo Barbosa
//
// The screen is designed at 176 px. Grey lines and tracks of the colour versions are drawn with every other pixel,
// never the letters. A person takes the place of the bolt of Body Battery, which reads as the watch battery here.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

(:mono)
class FaceMonoView extends WatchUi.WatchFace {
    const WHITE = Graphics.COLOR_WHITE;
    const BLACK = Graphics.COLOR_BLACK;
    const CLEAR = Graphics.COLOR_TRANSPARENT;
    const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    const RIGHT = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
    const CENTRE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    const X = Graphics.FONT_XTINY;

    var k as Float = 1.0;        // design (176 px) -> device pixels
    var C as Number = 88;        // centre of the main screen
    var wx as Number = 144;      // round window: centre and radius
    var wy as Number = 32;
    var wr as Number = 31;
    var awake as Boolean = true;
    var hourFont as FaceHourFont;
    var por as Boolean = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR;

    // weather and sun, read every 10 minutes
    var lastSlow as Number = -100;
    var temp as String = "--";
    var sky as Number = -1;      // 0 clear, 1 partly cloudy, 2 cloudy, 3 rain, 4 snow, 5 storm; -1 unknown
    var sun as Array = [null, null, null];

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        // the Instinct 2S is wider than high (163x156): the main screen is the 156 px square on the left
        k = dc.getHeight() / 176.0;
        C = dc.getHeight() / 2;
        FaceScale.init(dc);
        if (WatchUi has :getSubscreen) {
            var b = WatchUi.getSubscreen();
            if (b != null) {
                wr = b.width / 2;
                wx = b.x + wr;
                wy = b.y + b.height / 2;
            }
        }
        lastSlow = -100;
    }

    function s(v as Numeric) as Number { return Math.round(v * k).toNumber(); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    // clears the screen and reads the slow data; returns the clock
    function start(dc) as System.ClockTime {
        var clock = System.getClockTime();
        var m = clock.hour * 60 + clock.min;
        if (m < lastSlow || m - lastSlow >= 10) {
            sun = FaceSun.times();
            readWeather();
            slow();
            lastSlow = m;
        }
        dc.setColor(BLACK, BLACK);
        dc.clear();
        dc.setColor(WHITE, CLEAR);
        dc.setPenWidth(1);
        return clock;
    }

    // slow data of each watch face
    function slow() as Void { }

    // ---------- Text ----------

    function text(dc, x as Number, y as Number, t as String, just as Number) as Void { dc.drawText(x, y, X, t, just); }

    // round window: icon above the value
    function windowValue(dc, t as Number, txt as String) as Void {
        icon(dc, t, wx, wy - s(9));
        text(dc, wx, wy + s(6), txt, CENTRE);
    }

    // value of a field that fits in w pixels: without its unit when it is too long, then without decimals or in thousands
    function fit(dc, txt as String, w as Number) as String {
        if (dc.getTextWidthInPixels(txt, X) <= w) { return txt; }
        var n = txt.length();
        while (n > 1 && "km%°".find(txt.substring(n - 1, n) as String) != null) { n -= 1; }
        txt = txt.substring(0, n) as String;
        if (dc.getTextWidthInPixels(txt, X) <= w) { return txt; }
        var dot = txt.find(".");
        if (dot != null) { return txt.substring(0, dot) as String; }
        var v = txt.toNumber();
        if (v == null || v < 1000) { return txt; }
        return v > 9999 ? (v / 1000).format("%d") + "k" : (v / 1000.0).format("%.1f") + "k";
    }

    function value(t as Number) as String { return FaceData.value(t)[0] as String; }

    // "QUA 30 DEZ" or "QUA 30"
    function dateText(month as Boolean) as String {
        var i = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var d = por ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
        var txt = d[(i.day_of_week as Number) - 1] + " " + (i.day as Number).format("%d");
        if (!month) { return txt; }
        var m = por ? ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"]
                    : ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
        return txt + " " + m[(i.month as Number) - 1];
    }

    // icon and value side by side, centred on cx
    function pair(dc, cx as Number, y as Number, t as Number, w as Number) as Void {
        if (t == FaceOptions.DATA_NONE) { return; }
        var v = fit(dc, value(t), w - 17);
        var x = cx - (17 + dc.getTextWidthInPixels(v, X)) / 2;
        icon(dc, t, x + 7, y);
        text(dc, x + 17, y, v, LEFT);
    }

    // icon above the value
    function stack(dc, cx as Number, y as Number, dy as Number, t as Number, w as Number) as Void {
        if (t == FaceOptions.DATA_NONE) { return; }
        icon(dc, t, cx, y);
        text(dc, cx, y + dy, fit(dc, value(t), w), CENTRE);
    }

    // ---------- Lines and arcs ----------

    // point at clock angle deg (0 = 12 o'clock, clockwise) and radius r in device pixels around (x, y)
    function polar(x as Number, y as Number, deg as Numeric, r as Numeric) as Array<Number> {
        var a = Math.toRadians(deg);
        return [Math.round(x + r * Math.sin(a)).toNumber(), Math.round(y - r * Math.cos(a)).toNumber()];
    }

    // radial mark between two radii
    function mark(dc, x as Number, y as Number, deg as Numeric, r1 as Numeric, r2 as Numeric, pen as Number) as Void {
        var a = polar(x, y, deg, r1);
        var b = polar(x, y, deg, r2);
        dc.setPenWidth(pen);
        dc.drawLine(a[0], a[1], b[0], b[1]);
        dc.setPenWidth(1);
    }

    // grey on a black and white screen: every other pixel of the area back to black
    function grey(dc, x as Number, y as Number, w as Number, h as Number) as Void {
        dc.setPenWidth(1);
        dc.setClip(x, y, w, h);
        dc.setColor(BLACK, CLEAR);
        // diagonals on even positions of the screen, so that neighbouring areas match
        var d0 = x - (y + h);
        if (d0 % 2 != 0) { d0 -= 1; }
        for (var d = d0; d < x + w - y; d += 2) { dc.drawLine(y + d - 1, y - 1, y + h + d, y + h); }
        dc.clearClip();
        dc.setColor(WHITE, CLEAR);
    }

    // round window: ring that fills clockwise from the top, the rest in grey
    function windowRing(dc, f as Float?) as Void {
        var span = f == null ? 0 : (360 * f).toNumber();
        dc.setPenWidth(5);
        dc.drawCircle(wx, wy, wr - 4);
        if (span < 360) { grey(dc, wx - wr, wy - wr, 2 * wr + 1, 2 * wr + 1); }
        dc.setPenWidth(5);
        if (span >= 360) { dc.drawCircle(wx, wy, wr - 4); }
        else if (span > 3) { dc.drawArc(wx, wy, wr - 4, Graphics.ARC_CLOCKWISE, 90, FaceData.norm(90 - span)); }
        dc.setPenWidth(1);
    }

    // arc on the edge from Garmin angle a0, span degrees (positive = counter-clockwise), lit up to f, the rest in grey.
    // Call before drawing anything else in that area
    function edgeArc(dc, a0 as Number, span as Number, f as Float?, x as Number, y as Number, w as Number, h as Number) as Void {
        var lit = f == null ? 0 : ((f > 1.0 ? 1.0 : f) * span).toNumber();
        var way = span > 0 ? Graphics.ARC_COUNTER_CLOCKWISE : Graphics.ARC_CLOCKWISE;
        dc.setPenWidth(5);
        dc.drawArc(C, C, C - 3, way, a0, FaceData.norm(a0 + span));
        if (lit != span) { grey(dc, x, y, w, h); }
        dc.setPenWidth(5);
        if (lit.abs() > 1) { dc.drawArc(C, C, C - 3, way, a0, FaceData.norm(a0 + lit)); }
        dc.setPenWidth(1);
    }

    // bars side by side from x, the last one full, the others in grey when dim is true
    function bars(dc, v as Array<Number>, x as Number, yb as Number, bw as Number, gap as Number, h as Number, dim as Boolean) as Void {
        var mx = 1;
        var n = v.size();
        for (var i = 0; i < n; i++) { if (v[i] > mx) { mx = v[i]; } }
        for (var i = 0; i < n; i++) {
            var b = (v[i].toLong() * h / mx).toNumber();
            if (b < 2) { b = 2; }
            dc.fillRectangle(x + i * (bw + gap), yb - b, bw, b);
        }
        if (dim) { grey(dc, x, yb - h, (n - 1) * (bw + gap), h + 1); }
    }

    // ---------- Icons ----------

    function icon(dc, t as Number, x as Number, y as Number) as Void {
        if (t == 0) {              // steps
            dc.fillEllipse(x - 3, y - 2, 2, 4);
            dc.fillEllipse(x + 3, y + 1, 2, 4);
        } else if (t == 2) {       // Body Battery: a person
            dc.fillCircle(x, y - 6, 2);
            dc.fillRoundedRectangle(x - 5, y - 2, 11, 3, 1);
            dc.fillRectangle(x - 2, y - 2, 5, 5);
            dc.fillRectangle(x - 2, y + 3, 2, 4);
            dc.fillRectangle(x + 1, y + 3, 2, 4);
        } else if (t == 3) {       // calories: a flame with a dark core
            dc.fillCircle(x, y + 2, 5);
            dc.fillPolygon([[x - 5, y + 2], [x - 5, y - 4], [x - 2, y - 2], [x + 1, y - 7], [x + 3, y - 3], [x + 5, y + 2]]);
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(x, y + 4, 2);
            dc.fillPolygon([[x - 2, y + 4], [x + 1, y - 1], [x + 2, y + 4]]);
        } else if (t == 5) {       // altitude: mountain
            dc.fillPolygon([[x - 7, y + 6], [x - 2, y - 6], [x + 1, y - 1], [x + 3, y - 4], [x + 7, y + 6]]);
        } else if (t == 6) {       // battery
            dc.setPenWidth(2);
            dc.drawRectangle(x - 7, y - 4, 13, 9);
            dc.setPenWidth(1);
            dc.fillRectangle(x + 6, y - 2, 2, 5);
            dc.fillRectangle(x - 4, y - 1, 5, 3);
        } else if (t == 7) {       // floors: stairs
            for (var i = 0; i < 3; i++) { dc.fillRectangle(x - 6 + 4 * i, y + 2 - 4 * i, 4, 4 * i + 4); }
        } else if (t == 9) {       // distance: a smaller pin
            dc.fillCircle(x, y - 3, 4);
            dc.fillPolygon([[x - 4, y - 2], [x + 5, y - 2], [x, y + 6]]);
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(x, y - 3, 1);
        } else if (t == 10) {      // notifications: bell
            dc.fillCircle(x, y - 2, 4);
            dc.fillRectangle(x - 4, y - 2, 9, 4);
            dc.fillRectangle(x - 6, y + 2, 13, 2);
            dc.fillRectangle(x - 1, y + 5, 3, 2);
        } else {
            FaceData.drawIconK(dc, t, x, y - 1, t == 1 ? 0.86 : 0.8);      // the widest ones smaller: clear of arcs, lines and values
        }
        dc.setColor(WHITE, CLEAR);
    }

    function alarmIcon(dc, x as Number, y as Number) as Void {
        dc.setPenWidth(2);
        dc.drawCircle(x, y, 5);
        dc.setPenWidth(1);
        dc.drawLine(x, y - 3, x, y);
        dc.drawLine(x, y, x + 3, y);
        dc.fillCircle(x - 5, y - 6, 2);
        dc.fillCircle(x + 5, y - 6, 2);
    }

    function bluetoothIcon(dc, x as Number, y as Number) as Void {
        dc.drawLine(x, y - 7, x, y + 7);
        dc.drawLine(x, y - 7, x + 4, y - 3);
        dc.drawLine(x + 4, y - 3, x - 4, y + 4);
        dc.drawLine(x, y + 6, x + 4, y + 3);
        dc.drawLine(x + 4, y + 3, x - 4, y - 4);
    }

    // half sun over the horizon with an arrow up (sunrise) or down (sunset)
    function sunIcon(dc, x as Number, y as Number, up as Boolean) as Void {
        for (var i = 0; i < 3; i++) {
            dc.fillRectangle(x - 1 - i, y + i, 3 + 2 * i, 1);
            var a = up ? i : 2 - i;
            dc.fillRectangle(x - a, y - 6 + i, 1 + 2 * a, 1);
        }
        dc.fillRectangle(x - 5, y + 4, 11, 2);
    }

    function weatherIcon(dc, x as Number, y as Number) as Void {
        if (sky == 0 || sky == 1) {
            var sx = sky == 0 ? x : x + 4;
            var sy = sky == 0 ? y : y - 4;
            dc.fillCircle(sx, sy, 4);
            for (var i = 0; i < 8; i++) { mark(dc, sx, sy, i * 45, 6, 8, 1); }
            if (sky == 0) { return; }
        }
        // unknown weather: a plain cloud, beside the --
        var cy = sky < 3 ? y : y - 3;
        dc.setColor(BLACK, CLEAR);
        dc.fillCircle(x - 5, cy + 2, 5);
        dc.fillCircle(x + 1, cy, 7);
        dc.fillCircle(x + 6, cy + 3, 5);
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(x - 5, cy + 3, 3);
        dc.fillCircle(x + 1, cy + 1, 5);
        dc.fillCircle(x + 6, cy + 3, 3);
        dc.fillRectangle(x - 5, cy + 3, 12, 4);
        for (var i = -1; i <= 1; i++) {
            if (sky == 3) { dc.drawLine(x + 1 + i * 5, cy + 8, x - 1 + i * 5, cy + 12); }
            if (sky == 4) { dc.fillRectangle(x + i * 5, cy + 9 + (i == 0 ? 2 : 0), 2, 2); }
        }
        if (sky == 5) { dc.fillPolygon([[x + 2, cy + 7], [x - 3, cy + 11], [x, cy + 11], [x - 1, cy + 15], [x + 4, cy + 10], [x + 1, cy + 10]]); }
    }

    // ---------- Slow data ----------

    // next sunrise or sunset: [text, true = sunrise, minutes left], or null when the watch does not give it (Instinct 2)
    function nextSun() as Array? {
        var now = Time.now().value();
        for (var i = 0; i < 3; i++) {
            var m = sun[i] as Time.Moment?;
            if (m != null && m.value() > now) { return [momentText(m), i != 1, (m.value() - now) / 60]; }
        }
        return null;
    }

    function momentText(m as Time.Moment) as String {
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        var h = i.hour as Number;
        if (!System.getDeviceSettings().is24Hour) { h = h % 12 == 0 ? 12 : h % 12; }
        return h.format("%02d") + ":" + (i.min as Number).format("%02d");
    }

    function minuteOfDay(m as Time.Moment?) as Number {
        if (m == null) { return -1; }
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        return (i.hour as Number) * 60 + (i.min as Number);
    }

    function readWeather() as Void {
        temp = "--";
        sky = -1;
        var cc = (Toybox has :Weather) ? Weather.getCurrentConditions() : null;
        if (cc == null) { return; }
        if (cc.temperature != null) {
            var t = (cc.temperature as Numeric).toFloat();
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) { t = t * 9 / 5 + 32; }
            temp = Math.round(t).toNumber().format("%d") + "°";
        }
        var c = cc.condition as Number?;
        if (c == null) { return; }
        sky = 2;
        if (c == 0 || c == 23 || c == 40) { sky = 0; }
        else if (c == 1 || c == 22 || c == 52) { sky = 1; }
        else if (c == 3 || c == 11 || (c >= 13 && c <= 15) || (c >= 24 && c <= 27) || c == 31 || c == 45) { sky = 3; }
        else if (c == 4 || c == 7 || c == 10 || (c >= 16 && c <= 19) || c == 21 || c == 34 || c == 43 || c == 44 || (c >= 46 && c <= 51)) { sky = 4; }
        else if (c == 6 || c == 12 || c == 28 || c == 32 || c == 36 || c == 41 || c == 42) { sky = 5; }
    }
}
