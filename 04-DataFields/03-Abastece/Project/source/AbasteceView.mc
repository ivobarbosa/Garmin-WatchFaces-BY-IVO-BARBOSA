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
            // half screen or smaller: the next of the two reminders, as big as the watch's own fields
            var c = half();
            DF.nameNumber(dc, size, getObscurityFlags(), c[0] as String, (c.size() > 9) ? c[1] as Number : DF.fg(), c[2] as String, "", c[4] as Number, (c.size() > 9) ? -1 : 2, DF.blue());
            return;
        }

        // whole screen (260 px design scaled to this field): ring = time since the last gel;
        // the next gel big, then water and kcal in two columns
        DF.footer(dc, "ABASTECE", 2, DF.blue());
        if (gelSec > 0) { DF.ring(dc, 1.0 - ng.toFloat() / gelSec, DF.blue(), DF.s(10, h)); }
        if (alerting) { DF.pill(dc, x, DF.s(58, h), Graphics.FONT_SMALL, alertTxt, DF.orange()); }
        else { DF.text(dc, x, DF.s(58, h), Graphics.FONT_SMALL, ng >= 0 ? DF.t("PRÓXIMO GEL", "NEXT GEL") : "ABASTECE", DF.fg()); }
        DF.text(dc, x, DF.s(110, h), Graphics.FONT_NUMBER_HOT, ng >= 0 ? DF.mmss(ng) : "--", DF.fg());
        dc.setColor(DF.track(), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 1, DF.s(142, h), 2, DF.s(58, h));
        colm(dc, x - DF.s(54, h), DF.s(154, h), DF.s(184, h), DF.t("ÁGUA", "WATER"), nw >= 0 ? DF.mmss(nw) : "--", DF.blue());
        colm(dc, x + DF.s(54, h), DF.s(154, h), DF.s(184, h), "KCAL", kcal.toString(), DF.fg());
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

    // a name above a number, centred on x
    function colm(dc as Graphics.Dc, x as Number, yl as Number, yn as Number, label as String, value as String, c as Number) as Void {
        DF.text(dc, x, yl, Graphics.FONT_SMALL, label, DF.fg());
        // a long number (12345 kcal) in a narrower font, to keep clear of the middle line
        var f = (dc.getTextWidthInPixels(value, Graphics.FONT_NUMBER_MILD) > dc.getHeight() * 30 / 100) ? Graphics.FONT_MEDIUM : Graphics.FONT_NUMBER_MILD;
        DF.text(dc, x, yn, f, value, c);
    }
}
