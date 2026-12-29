// Subida - climbing data field: metres and minutes to the summit, VAM, grade and the last 2 km profile
// Author: Ivo Barbosa
//
// The summit is the altitude typed in the phone app, or the total D+ of the race (then it shows the D+ still to climb).
// Without either it shows the grade, VAM and profile only.
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

class SubidaView extends WatchUi.DataField {

    const VAM_SPAN = 60;        // seconds used for the VAM
    const GRADE_DIST = 100.0;   // metres used for the grade
    const PROF_STEP = 50.0;     // one profile point every 50 m
    const PROF_N = 40;          // 40 points = 2 km

    // settings
    var summit as Float = 0.0;
    var totalUp as Float = 0.0;

    // state
    var alt as Float? = null;
    var up as Float = 0.0;
    var altStart as Float? = null;
    var altBuf as Array<Float?> = new Array<Float?>[60];   // one altitude per second (ring)
    var altIdx as Number = 0;
    var altCount as Number = 0;
    var gDist as Array<Float> = [] as Array<Float>;        // samples every 10 m for the grade
    var gAlt as Array<Float> = [] as Array<Float>;
    var prof as Array<Float> = [] as Array<Float>;         // profile altitudes
    var profDist as Float = -1000.0;

    var vam as Float? = null;     // m/h
    var grade as Float? = null;   // %
    var size as Number = 2;

    function initialize() {
        DataField.initialize();
        readSettings();
    }

    function readSettings() as Void {
        summit = DF.num("AltitudeCume", 0.0);
        totalUp = DF.num("DesnivelM", 0.0);
    }

    function onLayout(dc as Graphics.Dc) as Void {
        size = DF.sizeOf(dc.getWidth(), dc.getHeight());
    }

    function onTimerReset() as Void {
        altStart = null; prof = [] as Array<Float>; profDist = -1000.0;
        gDist = [] as Array<Float>; gAlt = [] as Array<Float>;
    }

    function compute(info as Activity.Info) as Void {
        alt = info.altitude;
        up = (info.totalAscent != null) ? (info.totalAscent as Number).toFloat() : 0.0;
        if (alt == null) { return; }
        var a = alt as Float;
        var running = (info.timerTime != null && (info.timerTime as Number) > 0);
        // a jump of more than 30 m in one second is the watch calibrating the altitude, not climbing: start again
        if (altCount > 0) {
            var prev = altBuf[(altIdx - 1 + VAM_SPAN) % VAM_SPAN];
            if (prev != null && (a - (prev as Float)).abs() > 30.0) {
                altCount = 0; vam = null; grade = null;
                onTimerReset();
            }
        }
        if (running && altStart == null) { altStart = a; }

        // VAM: altitude change over the last minute
        altBuf[altIdx] = a;
        altIdx = (altIdx + 1) % VAM_SPAN;
        if (altCount < VAM_SPAN) { altCount++; }
        if (altCount >= 20) {
            var old = altBuf[(altIdx - altCount + VAM_SPAN) % VAM_SPAN];
            if (old != null) {
                var v = (a - (old as Float)) * 3600.0 / (altCount - 1);
                vam = (vam == null) ? v : (vam as Float) * 0.7 + v * 0.3;
            }
        }

        // grade and profile need distance
        if (info.elapsedDistance == null) { return; }
        var d = info.elapsedDistance as Float;
        var n = gDist.size();
        if (n == 0 || d - gDist[n - 1] >= 10.0) {
            gDist.add(d); gAlt.add(a);
            if (gDist.size() > 15) { gDist = gDist.slice(1, null); gAlt = gAlt.slice(1, null); }
            n = gDist.size();
            // oldest sample at least 100 m back (or the oldest one if 30 m or more)
            var k = 0;
            for (var i = n - 1; i >= 0; i--) { if (d - gDist[i] >= GRADE_DIST) { k = i; break; } }
            var dd = d - gDist[k];
            grade = (dd >= 30.0) ? (a - gAlt[k]) * 100.0 / dd : null;
        }
        if (running && d - profDist >= PROF_STEP) {
            profDist = d;
            prof.add(a);
            if (prof.size() > PROF_N) { prof = prof.slice(1, null); }
        }
    }

