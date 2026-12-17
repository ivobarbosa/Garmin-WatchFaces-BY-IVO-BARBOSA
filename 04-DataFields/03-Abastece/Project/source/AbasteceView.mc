// Abastece - fuel and water reminders: countdown to the next gel and drink, vibration and tone when it is time
// Author: Ivo Barbosa
//
// Reminders follow the activity timer (they pause with it). Intervals are set in the phone app (0 = off).
import Toybox.Activity;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class AbasteceView extends WatchUi.DataField {

    const ALERT_SECS = 30;      // how long the "time to eat/drink" banner stays

    // settings
    var gelSec as Number = 1800;
    var waterSec as Number = 900;
    var vibrate as Boolean = true;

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
        vibrate = DF.flag("Vibrar", true);
        if (t > 0) { lastGel = (gelSec > 0) ? t / gelSec : 0; lastWater = (waterSec > 0) ? t / waterSec : 0; }
    }

    function onLayout(dc as Graphics.Dc) as Void {
        size = DF.sizeOf(dc.getWidth(), dc.getHeight());
    }

    function onTimerReset() as Void { lastGel = 0; lastWater = 0; alertUntil = -1; }

    function compute(info as Activity.Info) as Void {
        t = (info.timerTime != null) ? (info.timerTime as Number) / 1000 : 0;
        kcal = (info.calories != null) ? info.calories as Number : 0;
        var g = (gelSec > 0) ? t / gelSec : 0;
        var w = (waterSec > 0) ? t / waterSec : 0;
        var gelDue = g > lastGel;
        var waterDue = w > lastWater;
        lastGel = g; lastWater = w;
        if (gelDue || waterDue) {
            alertTxt = (gelDue && waterDue) ? "GEL E ÁGUA" : (gelDue ? "HORA DO GEL" : "HORA DE BEBER");
            alertUntil = t + ALERT_SECS;
            alert();
        }
    }

    function alert() as Void {
        if (vibrate && (Attention has :vibrate)) {
            Attention.vibrate([new Attention.VibeProfile(100, 600), new Attention.VibeProfile(0, 250),
                               new Attention.VibeProfile(100, 600)]);
        }
        if (vibrate && (Attention has :playTone)) { Attention.playTone(Attention.TONE_ALERT_HI); }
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
            else { DF.text(dc, x, ly, Graphics.FONT_XTINY, n < 0 ? "ABASTECE" : (isGel ? "PRÓXIMO GEL" : "PRÓXIMA ÁGUA"), DF.grey()); }
            DF.text(dc, x, h / 2, (size == 1) ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD,
                    n < 0 ? "--" : DF.mmss(n), isGel ? DF.fg() : DF.blue());
            if (size == 1 && !isGel && ng >= 0) { DF.text(dc, x, h * 80 / 100, Graphics.FONT_XTINY, "gel em " + DF.mmss(ng), DF.grey()); }
            else if (size == 1 && isGel && nw >= 0) { DF.text(dc, x, h * 80 / 100, Graphics.FONT_XTINY, "água em " + DF.mmss(nw), DF.blue()); }
            return;
        }

        // whole screen: ring = time since the last gel
        if (gelSec > 0) { DF.ring(dc, 1.0 - ng.toFloat() / gelSec, DF.blue(), DF.s(10, h)); }
        if (alerting) { DF.pill(dc, x, DF.s(60, h), Graphics.FONT_SMALL, alertTxt, DF.orange()); }
        else { DF.text(dc, x, DF.s(60, h), Graphics.FONT_XTINY, ng >= 0 ? "PRÓXIMO GEL" : "ABASTECE", DF.grey()); }
        DF.text(dc, x, DF.s(104, h), Graphics.FONT_NUMBER_HOT, ng >= 0 ? DF.mmss(ng) : "--", DF.fg());
        var sub = (gelSec > 0) ? "gel " + (lastGel + 1).toString() + " · a cada " + (gelSec / 60).toString() + " min" : "gel desligado";
        DF.text(dc, x, DF.s(144, h), Graphics.FONT_XTINY, sub, DF.grey());
        colm(dc, x - DF.s(44, h), DF.s(176, h), "ÁGUA", nw >= 0 ? DF.mmss(nw) : "--", DF.blue());
        colm(dc, x + DF.s(44, h), DF.s(176, h), "KCAL", kcal.toString(), DF.fg());
    }

    function colm(dc as Graphics.Dc, x as Number, y as Number, label as String, value as String, c as Number) as Void {
        DF.text(dc, x, y, Graphics.FONT_XTINY, label, DF.grey());
        DF.text(dc, x, y + dc.getFontHeight(Graphics.FONT_XTINY) + 2, Graphics.FONT_SMALL, value, c);
    }
}
