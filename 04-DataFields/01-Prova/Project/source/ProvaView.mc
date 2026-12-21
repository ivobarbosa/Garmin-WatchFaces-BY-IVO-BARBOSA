// Prova - race data field: predicted finish, daylight left at the finish and battery to the finish
// Author: Ivo Barbosa
//
// Predicted finish uses "km-esforço" (effort km = km + D+/100), fairer than flat pace on trails:
// pace so far per effort km x effort km still to go. The race (distance, D+, goal) is set in the phone app;
// without a distance it uses the distance to the end of the course being navigated and the D+, if set.
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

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

        var finish = (remain >= 0) ? elapsed + remain : -1;
        var big = (finish >= 0) ? DF.dur(finish) : ["--", ""];

        if (size < 2) {
            // half screen or smaller: label, finish time and goal difference
            var y = h / 2;
            DF.text(dc, x, (size == 1) ? h * 22 / 100 : h * 18 / 100, Graphics.FONT_XTINY, DF.t("CHEGADA", "FINISH"), DF.grey());
            DF.numUnit(dc, x, y, (size == 1) ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD, big[0],
                       Graphics.FONT_XTINY, big[1], DF.fg(), DF.grey());
            if (size == 1) {
                var d = goalTxt(finish);
                if (d != null) { DF.text(dc, x, h * 80 / 100, Graphics.FONT_XTINY, d[0] as String, d[1] as Number); }
                else if (remain >= 0) { DF.text(dc, x, h * 80 / 100, Graphics.FONT_XTINY, DF.t("às ", "at ") + DF.clock(Time.now().add(new Time.Duration(remain))), DF.grey()); }
            }
            return;
        }

        // whole screen (260 px design scaled to this field)
        DF.text(dc, x, DF.s(32, h), Graphics.FONT_XTINY, DF.t("CHEGADA PREVISTA", "PREDICTED FINISH"), DF.grey());
        DF.numUnit(dc, x, DF.s(70, h), Graphics.FONT_NUMBER_HOT, big[0], Graphics.FONT_TINY, big[1], DF.fg(), DF.grey());

        var line2 = "";
        if (remain >= 0) { line2 = DF.t("às ", "at ") + DF.clock(Time.now().add(new Time.Duration(remain))); }
        else if (effTotal <= 0.0) { line2 = DF.t("define a prova", "set up the race"); }
        else { line2 = DF.t("a calcular...", "calculating..."); }
        DF.text(dc, x, DF.s(111, h), Graphics.FONT_TINY, line2, DF.grey());

        var g = goalTxt(finish);
        if (g != null) { DF.pill(dc, x, DF.s(135, h), Graphics.FONT_XTINY, g[0] as String, g[1] as Number); }

        // progress in effort km
        if (effTotal > 0.0) {
            var bw = DF.s(140, h);
            DF.bar(dc, x - bw / 2, DF.s(153, h), bw, DF.s(7, h), effDone / effTotal, DF.teal());
            DF.text(dc, x, DF.s(170, h), Graphics.FONT_XTINY, DF.dec1(effDone) + DF.t(" de ", " of ") + DF.dec1(effTotal) + DF.t(" km-esf.", " effort km"), DF.grey());
        }

        // daylight and battery
        var sun = sunTxt();
        if (sun != null) { dotLine(dc, x, DF.s(190, h), sun[0] as String, sun[1] as Number); }
        var b = batTxt();
        dotLine(dc, x, DF.s(211, h), b[0] as String, b[1] as Number);
    }

    // the same in half a screen, for Dupla: [label, colour, number, unit, colour, line 1, colour, line 2 (shorter), colour]
    function half() as Array {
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

    // difference to the goal: ["−6 min vs objetivo", colour] or null
    function goalTxt(finish as Number) as Array? {
        if (goalMin <= 0.0 || finish < 0) { return null; }
        var d = finish - (goalMin * 60).toNumber();
        if (d <= 0) { return ["-" + DF.durTxt(-d) + DF.t(" vs objetivo", " vs goal"), DF.green()]; }
        return ["+" + DF.durTxt(d) + DF.t(" vs objetivo", " vs goal"), DF.red()];
    }

    // daylight: before the prediction exists, time to sunset; then whether the finish is before dark
    function sunTxt() as Array? {
        if (sunset == null) { return null; }
        var now = Time.now();
        var toDark = (sunset as Time.Moment).value() - now.value();
        if (remain < 0) {
            if (toDark <= 0) { return [DF.t("já é noite", "already dark"), DF.grey()]; }
            return [DF.t("pôr do sol em ", "sunset in ") + DF.durTxt(toDark), DF.orange()];
        }
        if (toDark <= 0) { return [DF.t("já é noite", "already dark"), DF.grey()]; }
        var diff = toDark - remain;
        if (diff >= 0) { return [DF.durTxt(diff) + DF.t(" antes do escuro", " before dark"), DF.green()]; }
        return [DF.durTxt(-diff) + DF.t(" depois do escuro", " after dark"), DF.red()];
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

    // small coloured dot + text, centred
    function dotLine(dc as Graphics.Dc, x as Number, y as Number, str as String, col as Number) as Void {
        var f = Graphics.FONT_XTINY;
        var tw = dc.getTextWidthInPixels(str, f);
        var r = 3;
        var x0 = x - (tw + 2 * r + 5) / 2;
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x0 + r, y, r);
        dc.setColor(DF.fg(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + 2 * r + 5, y, f, str, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