    // metres still to climb, or null without a summit
    function left() as Float? {
        if (summit > 0.0 && alt != null) { return summit - (alt as Float); }
        if (totalUp > 0.0) { return totalUp - up; }
        return null;
    }
    // climb progress 0..1
    function progress() as Float {
        if (summit > 0.0 && alt != null && altStart != null && summit > (altStart as Float)) {
            return ((alt as Float) - (altStart as Float)) / (summit - (altStart as Float));
        }
        if (totalUp > 0.0) { return up / totalUp; }
        return 0.0;
    }
    // seconds to the summit at the current VAM, or -1
    function eta() as Number {
        var l = left();
        if (l == null || (l as Float) <= 0.0 || vam == null || (vam as Float) < 60.0) { return -1; }
        return ((l as Float) * 3600.0 / (vam as Float)).toNumber();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var bg = getBackgroundColor();
        DF.setBackground(bg);
        dc.setColor(bg, bg);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var x = w / 2;
        var l = left();
        var gTxt = (grade != null) ? Math.round(grade as Float).toNumber().toString() : "--";
        var vTxt = (vam != null) ? Math.round(vam as Float).toNumber().toString() : "--";

        if (size < 2) {
            // half screen or smaller: the name and one number, as big as the watch's own fields
            var c = half();
            DF.nameNumber(dc, size, getObscurityFlags(), c[0] as String, c[1] as Number, c[2] as String, c[3] as String, DF.fg(), 1, DF.orange());
            return;
        }

        // whole screen (260 px design scaled to this field)
        DF.footer(dc, "SUBIDA", 1, DF.orange());
        if (l != null) {
            // the metres to climb, then VAM and the time to the summit in two columns
            DF.ring(dc, progress(), DF.orange(), DF.s(10, h));
            var done = (l as Float) <= 0.0;
            DF.text(dc, x, DF.s(58, h), Graphics.FONT_SMALL, done ? DF.t("NO CUME!", "SUMMIT!") : DF.t("FALTA SUBIR", "TO CLIMB"), done ? DF.green() : DF.fg());
            DF.numUnit(dc, x, DF.s(106, h), Graphics.FONT_NUMBER_THAI_HOT, done ? "0" : Math.round(l as Float).toNumber().toString(),
                       Graphics.FONT_SMALL, "m", DF.fg(), DF.fg());
            dc.setColor(DF.track(), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 1, DF.s(146, h), 2, DF.s(56, h));
            var e = eta();
            var en = "--";
            var eu = "";
            if (e >= 0 && e < 3600) { en = ((e + 59) / 60).toString(); eu = "min"; }
            else if (e >= 3600) { en = DF.durTxt(e); }
            column(dc, x - DF.s(54, h), DF.s(156, h), DF.s(187, h), "VAM", vTxt, "", DF.fg());
            column(dc, x + DF.s(54, h), DF.s(156, h), DF.s(187, h), DF.t("CUME", "PEAK"), en, eu, DF.orange());
        } else {
            // no summit set: the grade, the VAM and the profile of the last 2 km
            DF.text(dc, x, DF.s(46, h), Graphics.FONT_SMALL, DF.t("INCLINAÇÃO", "GRADE"), DF.fg());
            DF.numUnit(dc, x, DF.s(96, h), Graphics.FONT_NUMBER_THAI_HOT, gTxt, Graphics.FONT_SMALL, "%", DF.fg(), DF.fg());
            DF.text(dc, x, DF.s(142, h), (h >= 250) ? Graphics.FONT_MEDIUM : Graphics.FONT_SMALL, "VAM " + vTxt + " m/h", DF.orange());
            profile(dc, x - DF.s(85, h), DF.s(162, h), DF.s(170, h), DF.s(52, h));
        }
    }

