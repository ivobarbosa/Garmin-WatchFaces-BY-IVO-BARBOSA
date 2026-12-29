// Prova - race data field: predicted finish, daylight left at the finish and battery to the finish
// Author: Ivo Barbosa
//
// Predicted finish uses "km-esforço" (effort km = km + D+/100), fairer than flat pace on trails:
// pace so far per effort km x effort km still to go. The race (distance, D+, goal) is set in the phone app;
// without a distance it uses the distance to the end of the course being navigated and the D+, if set.
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;
import Toybox.Weather;

class ProvaView extends WatchUi.DataField {

    // settings
    var raceKm as Float = 0.0;
    var raceUp as Float = 0.0;
    var goalMin as Float = 0.0;

    // computed every second
    var elapsed as Number = 0;          // timer, seconds
    var effDone as Float = 0.0;
    var effTotal as Float = 0.0;        // 0 = unknown
    var remain as Number = -1;          // seconds to the finish, -1 = unknown
    var sunset as Time.Moment? = null;
    var sunCalc as Number = -1000;      // timer second of the last sunset calculation
    var sunrise as Time.Moment? = null; // the next sunrise (free run at night)
    var dayNow as Boolean = true;       // between sunrise and sunset
    var upDone as Number = 0;           // D+ so far, metres
    var bat as Float = 100.0;
    var batStart as Float = -1.0;
    var batStartT as Number = 0;
    var batRate as Float = 0.0;         // % per hour, 0 = not known yet

    var size as Number = 2;

    function initialize() {
        DataField.initialize();
        readSettings();
    }

    function readSettings() as Void {
        raceKm = DF.num("DistanciaKm", 0.0);
        raceUp = DF.num("DesnivelM", 0.0);
        goalMin = DF.hm("Objetivo");
    }

    function onLayout(dc as Graphics.Dc) as Void {
        size = DF.sizeOf(dc.getWidth(), dc.getHeight());
    }

    function onTimerReset() as Void {
        batStart = -1.0; batRate = 0.0; remain = -1;
    }

