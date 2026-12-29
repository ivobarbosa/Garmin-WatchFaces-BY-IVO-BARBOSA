// Dupla - two of the data fields in one. The calculations are those of ProvaView, SubidaView and AbasteceView
// (see monkey.jungle); this view only chooses which two to show and draws them.
// Author: Ivo Barbosa
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

class DuplaView extends WatchUi.DataField {

    var prova as ProvaView;
    var subida as SubidaView;
    var abastece as AbasteceView;
    var top as Number = 0;          // 0 Prova, 1 Subida, 2 Abastece
    var bottom as Number = 1;
    var size as Number = 2;

    function initialize() {
        DataField.initialize();
        prova = new ProvaView();
        subida = new SubidaView();
        abastece = new AbasteceView();
        readSettings();
    }

    function readSettings() as Void {
        top = DF.num("EmCima", 0.0).toNumber() % 3;
        bottom = DF.num("EmBaixo", 1.0).toNumber() % 3;
        prova.readSettings();
        subida.readSettings();
        abastece.readSettings();
        // no reminders from a field that is not on the screen
        if (top != 2 && bottom != 2) { abastece.vibrate = false; }
    }

    function onLayout(dc as Graphics.Dc) as Void {
        size = DF.sizeOf(dc.getWidth(), dc.getHeight());
    }

    function onTimerReset() as Void {
        prova.onTimerReset();
        subida.onTimerReset();
        abastece.onTimerReset();
    }

    // all three every second, so that a field chosen halfway already has its numbers
    function compute(info as Activity.Info) as Void {
        prova.compute(info);
        subida.compute(info);
        abastece.compute(info);
    }

    function content(i as Number) as Array {
        return (i == 0) ? prova.half() : ((i == 1) ? subida.half() : abastece.half());
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var bg = getBackgroundColor();
        DF.setBackground(bg);
        dc.setColor(bg, bg);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var a = content(top);
        var b = content(bottom);
        dc.setColor(DF.track(), Graphics.COLOR_TRANSPARENT);
        if (size == 2) {
            // one above the other, as big as the watch's own 2-field screen: a name and one number each
            // (260 px design scaled to this field; Ivo found the small lines unreadable while running)
            // a little higher than the middle, to leave room for the name at the bottom (Ivo, 29/12)
            dc.fillRectangle(0, DF.s(119, h) - 1, w, 2);
            big(dc, a, top, w / 2, DF.s(32, h), DF.s(81, h));
            big(dc, b, bottom, w / 2, DF.s(136, h), DF.s(183, h));
            DF.footer(dc, "DUPLA", 3, DF.teal());
        } else if (size == 1) {
            // half screen: side by side
            // away from the edge where the round screen is narrow: lower in a top field, higher in a bottom one
            var low = (getObscurityFlags() & OBSCURE_TOP) != 0;
            var y = low ? [h * 45 / 100, h * 75 / 100] : [h * 17 / 100, h * 45 / 100];
            dc.fillRectangle(w / 2 - 1, low ? h * 36 / 100 : h * 8 / 100, 2, h * 56 / 100);
            part(dc, a, w * 28 / 100, y, Graphics.FONT_NUMBER_MILD, false);
            part(dc, b, w * 72 / 100, y, Graphics.FONT_NUMBER_MILD, false);
        } else {
            // smaller: no room for two
            part(dc, a, w / 2, [h * 18 / 100, h / 2], Graphics.FONT_NUMBER_MEDIUM, false);
        }
    }

    // whole screen: the name and one big number. The finish time is green on the goal and red behind it;
    // a long number has its unit after the name ("FALTA SUBIR · m") so that it keeps clear of the round edge
    function big(dc as Graphics.Dc, c as Array, which as Number, x as Number, yl as Number, yn as Number) as Void {
        var f = Graphics.FONT_SMALL;
        var label = c[0] as String;
        var n = c[2] as String;
        var unit = c[3] as String;
        if (DF.noValue(n)) { unit = ""; }
        if (n.find(":") == null && n.length() > 3 && unit.length() > 0) {
            // only the last word of the name, to fit with the unit ("SUBIR · m")
            while (label.find(" ") != null) { label = label.substring((label.find(" ") as Number) + 1, label.length()) as String; }
            label += " · " + unit;
            unit = "";
        }
        if (c.size() > 9) { DF.pill(dc, x, yl, f, label, c[1] as Number); }
        else {
            // the field's icon before the name; a long name keeps its last word where the round screen is narrow
            var r = dc.getWidth() / 2;
            var dy = (yl - dc.getHeight() / 2).abs() + dc.getFontHeight(f) * 20 / 100;
            var room = (Math.sqrt(r * r - dy * dy) * 2).toNumber() - DF.s(4, dc.getHeight()) - DF.iconRoom(dc, f);
            label = DF.fitLabel(dc, label, f, room);
            DF.iconText(dc, x, yl, f, label, DF.fg(), which, (which == 0) ? DF.green() : ((which == 1) ? DF.orange() : DF.blue()));
        }
        var col = c[4] as Number;
        if (which == 0 && (c[6] as Number) != DF.grey()) { col = c[6] as Number; }
        DF.numUnit(dc, x, yn, Graphics.FONT_NUMBER_THAI_HOT, n, f, unit, col, DF.fg());
    }

    // one of the two fields, centred on x; y = centres of the label, the number and the two lines
    function part(dc as Graphics.Dc, c as Array, x as Number, y as Array<Number>, font as Graphics.FontDefinition, lines as Boolean) as Void {
        // (lines is false now: the small second lines were unreadable while running)
        var f = Graphics.FONT_XTINY;
        var label = c[0] as String;
        var unit = c[3] as String;
        if (!lines) {
            // little room: the last word of a long label, and no unit after "4:12" or a long number
            var long = label.length() > 11;
            while (long && label.find(" ") != null) {
                label = label.substring((label.find(" ") as Number) + 1, label.length()) as String;
            }
            if ((c[2] as String).length() > 3) { unit = ""; }
        }
        if (lines && c.size() > 9) { DF.pill(dc, x, y[0], f, label, c[1] as Number); }
        else { DF.text(dc, x, y[0], f, label, c[1] as Number); }
        DF.numUnit(dc, x, y[1], font, c[2] as String, f, unit, c[4] as Number, DF.grey());
        if (lines) {
            DF.text(dc, x, y[2], f, c[5] as String, c[6] as Number);
            DF.text(dc, x, y[3], f, c[7] as String, c[8] as Number);
        }
    }
}
