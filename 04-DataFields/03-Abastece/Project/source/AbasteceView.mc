// Abastece - fuel and water reminders: countdown to the next gel and drink, vibration and tone when it is time
// Author: Ivo Barbosa
//
// Reminders follow the activity timer (they pause with it). Intervals are set in the phone app (0 = off).
// Gel and water have their own vibration and tone; with Repetir the alert comes once more 30 s later.
import Toybox.Activity;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class AbasteceView extends WatchUi.DataField {

    const ALERT_SECS = 30;      // how long the "time to eat/drink" banner stays
    const REPEAT_SECS = 30;     // the alert comes again this much later (setting Repetir)

    // settings
    var gelSec as Number = 1800;
    var waterSec as Number = 900;
    var vibrate as Boolean = true;    // alerts on at all (Dupla turns them off when Abastece is not on the screen)
    var vibe as Boolean = true;       // Vibrar: vibration
    var sound as Boolean = true;      // Som: tone
    var rep as Boolean = true;        // Repetir: once more 30 s later

    var repGel as Boolean = false;    // what the pending repeat is for
    var repWater as Boolean = false;
    var repeatAt as Number = -1;      // timer second of the repeat, -1 = none
    var waterVibeAt as Number = -1;   // System.getTimer() of the water vibration after the gel one, -1 = none

    var t as Number = 0;              // timer, seconds
    var lastGel as Number = 0;        // number of gels due so far
    var lastWater as Number = 0;
    var alertTxt as String = "";
    var alertUntil as Number = -1;
    var kcal as Number = 0;
    var size as Number = 2;

    function initialize() {
        DataField.initialize();
        readSettings();
    }

    function readSettings() as Void {
        gelSec = (DF.num("GelMin", 30.0) * 60).toNumber();
        waterSec = (DF.num("AguaMin", 15.0) * 60).toNumber();
        vibrate = true;
        vibe = DF.flag("Vibrar", true);
        sound = DF.flag("Som", true);
        rep = DF.flag("Repetir", true);
        if (!rep) { repeatAt = -1; }
        if (t > 0) { lastGel = (gelSec > 0) ? t / gelSec : 0; lastWater = (waterSec > 0) ? t / waterSec : 0; }
    }

    function onLayout(dc as Graphics.Dc) as Void {
        size = DF.sizeOf(dc.getWidth(), dc.getHeight());
    }

    function onTimerReset() as Void { lastGel = 0; lastWater = 0; alertUntil = -1; repeatAt = -1; waterVibeAt = -1; }

    function compute(info as Activity.Info) as Void {
        t = (info.timerTime != null) ? (info.timerTime as Number) / 1000 : 0;
        kcal = (info.calories != null) ? info.calories as Number : 0;
        var g = (gelSec > 0) ? t / gelSec : 0;
        var w = (waterSec > 0) ? t / waterSec : 0;
        var gelDue = g > lastGel;
        var waterDue = w > lastWater;
        lastGel = g; lastWater = w;
        if (gelDue || waterDue) {
            alert(gelDue, waterDue);
            repGel = gelDue; repWater = waterDue;
            repeatAt = rep ? t + REPEAT_SECS : -1;
        } else if (repeatAt >= 0 && t >= repeatAt) {
            repeatAt = -1;
            alert(repGel, repWater);
        }
        // second half of "gel and water": the water vibration (vibrate() takes at most 8 steps, both need 9)
        if (waterVibeAt >= 0 && System.getTimer() >= waterVibeAt) {
            waterVibeAt = -1;
            if (vibrate && vibe && (Attention has :vibrate)) { Attention.vibrate(waterVibe()); }
        }
    }

    // banner, vibration and tone; gel and water each have their own, to tell them apart without looking
    function alert(gel as Boolean, water as Boolean) as Void {
        alertTxt = (gel && water) ? DF.t("GEL E ÁGUA", "GEL + WATER") : (gel ? DF.t("HORA DO GEL", "TIME FOR GEL") : DF.t("HORA DE BEBER", "TIME TO DRINK"));
        alertUntil = t + ALERT_SECS;
        if (!vibrate) { return; }
        if (vibe && (Attention has :vibrate)) {
            if (gel) {
                // gel: 2 long; with water, its 3 short ones follow about 2 s later (pause of about 0.3 s)
                Attention.vibrate([new Attention.VibeProfile(100, 700), new Attention.VibeProfile(0, 300),
                                   new Attention.VibeProfile(100, 700)] as Array<Attention.VibeProfile>);
                waterVibeAt = water ? System.getTimer() + 1800 : -1;
            } else {
                Attention.vibrate(waterVibe());
            }
        }
        if (sound && (Attention has :playTone)) {
            if (Attention has :ToneProfile) {
                // gel: 3 notes going up; water: 2 low ones; both: gel, a pause, then water
                var tp = [] as Array<Attention.ToneProfile>;
                if (gel) {
                    tp.add(new Attention.ToneProfile(880, 180));
                    tp.add(new Attention.ToneProfile(1175, 180));
                    tp.add(new Attention.ToneProfile(1568, 350));
                }
                if (gel && water) { tp.add(new Attention.ToneProfile(0, 250)); }
                if (water) {
                    tp.add(new Attention.ToneProfile(660, 200));
                    tp.add(new Attention.ToneProfile(0, 120));
                    tp.add(new Attention.ToneProfile(660, 300));
                }
                Attention.playTone({ :toneProfile => tp, :repeatCount => 0 });
            } else {
                Attention.playTone(gel ? Attention.TONE_ALERT_HI : Attention.TONE_ALERT_LO);
            }
        }
    }

    // water: 3 short
    function waterVibe() as Array<Attention.VibeProfile> {
        return [new Attention.VibeProfile(100, 250), new Attention.VibeProfile(0, 200), new Attention.VibeProfile(100, 250),
                new Attention.VibeProfile(0, 200), new Attention.VibeProfile(100, 250)] as Array<Attention.VibeProfile>;
    }

    function next(interval as Number) as Number { return (interval > 0) ? interval - t % interval : -1; }

    function onUpdate(dc as Graphics.Dc) as Void {
        var bg = getBackgroundColor();
        DF.setBackground(bg);
        dc.setColor(bg, bg);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var x = w / 2;
        var ng = next(gelSec);
        var nw = next(waterSec);
        var alerting = t < alertUntil;

        if (size < 2) {
            // the next of the two reminders
            var isGel = (ng >= 0 && (nw < 0 || ng <= nw));
            var n = isGel ? ng : nw;
            var ly = (size == 1) ? h * 22 / 100 : h * 18 / 100;
            if (alerting) { DF.pill(dc, x, ly, Graphics.FONT_XTINY, alertTxt, DF.orange()); }
            else { DF.text(dc, x, ly, Graphics.FONT_XTINY, n < 0 ? "ABASTECE" : (isGel ? DF.t("PRÓXIMO GEL", "NEXT GEL") : DF.t("PRÓXIMA ÁGUA", "NEXT DRINK")), DF.grey()); }
            DF.text(dc, x, h / 2, (size == 1) ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD,
                    n < 0 ? "--" : DF.mmss(n), isGel ? DF.fg() : DF.blue());
            if (size == 1 && !isGel && ng >= 0) { DF.text(dc, x, h * 80 / 100, Graphics.FONT_XTINY, DF.t("gel em ", "gel in ") + DF.mmss(ng), DF.grey()); }
            else if (size == 1 && isGel && nw >= 0) { DF.text(dc, x, h * 80 / 100, Graphics.FONT_XTINY, DF.t("água em ", "water in ") + DF.mmss(nw), DF.blue()); }
            return;
        }

        // whole screen: ring = time since the last gel
        if (gelSec > 0) { DF.ring(dc, 1.0 - ng.toFloat() / gelSec, DF.blue(), DF.s(10, h)); }
        if (alerting) { DF.pill(dc, x, DF.s(58, h), Graphics.FONT_TINY, alertTxt, DF.orange()); }
        else { DF.text(dc, x, DF.s(60, h), Graphics.FONT_XTINY, ng >= 0 ? DF.t("PRÓXIMO GEL", "NEXT GEL") : "ABASTECE", DF.grey()); }
        DF.text(dc, x, DF.s(106, h), Graphics.FONT_NUMBER_HOT, ng >= 0 ? DF.mmss(ng) : "--", DF.fg());
        var sub = (gelSec > 0) ? "gel " + (lastGel + 1).toString() + DF.t(" · a cada ", " · every ") + (gelSec / 60).toString() + " min" : DF.t("gel desligado", "gel off");
        DF.text(dc, x, DF.s(147, h), Graphics.FONT_XTINY, sub, DF.grey());
        colm(dc, x - DF.s(44, h), DF.s(176, h), DF.t("ÁGUA", "WATER"), nw >= 0 ? DF.mmss(nw) : "--", DF.blue());
        colm(dc, x + DF.s(44, h), DF.s(176, h), "KCAL", kcal.toString(), DF.fg());
    }

    // the same in half a screen, for Dupla: [label, colour (an alert has a tenth item: drawn as a pill), number, unit, colour, line 1, colour, line 2 (shorter), colour]
    function half() as Array {
        var ng = next(gelSec);
        var nw = next(waterSec);
        var isGel = (ng >= 0 && (nw < 0 || ng <= nw));
        var n = isGel ? ng : nw;
        var label = n < 0 ? "ABASTECE" : (isGel ? DF.t("PRÓXIMO GEL", "NEXT GEL") : DF.t("PRÓXIMA ÁGUA", "NEXT DRINK"));
        var other = "";
        if (isGel && nw >= 0) { other = DF.t("água em ", "water in ") + DF.mmss(nw); }
        else if (!isGel && ng >= 0) { other = DF.t("gel em ", "gel in ") + DF.mmss(ng); }
        var a = [label, DF.grey(), n < 0 ? "--" : DF.mmss(n), "", isGel ? DF.fg() : DF.blue(),
                 other, isGel ? DF.blue() : DF.grey(), kcal.toString() + " kcal", DF.grey()] as Array;
        if (t < alertUntil) { a[0] = alertTxt; a[1] = DF.orange(); a.add(true); }
        return a;
    }

    function colm(dc as Graphics.Dc, x as Number, y as Number, label as String, value as String, c as Number) as Void {
        DF.text(dc, x, y, Graphics.FONT_XTINY, label, DF.grey());
        DF.text(dc, x, y + dc.getFontHeight(Graphics.FONT_XTINY) + 2, Graphics.FONT_SMALL, value, c);
    }
}
