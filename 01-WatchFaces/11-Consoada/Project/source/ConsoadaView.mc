// Consoada - Christmas watch face (MIP 240/260/280 px), two styles chosen in the settings
// Author: Ivo Barbosa
//
// Layout (designed at 260 px, every coordinate goes through s()):
//   both styles: background colour of the settings and a 250° ring on the edge (open at the bottom,
//   wide enough for the battery line on 240 px screens)
//   Santa Claus: ring = watch battery; time and date on top; flat Santa head in the centre whose face changes with the
//                battery (eyes open and smiling above 30 %, eyes closed and an "o" mouth below); a data field on each
//                side of the head and one under it; battery % with a short funny line; days to Christmas
//   Hat on the time: ring = steps goal; very large time with a Santa hat on the first digit; date, steps and
//                days to Christmas below
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class ConsoadaView extends WatchUi.WatchFace {

    var C as Number = 130;          // screen centre (device pixels)
    const COL_WHITE  = 0xFFFFFF;
    const COL_DATE   = 0x55AAFF;
    const COL_YELLOW = 0xFFFF00;
    const COL_RED    = 0xFF0000;
    const COL_SKIN   = 0xFFAA55;
    const COL_NOSE   = 0xFFAAAA;
    const COL_MOUTH  = 0xAA0000;
    var green as Number = 0x00AA55;  // battery and steps ring (lighter on the pine green background)
    const COL_STEPS_TXT = 0x55FF55;
    const CENTRE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    // texts on the face: Portuguese on a watch set to Portuguese, English on the others
    var days as String = "";
    var months as String = "";
    var moods as Array<String> = [];
    var txtDaysLeft as String = "";
    var txtDayLeft as String = "";
    var txtEve as String = "";
    var txtXmas as String = "";
    var txtHolidays as String = "";
    var txtSteps as String = "";

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
        var t = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR ? TEXTS_PT : TEXTS_EN;
        days = t[0];
        months = t[1];
        moods = [t[2], t[3], t[4], t[5], t[6]];
        txtDaysLeft = t[7];
        txtDayLeft = t[8];
        txtEve = t[9];
        txtXmas = t[10];
        txtHolidays = t[11];
        txtSteps = t[12];
    }

    // days, months, the 5 battery lines (>75, >50, >25, >10, the rest), countdown texts and "steps"
    const TEXTS_PT = ["DOMSEGTERQUAQUISEXSÁB", "JANFEVMARABRMAIJUNJULAGOSETOUTNOVDEZ",
        "pronto para a consoada", "aguenta até à consoada", "precisa de um café", "a dormir no trenó", "liga-me ao carregador",
        "faltam $1$ dias", "falta 1 dia", "é amanhã!", "Feliz Natal!", "boas festas", "passos"];
    const TEXTS_EN = ["SUNMONTUEWEDTHUFRISAT", "JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC",
        "ready for Christmas Eve", "will last till Christmas Eve", "needs a coffee", "napping in the sleigh", "plug me in",
        "$1$ days to go", "1 day to go", "it's tomorrow!", "Merry Christmas!", "happy holidays", "steps"];

    // design value (260 px screen) -> device pixels
    function s(v as Numeric) as Number { return FaceScale.s(v); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var bgI = ConsoadaOptions.get(ConsoadaOptions.BACKGROUND);
        dc.setColor(ConsoadaOptions.BG_VALUES[bgI], ConsoadaOptions.BG_VALUES[bgI]);
        dc.clear();

        var clock = System.getClockTime();
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var date = threeLetters(days, (info.day_of_week as Number) - 1) + " " + (info.day as Number).format("%d") + " "
                   + threeLetters(months, (info.month as Number) - 1);
        var time = FaceHourFont.hourText(clock) + ":" + clock.min.format("%02d");
        var count = ConsoadaOptions.get(ConsoadaOptions.COUNTDOWN) == 0 ? countdown(info) : null;
        var track = ConsoadaOptions.TRACKS[bgI];
        green = bgI == 2 ? 0x55FF55 : 0x00AA55;

        if (ConsoadaOptions.get(ConsoadaOptions.STYLE) == 0) {
            drawSantaStyle(dc, time, date, count, track);
        } else {
            drawHatStyle(dc, time, date, count, track);
        }
    }

    // ---------- Santa Claus style ----------

    function drawSantaStyle(dc, time as String, date as String, count as String?, track as Number) as Void {
        var batt = battery();
        var col = batt > 50 ? green : (batt > 20 ? 0xFFAA00 : COL_RED);
        drawRing(dc, batt / 100.0, col, track);

        var font = dc.getTextWidthInPixels(time, Graphics.FONT_NUMBER_MEDIUM) <= s(160) ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD;
        dc.setColor(FaceOptions.color(FaceConfig.CORHORAS), Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(52), font, time, CENTRE);
        dc.setColor(COL_DATE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(84), Graphics.FONT_XTINY, date, CENTRE);

        drawSanta(dc, C, s(133), 0.8, batt > 30);

        // data fields: on each side of the head and under it
        drawSideField(dc, FaceConfig.DADOESQ, s(64));
        drawSideField(dc, FaceConfig.DADODIR, 2 * C - s(64));
        drawBottomField(dc, FaceConfig.DADOBAIXO, s(173));

        // battery %, funny line and days to Christmas
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(193), Graphics.FONT_TINY, batt.format("%d") + "%", CENTRE);
        var mood = moods[batt > 75 ? 0 : (batt > 50 ? 1 : (batt > 25 ? 2 : (batt > 10 ? 3 : 4)))];
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(213), Graphics.FONT_XTINY, mood, CENTRE);
        if (count != null) {
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C, s(231), Graphics.FONT_XTINY, count, CENTRE);
        }
    }

    // icon above the value, beside the head
    function drawSideField(dc, opt as Number, x as Number) as Void {
        var t = FaceOptions.get(opt) as Number;
        if (t == FaceOptions.DATA_NONE) { return; }
        FaceData.drawIcon(dc, t, x, s(122));
        var txt = FaceData.value(t)[0] as String;
        var font = dc.getTextWidthInPixels(txt, Graphics.FONT_TINY) <= s(52) ? Graphics.FONT_TINY : Graphics.FONT_XTINY;
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, s(144), font, txt, CENTRE);
    }

    // icon and value on one line, centred
    function drawBottomField(dc, opt as Number, y as Number) as Void {
        var t = FaceOptions.get(opt) as Number;
        if (t == FaceOptions.DATA_NONE) { return; }
        var txt = FaceData.value(t)[0] as String;
        var w = dc.getTextWidthInPixels(txt, Graphics.FONT_TINY);
        var x = C - (20 + s(4) + w) / 2;
        FaceData.drawIcon(dc, t, x + 10, y);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 20 + s(4), y, Graphics.FONT_TINY, txt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // flat Santa head centred on (cx, cy); m = size (1.0 = about 84 px tall on a 260 px screen)
    function drawSanta(dc, cx as Number, cy as Number, m as Float, happy as Boolean) as Void {
        var f = FaceScale.k * m;
        // beard
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy + p(8, f), p(24, f));
        // face
        dc.setColor(COL_SKIN, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(cx, cy - p(5, f), p(19, f), p(11, f));
        // hat (tip to the right) and white band
        dc.setColor(COL_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts(cx, cy, f, [[-21, -20], [21, -20], [23, -30], [31, -45], [6, -44], [-14, -38]]));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(cx - p(26, f), cy - p(23, f), p(52, f), p(10, f), p(5, f));
        dc.fillCircle(cx + p(31, f), cy - p(45, f), p(6, f));
        // eyes: open or closed
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (happy) {
            dc.fillCircle(cx - p(8, f), cy - p(6, f), p(3, f));
            dc.fillCircle(cx + p(8, f), cy - p(6, f), p(3, f));
        } else {
            dc.setPenWidth(p(2.5, f));
            dc.drawLine(cx - p(12, f), cy - p(6, f), cx - p(4, f), cy - p(6, f));
            dc.drawLine(cx + p(4, f), cy - p(6, f), cx + p(12, f), cy - p(6, f));
            dc.setPenWidth(1);
        }
        // nose
        dc.setColor(COL_NOSE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy + p(2, f), p(4, f));
        // mouth: smile or "o"
        dc.setColor(COL_MOUTH, Graphics.COLOR_TRANSPARENT);
        if (happy) {
            dc.setPenWidth(p(2.5, f));
            dc.drawArc(cx, cy + p(9, f), p(7, f), Graphics.ARC_COUNTER_CLOCKWISE, 200, 340);
            dc.setPenWidth(1);
        } else {
            dc.fillEllipse(cx, cy + p(15, f), p(3, f), p(4, f));
        }
    }

    // ---------- Hat on the time style ----------

    function drawHatStyle(dc, time as String, date as String, count as String?, track as Number) as Void {
        var steps = 0;
        var goal = 10000;
        var act = ActivityMonitor.getInfo();
        if (act != null && act.steps != null) { steps = act.steps as Number; }
        if (act != null && act.stepGoal != null && (act.stepGoal as Number) > 0) { goal = act.stepGoal as Number; }
        drawRing(dc, steps.toFloat() / goal, green, track);

        var font = Graphics.FONT_NUMBER_THAI_HOT;
        if (dc.getTextWidthInPixels(time, font) > s(206)) { font = Graphics.FONT_NUMBER_HOT; }
        var y = s(117);
        dc.setColor(FaceOptions.color(FaceConfig.CORHORAS), Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, y, font, time, CENTRE);
        var x0 = C - dc.getTextWidthInPixels(time, font) / 2;
        var w1 = dc.getTextWidthInPixels(time.substring(0, 1) as String, font);
        drawHat(dc, x0, w1, y - (dc.getFontHeight(font) * 0.34).toNumber());

        dc.setColor(COL_DATE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(167), Graphics.FONT_TINY, date, CENTRE);
        dc.setColor(COL_STEPS_TXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(193), Graphics.FONT_MEDIUM, thousands(steps), CENTRE);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(215), Graphics.FONT_XTINY, txtSteps, CENTRE);
        if (count != null) {
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C, s(233), Graphics.FONT_XTINY, count, CENTRE);
        }
    }

    // Santa hat sitting on the first digit, tilted to the right with its tip falling to the right
    // x0 = left of the digit, w = its width, top = top of the digit
    function drawHat(dc, x0 as Number, w as Number, top as Number) as Void {
        var hw = w / 2 + s(5);      // half width of the white band
        var h = s(10);              // band height
        var cx = x0 + (w * 0.55).toNumber();     // the digit is drawn a little right of its box
        var cy = top + s(7);        // bottom of the band, a little over the digit
        var tip = [hw + s(12), -h - s(12)];
        dc.setColor(COL_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(turn(cx, cy, [[-hw + s(3), -h + 1], [hw - s(3), -h + 1], [hw - s(3), -h - s(10)], tip,
                                     [s(6), -h - s(34)], [-hw + s(5), -h - s(15)]]));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(turn(cx, cy, [[-hw, -h], [hw, -h], [hw, 0], [-hw, 0]]));
        var t = turn(cx, cy, [tip]);
        dc.fillCircle(t[0][0], t[0][1], s(6));
    }

    // points (device pixels, around 0,0) turned 8 degrees clockwise and moved to (cx, cy)
    function turn(cx as Number, cy as Number, a as Array) as Array<Array<Number>> {
        var cs = 0.990;
        var sn = 0.139;
        var out = new Array<Array<Number>>[a.size()];
        for (var i = 0; i < a.size(); i++) {
            var q = a[i] as Array<Number>;
            out[i] = [cx + Math.round(q[0] * cs - q[1] * sn).toNumber(), cy + Math.round(q[0] * sn + q[1] * cs).toNumber()];
        }
        return out;
    }

    // ---------- Shared ----------

    // 250° ring on the edge, open at the bottom, filled clockwise from the bottom-left
    function drawRing(dc, frac as Float, col as Number, track as Number) as Void {
        var r = C - s(7);
        dc.setPenWidth(s(8));
        dc.setColor(track, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(C, C, r, Graphics.ARC_CLOCKWISE, 215, 325);
        if (frac > 1.0) { frac = 1.0; }
        var span = (250 * frac).toNumber();
        if (span >= 1) {
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(C, C, r, Graphics.ARC_CLOCKWISE, 215, FaceData.norm(215 - span));
        }
        dc.setPenWidth(1);
    }

    function battery() as Number {
        return System.getSystemStats().battery.toNumber();
    }

    // days to Christmas; Christmas Eve, Christmas Day and the holidays (26 Dec to 6 Jan) have their own text
    function countdown(info as Gregorian.Info) as String {
        var m = info.month as Number;
        var d = info.day as Number;
        if (m == 12 && d == 24) { return txtEve; }
        if (m == 12 && d == 25) { return txtXmas; }
        if ((m == 12 && d > 25) || (m == 1 && d <= 6)) { return txtHolidays; }
        var y = info.year as Number;
        var today = Gregorian.moment({:year => y, :month => m, :day => d, :hour => 12});
        var xmas = Gregorian.moment({:year => y, :month => 12, :day => 25, :hour => 12});
        var n = Math.round((xmas.value() - today.value()) / 86400.0).toNumber();
        if (n == 1) { return txtDayLeft; }
        return Lang.format(txtDaysLeft, [n.format("%d")]);
    }

    // i-th 3-letter name of a list written as one string ("DOMSEG...")
    function threeLetters(list as String, i as Number) as String {
        return list.substring(i * 3, i * 3 + 3) as String;
    }

    // 6230 -> "6 230"
    function thousands(n as Number) as String {
        if (n < 1000) { return n.format("%d"); }
        return (n / 1000).format("%d") + " " + (n % 1000).format("%03d");
    }

    // Santa drawing helpers: design value -> device pixels at size f
    function p(v as Numeric, f as Float) as Number {
        var r = Math.round(v * f).toNumber();
        return r < 1 ? 1 : r;
    }

    function pts(cx as Number, cy as Number, f as Float, a as Array<Array<Number>>) as Array<Array<Number>> {
        var out = new Array<Array<Number>>[a.size()];
        for (var i = 0; i < a.size(); i++) { out[i] = [cx + Math.round(a[i][0] * f).toNumber(), cy + Math.round(a[i][1] * f).toNumber()]; }
        return out;
    }
}