    // a name above a number, centred on x
    function column(dc as Graphics.Dc, x as Number, yl as Number, yn as Number, label as String, n as String, unit as String, c as Number) as Void {
        DF.text(dc, x, yl, Graphics.FONT_SMALL, label, DF.fg());
        // a long number in a narrower font, to keep clear of the middle line
        var f = (dc.getTextWidthInPixels(n, Graphics.FONT_NUMBER_MILD) > dc.getHeight() * 30 / 100) ? Graphics.FONT_MEDIUM : Graphics.FONT_NUMBER_MILD;
        DF.numUnit(dc, x, yn, f, n, Graphics.FONT_XTINY, unit, c, DF.fg());
    }

    // the same in half a screen, for Dupla: [label, colour, number, unit, colour, line 1, colour, line 2 (shorter), colour]
    function half() as Array {
        var l = left();
        var gTxt = (grade != null) ? Math.round(grade as Float).toNumber().toString() : "--";
        var vTxt = (vam != null) ? Math.round(vam as Float).toNumber().toString() : "--";
        if (l == null) {
            return [DF.t("INCLINAÇÃO", "GRADE"), DF.grey(), gTxt, "%", DF.fg(), "VAM " + vTxt + " m/h", DF.orange(),
                    "D+ " + up.toNumber().toString() + " m", DF.grey()];
        }
        var done = (l as Float) <= 0.0;
        var e = eta();
        return [done ? DF.t("NO CUME!", "SUMMIT!") : DF.t("FALTA SUBIR", "TO CLIMB"), done ? DF.green() : DF.grey(),
                done ? "0" : Math.round(l as Float).toNumber().toString(), "m", DF.fg(),
                "VAM " + vTxt + " · " + gTxt + "%", DF.orange(),
                (e >= 0) ? DF.t("cume em ", "summit in ") + DF.durTxt(e) : "", DF.grey()];
    }

    // filled altitude profile of the last 2 km in the box (x0, y0, w, hh)
    function profile(dc as Graphics.Dc, x0 as Number, y0 as Number, w as Number, hh as Number) as Void {
        var n = prof.size();
        if (n < 2) {
            dc.setColor(DF.track(), Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x0, y0 + hh, x0 + w, y0 + hh);
            return;
        }
        var lo = prof[0];
        var hi = prof[0];
        for (var i = 1; i < n; i++) { if (prof[i] < lo) { lo = prof[i]; } if (prof[i] > hi) { hi = prof[i]; } }
        if (hi - lo < 20.0) { var mid = (hi + lo) / 2; lo = mid - 10.0; hi = mid + 10.0; }
        var pts = [] as Array<Graphics.Point2D>;
        var step = w.toFloat() / (PROF_N - 1);
        var xs = x0 + w - ((n - 1) * step).toNumber();     // newest point on the right
        for (var i = 0; i < n; i++) {
            pts.add([xs + (i * step).toNumber(), y0 + hh - ((prof[i] - lo) * hh / (hi - lo)).toNumber()]);
        }
        var poly = [] as Array<Graphics.Point2D>;
        poly.addAll(pts);
        poly.add([pts[n - 1][0], y0 + hh]);
        poly.add([pts[0][0], y0 + hh]);
        dc.setColor(DF.dark ? 0x005555 : 0xAAFFFF, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(poly);
        dc.setColor(DF.teal(), Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var i = 1; i < n; i++) { dc.drawLine(pts[i - 1][0], pts[i - 1][1], pts[i][0], pts[i][1]); }
        dc.setPenWidth(1);
        dc.setColor(DF.fg(), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(pts[n - 1][0], pts[n - 1][1], 3);
    }
}