    function compute(info as Activity.Info) as Void {
        elapsed = (info.timerTime != null) ? (info.timerTime as Number) / 1000 : 0;
        var dist = (info.elapsedDistance != null) ? (info.elapsedDistance as Float) : 0.0;
        var up = (info.totalAscent != null) ? (info.totalAscent as Number).toFloat() : 0.0;
        effDone = dist / 1000.0 + up / 100.0;
        upDone = up.toNumber();

        var effLeft = -1.0;
        if (raceKm > 0.0) {
            effTotal = raceKm + raceUp / 100.0;
            effLeft = effTotal - effDone;
            if (effLeft < 0.0) { effLeft = 0.0; }
        } else if (info.distanceToDestination != null) {
            // course being navigated: distance to its end, plus what is left of the D+ typed in the settings
            var upLeft = raceUp - up;
            effLeft = (info.distanceToDestination as Float) / 1000.0 + (upLeft > 0.0 ? upLeft / 100.0 : 0.0);
            effTotal = effDone + effLeft;
        } else {
            effTotal = 0.0;
        }
        remain = -1;
        if (effLeft >= 0.0 && elapsed >= 60 && effDone >= 0.2) {
            remain = (effLeft * elapsed / effDone).toNumber();
        }

        // battery drain measured since the start (needs 10 minutes and 1 %)
        bat = System.getSystemStats().battery;
        if (elapsed > 0) {
            if (batStart < 0.0) { batStart = bat; batStartT = elapsed; }
            var dt = elapsed - batStartT;
            if (dt >= 600 && batStart - bat >= 1.0) { batRate = (batStart - bat) * 3600.0 / dt; }
        }

        // sunset once a minute
        if (elapsed - sunCalc >= 60 || elapsed < sunCalc) {
            sunCalc = elapsed;
            sunset = DF.sunset(info);
            sunrise = null;
            dayNow = true;
            var loc = DF.location(info);
            if (sunset != null && loc != null && (Weather has :getSunrise)) {
                var now = Time.now();
                var rise = Weather.getSunrise(loc, now);
                if (rise != null) {
                    dayNow = now.value() >= (rise as Time.Moment).value() && now.value() < (sunset as Time.Moment).value();
                    // at night the next sunrise: today's if it is still to come, otherwise tomorrow's
                    sunrise = (now.value() < (rise as Time.Moment).value()) ? rise : Weather.getSunrise(loc, now.add(new Time.Duration(86400)));
                }
            }
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var bg = getBackgroundColor();
        DF.setBackground(bg);
        dc.setColor(bg, bg);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var x = w / 2;

        // what Dupla shows of this field: [label, colour, number, unit, colour, line 1, colour, line 2, colour]
        var c = half();
        var goal = (c[6] as Number) != DF.grey();          // green or red against the goal
        var col = goal ? c[6] as Number : c[4] as Number;

        if (effTotal <= 0.0 && size == 2) { free(dc, c, x, h); return; }
        if (size < 2) {
            // half screen or smaller: the name and the finish time, as big as the watch's own fields
            DF.nameNumber(dc, size, getObscurityFlags(), c[0] as String, DF.fg(), c[2] as String, c[3] as String, col, 0, DF.green());
            return;
        }

        // whole screen (260 px design scaled to this field): the name, the finish time, the clock time with the
        // difference to the goal, the progress bar and the distance; a warning (battery, dark) in place of the distance
        DF.footer(dc, "PROVA", 0, DF.green());
        // the name at the same height as in Subida and Abastece (Ivo, 29/12)
        DF.text(dc, x, DF.s(58, h), Graphics.FONT_SMALL, c[0] as String, DF.fg());
        DF.numUnit(dc, x, DF.s(104, h), Graphics.FONT_NUMBER_THAI_HOT, c[2] as String, Graphics.FONT_SMALL, c[3] as String, col, DF.fg());
        DF.text(dc, x, DF.s(152, h), (h >= 250) ? Graphics.FONT_MEDIUM : Graphics.FONT_SMALL, c[5] as String, goal ? col : DF.fg());
        if (effTotal > 0.0) {
            var bw = DF.s(150, h);
            DF.bar(dc, x - bw / 2, DF.s(170, h), bw, DF.s(9, h), effDone / effTotal, DF.teal());
        }
        var l2 = c[7] as String;
        if ((c[8] as Number) == DF.grey() && l2.length() > 0) { l2 += " km"; }
        if (l2.length() == 0) { l2 = batTxt()[0] as String; }
        DF.text(dc, x, DF.s(198, h), Graphics.FONT_SMALL, l2, ((c[8] as Number) == DF.grey()) ? DF.fg() : c[8] as Number);
    }

    // free run (no course and no race distance, Ivo 29/12): daylight left, or the effort at night, and a line or two
    function free(dc as Graphics.Dc, c as Array, x as Number, h as Number) as Void {
        DF.footer(dc, "PROVA", 0, DF.green());
        DF.text(dc, x, DF.s(58, h), Graphics.FONT_SMALL, c[0] as String, DF.fg());
        DF.numUnit(dc, x, DF.s(104, h), Graphics.FONT_NUMBER_THAI_HOT, c[2] as String, Graphics.FONT_SMALL, c[3] as String, c[4] as Number, DF.fg());
        DF.text(dc, x, DF.s(155, h), Graphics.FONT_SMALL, c[5] as String, DF.dark ? 0xAAAAAA : 0x555555);
        DF.text(dc, x, DF.s(191, h), Graphics.FONT_SMALL, c[7] as String, DF.fg());
    }

    // the same in half a screen, for Dupla: [label, colour, number, unit, colour, line 1, colour, line 2 (shorter), colour]
    function half() as Array {
        if (effTotal <= 0.0) {
            // free run: by day the daylight left (orange), at night the effort so far, waiting for a position without both
            var km = DF.dec1(effDone);
            if (sunset == null) {
                return [DF.t("LUZ DO DIA", "DAYLIGHT"), DF.grey(), "--", "", DF.fg(), DF.t("à espera de GPS", "waiting for GPS"), DF.grey(),
                        DF.t("bateria ", "battery ") + bat.toNumber().toString() + "%", DF.grey()];
            }
            if (dayNow) {
                var left = DF.dur((sunset as Time.Moment).value() - Time.now().value());
                return [DF.t("LUZ DO DIA", "DAYLIGHT"), DF.grey(), left[0], left[1], DF.orange(),
                        DF.t("escurece às ", "sunset ") + DF.clock(sunset as Time.Moment), DF.grey(), DF.t("esforço ", "effort ") + km + " km", DF.grey()];
            }
            var rise = (sunrise != null) ? DF.t("amanhece às ", "sunrise ") + DF.clock(sunrise as Time.Moment) : "";
            // the number fonts have no comma: a point in the big number in both languages
            var k10 = Math.round(effDone * 10).toNumber();
            return [DF.t("ESFORÇO", "EFFORT"), DF.grey(), (k10 / 10).toString() + "." + (k10 % 10).toString(), "km", DF.fg(), rise, DF.grey(),
                    DF.t("subida ", "climb ") + upDone.toString() + " m", DF.grey()];
        }
        var finish = (remain >= 0) ? elapsed + remain : -1;
        var big = (finish >= 0) ? DF.dur(finish) : ["--", ""];
        var l1 = (effTotal <= 0.0) ? DF.t("define a prova", "set up the race") : DF.t("a calcular...", "calculating...");
        var c1 = DF.grey();
        if (finish >= 0) {
            l1 = DF.t("às ", "at ") + DF.clock(Time.now().add(new Time.Duration(remain)));
            if (goalMin > 0.0) {
                var d = finish - (goalMin * 60).toNumber();
                l1 += (d <= 0) ? " · -" + DF.durTxt(-d) : " · +" + DF.durTxt(d);
                c1 = (d <= 0) ? DF.green() : DF.red();
            }
        }
        // second line: a warning when there is one, otherwise the progress
        var l2 = (effTotal > 0.0) ? DF.dec1(effDone) + DF.t(" de ", " of ") + DF.dec1(effTotal) : "";
        var c2 = DF.grey();
        if (remain >= 0 && batRate > 0.0 && bat / batRate * 3600.0 < remain) {
            l2 = DF.t("bateria não chega", "battery too low"); c2 = DF.red();
        } else if (remain >= 0 && sunset != null && (sunset as Time.Moment).value() - Time.now().value() < remain) {
            l2 = DF.t("chegas de noite", "finish in the dark"); c2 = DF.orange();
        }
        return [DF.t("CHEGADA", "FINISH"), DF.grey(), big[0], big[1], DF.fg(), l1, c1, l2, c2];
    }

    // battery: whether it lasts to the finish at the drain measured so far
    function batTxt() as Array {
        var pct = bat.toNumber().toString() + "%";
        if (batRate <= 0.0) { return [DF.t("bateria ", "battery ") + pct, DF.grey()]; }
        var left = (bat / batRate * 3600.0).toNumber();
        if (remain < 0) { return [DF.t("bateria ", "battery ") + pct + DF.t(" · dá ", " · lasts ") + DF.durTxt(left), DF.grey()]; }
        if (left >= remain) { return [DF.t("bateria ", "battery ") + pct + DF.t(" · chega", " · enough"), DF.green()]; }
        return [DF.t("bateria ", "battery ") + pct + DF.t(" · não chega", " · too low"), DF.red()];
    }
}
