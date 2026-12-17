// Aurora - customisable watch face for the fēnix 7 Pro (47 mm, 260x260 MIP)
// Author: Ivo Barbosa
//
// The background (unlit ticks, vertical line, sun) is a pre-drawn image (gen.py).
// Drawn here: lit ring, date, time (menu font/colours), 3 data rows with bars and the solar value.
// Customisation: see settings.txt (defaults = original look: steps, heart rate, battery; ring = step goal).
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class AuroraView extends WatchUi.WatchFace {

    var hourFont;
    var awake = true;

    var C = 130;          // screen centre (device pixels)
    const COL_VALUE = 0xFFFFFF;
    const COL_SUN   = 0xFFFF00;

    // data rows (260 px design): y of icon/value; bar below (y + 11), from C+10 to C+92
    const ROWS = [86, 116, 146];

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
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        // divider line and sun icon (fixed)
        dc.setColor(0x005555, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C + s(2), C - s(60), 1, s(130));
        FaceData.drawIcon(dc, 11, C - s(24), s(224));

        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);
        var right = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

        // ---- Lit ring ----
        var pct = FaceData.fraction(FaceOptions.arcData(FaceConfig.ANEL));
        drawTicks(dc, pct != null ? pct : 0.0, colA);

        // ---- Date ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(52), Graphics.FONT_TINY,
            days[info.day_of_week - 1] + " " + info.day.format("%d") + " " + months[info.month - 1],
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // ---- Time: hours above minutes, right-aligned at C-12 ----
        var clock = System.getClockTime();
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        dc.setColor(colH, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(12), C - s(30), f, FaceHourFont.hourText(clock), right);
        dc.setColor(colM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(12), C + s(42), f, clock.min.format("%02d"), right);
        if (awake) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C - s(6), C + s(68), Graphics.FONT_XTINY, clock.sec.format("%02d"),
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        // ---- Data rows (icon, right-aligned value, bar) ----
        for (var p = 0; p < 3; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            var y = s(ROWS[p]);
            var v = FaceData.value(t);
            FaceData.drawIcon(dc, t, C + s(16), y);
            dc.setColor(COL_VALUE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C + s(92), y, Graphics.FONT_TINY, t == 0 ? formatSteps(v[0].toNumber()) : v[0], right);
            FaceData.drawBar(dc, C + s(10), y + s(11), s(82), v[1], FaceData.DATA_COLORS[t]);
        }

        // ---- Solar (fixed) ----
        var stats = System.getSystemStats();
        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        dc.setColor(COL_SUN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(12), s(224), Graphics.FONT_XTINY, (solar != null && solar >= 0) ? solar.format("%d") + "%" : "--",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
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
        if (n >= 10000) { return (n / 1000).format("%d") + "k"; }
        return n.format("%d");
    }
}
