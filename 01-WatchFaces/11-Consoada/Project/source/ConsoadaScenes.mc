// Consoada - the five illustrated styles, the sprites and the drawing shared by all the styles
// Author: Ivo Barbosa
//   Christmas night: string of lights, time, date and a scene on the snow; short battery arc on the right
//   Waving Santa: white half with the days to Christmas and a slanted band with a large Santa
//   Analogue: hands over a sky and snow scene
//   Reindeer: Santa with his sack and a reindeer between the data
//   Sleigh: six values around the time, the sleigh pulled by a reindeer below
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

class ConsoadaScenes extends WatchUi.WatchFace {

    var C as Number = 130;          // screen centre (device pixels)
    const COL_WHITE  = 0xFFFFFF;
    const COL_DATE   = 0x55AAFF;
    const COL_YELLOW = 0xFFFF00;
    const COL_RED    = 0xFF0000;
    var green as Number = 0x00AA55;  // battery and steps ring (lighter on the pine green background)
    const COL_STEPS_TXT = 0x55FF55;
    const COL_HEART_TXT = 0xFF5555;  // pure red is hard to read on the wine and grey backgrounds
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
    var txtDaysTo as String = "";
    var txtDayTo as String = "";
    var bg as Number = 0;            // background colour chosen in the settings
    var sprites as Array = [];       // bitmaps of the style in use only
    var loaded as Number = -1;

    const BULBS = [0xFF0000, 0xFFFF00, 0x00FF00, 0x00AAFF, 0xFF55AA];
    const FLAKES = [[52, 48], [78, 30], [104, 52], [170, 34], [196, 74], [30, 96], [62, 82], [222, 104], [148, 64], [40, 142],
                    [214, 146], [92, 104], [172, 108], [26, 120], [234, 128], [120, 22], [66, 160], [196, 168], [108, 148], [154, 138]];
    // places without text in the styles with white flakes
    const FLAKES_ANALOG = [[62, 66], [198, 66], [44, 112], [216, 112], [100, 108], [160, 108], [74, 124], [186, 126]];
    const FLAKES_DEER = [[50, 50], [210, 50], [70, 66], [190, 68], [78, 90], [182, 94], [90, 106], [168, 108], [74, 124], [182, 128]];
    const FLAKES_SLEIGH = [[62, 46], [200, 46], [64, 112], [88, 128], [112, 110], [100, 150], [136, 130], [128, 148], [70, 130], [196, 108]];

    function initialize() {
        WatchFace.initialize();
    }

    // days, months, the 5 battery lines (>75, >50, >25, >10, the rest), countdown texts
    const TEXTS_PT = ["DOMSEGTERQUAQUISEXSÁB", "JANFEVMARABRMAIJUNJULAGOSETOUTNOVDEZ",
        "pronto para a consoada", "aguenta até à consoada", "precisa de um café", "a dormir no trenó", "liga-me ao carregador",
        "faltam $1$ dias", "falta 1 dia", "é amanhã!", "Feliz Natal!", "boas festas",
        "dias até ao Natal", "dia até ao Natal"];
    const TEXTS_EN = ["SUNMONTUEWEDTHUFRISAT", "JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC",
        "ready for Christmas Eve", "will last till Christmas Eve", "needs a coffee", "napping in the sleigh", "plug me in",
        "$1$ days to go", "1 day to go", "it's tomorrow!", "Merry Christmas!", "happy holidays",
        "days to Christmas", "day to Christmas"];

    // design value (260 px screen) -> device pixels
    function s(v as Numeric) as Number { return FaceScale.s(v); }

    // ---------- Style of the day and sprites ----------

    function currentStyle(info as Gregorian.Info) as Number {
        var st = ConsoadaOptions.get(ConsoadaOptions.STYLE);
        if (st != ConsoadaOptions.STYLE_RANDOM) { return st; }
        return dailyStyle(dayNumber(info.year as Number, info.month as Number, info.day as Number));
    }

    // a fixed style for each date, never the one of the day before: the even days are drawn freely and the odd ones
    // avoid both neighbours, so no state has to be stored
    function dailyStyle(n as Number) as Number {
        var st = draw7(n);
        if (n % 2 != 0) {
            while (st == draw7(n - 1) || st == draw7(n + 1)) { st = (st + 1) % 7; }
        }
        return st;
    }

    function draw7(n as Number) as Number {
        return (((n * 1103515245 + 12345) >> 16) & 0x7FFF) % 7;
    }

    function loadSprites(style as Number) as Void {
        if (style == loaded) { return; }
        sprites = [];       // free the previous ones first
        var ids = [[Rez.Drawables.HeadOk, Rez.Drawables.HeadTired], [Rez.Drawables.Hat], [Rez.Drawables.SantaS], [Rez.Drawables.SantaL],
                   [Rez.Drawables.SantaM], [Rez.Drawables.Sack, Rez.Drawables.SantaR, Rez.Drawables.DeerGreen],
                   [Rez.Drawables.SackS, Rez.Drawables.SantaM, Rez.Drawables.Sleigh, Rez.Drawables.DeerBrown]][style] as Array;
        for (var i = 0; i < ids.size(); i++) { sprites.add(WatchUi.loadResource(ids[i])); }
        loaded = style;
    }

    function sprite(dc, i as Number, x as Number, y as Number) as Void {
        dc.drawBitmap(x, y, sprites[i]);
    }

    // icon and value of data type t on one line, centred on xc
    function drawIconValue(dc, t as Number, xc as Number, y as Number, font as Graphics.FontDefinition) as Void {
        drawIconText(dc, t, FaceData.value(t)[0] as String, COL_WHITE, xc, y, font);
    }

    function drawIconText(dc, t as Number, txt as String, col as Number, xc as Number, y as Number, font as Graphics.FontDefinition) as Void {
        var w = dc.getTextWidthInPixels(txt, font);
        var x = xc - (20 + s(4) + w) / 2;
        FaceData.drawIcon(dc, t, x + 10, y);
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 20 + s(4), y, font, txt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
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

    // funny line for a battery level
    function mood(batt as Number) as String {
        return moods[batt > 75 ? 0 : (batt > 50 ? 1 : (batt > 25 ? 2 : (batt > 10 ? 3 : 4)))];
    }

    // text of Christmas Eve, Christmas Day and the holidays (26 Dec to 6 Jan), or null on the other days
    function specialDay(info as Gregorian.Info) as String? {
        var m = info.month as Number;
        var d = info.day as Number;
        if (m == 12 && d == 24) { return txtEve; }
        if (m == 12 && d == 25) { return txtXmas; }
        if ((m == 12 && d > 25) || (m == 1 && d <= 6)) { return txtHolidays; }
        return null;
    }

    // day number of a local date, for the countdown and the style of the day
    function dayNumber(y as Number, m as Number, d as Number) as Number {
        return Gregorian.moment({:year => y, :month => m, :day => d, :hour => 12}).value() / 86400;
    }

    function daysToXmas(info as Gregorian.Info) as Number {
        var y = info.year as Number;
        return dayNumber(y, 12, 25) - dayNumber(y, info.month as Number, info.day as Number);
    }

    function countdown(info as Gregorian.Info) as String {
        var special = specialDay(info);
        if (special != null) { return special; }
        var n = daysToXmas(info);
        return n == 1 ? txtDayLeft : Lang.format(txtDaysLeft, [n.format("%d")]);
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

    function text(dc, x as Number, y as Number, font as Graphics.FontDefinition, txt as String, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, txt, CENTRE);
    }

    // first font of the list whose text fits in w pixels (or the last one)
    function fit(dc, txt as String, w as Number, fonts as Array<Graphics.FontDefinition>) as Graphics.FontDefinition {
        for (var i = 0; i < fonts.size() - 1; i++) {
            if (dc.getTextWidthInPixels(txt, fonts[i]) <= w) { return fonts[i]; }
        }
        return fonts[fonts.size() - 1];
    }

    // temperature of the watch weather in the units of the watch, or null
    function temperature() as String? {
        if (!(Toybox has :Weather)) { return null; }
        var cc = Weather.getCurrentConditions();
        if (cc == null || cc.temperature == null) { return null; }
        var v = cc.temperature as Numeric;
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) { v = v * 1.8 + 32; }
        return Math.round(v).format("%d") + "°";
    }

    // data on white or snow: the icon on a dark disc, the value in black
    function darkField(dc, opt as Number, xc as Number, y as Number, font as Graphics.FontDefinition) as Void {
        var t = FaceOptions.get(opt) as Number;
        if (t == FaceOptions.DATA_NONE) { return; }
        var txt = FaceData.value(t)[0] as String;
        var x = xc - (24 + s(3) + dc.getTextWidthInPixels(txt, font)) / 2;
        dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + 12, y, 12);
        FaceData.drawIcon(dc, t, x + 12, y);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 24 + s(3), y, font, txt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function lightField(dc, opt as Number, xc as Number, y as Number, font as Graphics.FontDefinition) as Void {
        var t = FaceOptions.get(opt) as Number;
        if (t != FaceOptions.DATA_NONE) { drawIconValue(dc, t, xc, y, font); }
    }

    // icon above the value
    function column(dc, t as Number, xc as Number, y as Number) as Void {
        if (t == FaceOptions.DATA_NONE) { return; }
        FaceData.drawIcon(dc, t, xc, y);
        var txt = t == 6 ? battery().format("%d") + "%" : FaceData.value(t)[0] as String;
        text(dc, xc, y + s(18), fit(dc, txt, s(44), [Graphics.FONT_TINY, Graphics.FONT_XTINY]), txt, COL_WHITE);
    }

    // ---------- Scenery ----------

    function flakes(dc, col as Number, at as Array<Array<Number>>) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < at.size(); i++) { dc.fillCircle(s(at[i][0]), s(at[i][1]), i % 3 == 0 ? 2 : 1); }
    }

    // ground: the top of a wide ellipse at design height y
    function snow(dc, y as Number, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(C, s(y + 140), s(200), s(140));
    }

    function moon(dc, x as Number, y as Number, r as Number) as Void {
        dc.setColor(0xFFFFAA, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + r / 2, y - r / 4, r - 1);
    }

    // fir tree (device pixels): x = middle, y = foot
    function tree(dc, x as Number, y as Number, h as Number, col as Number, snowy as Boolean) as Void {
        dc.setColor(0xAA5500, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - h / 16, y - h / 8, h / 8 + 1, h / 8);
        for (var i = 0; i < 3; i++) {
            var top = y - h + i * h / 5;
            var foot = y - h / 8 - (2 - i) * h / 5;
            var w = h * (4 + 2 * i) / 24;
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x, top], [x + w, foot], [x - w, foot]]);
            if (snowy) {
                dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon([[x - w, foot], [x + w, foot], [x + w * 3 / 4, foot - h / 20 - 1], [x - w * 3 / 4, foot - h / 20 - 1]]);
            }
        }
    }

    function star(dc, x as Number, y as Number, r as Number) as Void {
        var q = r / 3;
        dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[x, y - r], [x + q, y - q], [x + r, y], [x + q, y + q], [x, y + r], [x - q, y + q], [x - r, y], [x - q, y - q]]);
    }

    // present with ribbon and bow; (x, y) = bottom-left corner in design values
    function present(dc, x as Number, y as Number, w as Number, h as Number, col as Number, ribbon as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(s(x), s(y - h), s(w), s(h));
        dc.setColor(ribbon, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(s(x + w / 2) - 1, s(y - h), 3, s(h));
        dc.fillCircle(s(x + w / 2) - s(3), s(y - h) - s(2), s(3));
        dc.fillCircle(s(x + w / 2) + s(3), s(y - h) - s(2), s(3));
    }

    // bauble hanging from (x, y0) with its centre at y (design values)
    function bauble(dc, x as Number, y0 as Number, y as Number, col as Number) as Void {
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(s(x), s(y0), s(x), s(y));
        dc.fillRectangle(s(x) - s(2), s(y - 9), s(4) + 1, s(3));
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(s(x), s(y), s(7));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(s(x - 2), s(y - 2), s(2));
    }

    // sleigh with two reindeer as a small silhouette; (x, y) = top-left (device pixels)
    function sleighShadow(dc, x as Number, y as Number) as Void {
        dc.setColor(0xFFFFAA, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 2; i++) {
            var a = x + s(34 - i * 15);
            dc.fillEllipse(a, y + s(6), s(5), s(2));
            dc.fillPolygon([[a + s(3), y + s(6)], [a + s(6), y], [a + s(10), y + s(2)], [a + s(6), y + s(4)]]);
            dc.drawLine(a + s(6), y, a + s(4), y - s(4));
            dc.drawLine(a - s(4), y + s(7), a - s(6), y + s(12));
            dc.drawLine(a + s(4), y + s(7), a + s(6), y + s(12));
        }
        dc.drawLine(x + s(10), y + s(8), x + s(34), y + s(6));
        dc.fillPolygon([[x - s(6), y + s(2)], [x - s(2), y + s(6)], [x + s(8), y + s(6)], [x + s(6), y + s(12)], [x - s(5), y + s(12)]]);
        dc.drawLine(x - s(7), y + s(15), x + s(10), y + s(15));
    }

    function snowman(dc, x as Number, y as Number, r as Number) as Void {
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y - r, r + 1);
        dc.fillCircle(x, y - r * 5 / 2, r * 2 / 3 + 1);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y - r, r);
        dc.fillCircle(x, y - r * 5 / 2, r * 2 / 3);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - r / 2, y - r * 4, r + 1, r);
        dc.fillRectangle(x - r, y - r * 3 - 1, 2 * r + 1, 2);
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y - r * 5 / 2, r * 2 / 3, 2);
    }

    // ---------- Christmas night ----------

    function drawNightStyle(dc, time as String, date as String, count as String?, even as Boolean, track as Number) as Void {
        // string of lights
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawArc(C, C, s(117), Graphics.ARC_CLOCKWISE, 152, 28);
        dc.setPenWidth(1);
        bauble(dc, 68, 30, 47, COL_RED);
        bauble(dc, 94, 18, 37, 0x00AAFF);
        bauble(dc, 166, 18, 37, 0x00FF00);
        bauble(dc, 192, 30, 47, 0xFFAA00);
        for (var i = 0; i < 11; i++) {
            var a = Math.toRadians(30 + i * 12);
            dc.setColor(BULBS[i % 5], Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(C + Math.round(s(117) * Math.cos(a)).toNumber(), C - Math.round(s(117) * Math.sin(a)).toNumber(), s(4));
        }
        // short battery arc on the right, filled upwards
        var batt = battery();
        dc.setPenWidth(s(7));
        dc.setColor(track, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(C, C, C - s(8), Graphics.ARC_COUNTER_CLOCKWISE, 340, 20);
        if (batt > 2) {
            dc.setColor(batt > 50 ? green : (batt > 20 ? 0xFFAA00 : COL_RED), Graphics.COLOR_TRANSPARENT);
            dc.drawArc(C, C, C - s(8), Graphics.ARC_COUNTER_CLOCKWISE, 340, FaceData.norm(340 + 40 * batt / 100));
        }
        dc.setPenWidth(1);

        var temp = temperature();
        if (temp != null) { text(dc, C, s(36), Graphics.FONT_XTINY, temp, COL_WHITE); }
        text(dc, C, s(75), fit(dc, time, s(160), [Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD]), time, FaceOptions.color(FaceConfig.CORHORAS));
        text(dc, C, s(104), Graphics.FONT_XTINY, date, COL_DATE);
        lightField(dc, FaceConfig.DADODIR, C - s(42), s(122), Graphics.FONT_XTINY);
        lightField(dc, FaceConfig.DADOBAIXO, C + s(42), s(122), Graphics.FONT_XTINY);
        // the countdown and the funny line take turns, a minute each
        text(dc, C, s(140), Graphics.FONT_XTINY, count != null && even ? count : mood(batt), COL_YELLOW);

        snow(dc, 200, COL_WHITE);
        tree(dc, s(42), s(208), s(34), 0x00AA55, false);
        tree(dc, s(62), s(205), s(26), 0x00AA55, false);
        tree(dc, s(194), s(214), s(52), 0x55AA55, true);
        star(dc, s(194), s(160), s(6));
        sprite(dc, 0, s(108), s(153));
        present(dc, 72, 214, 14, 11, COL_RED, COL_YELLOW);
        present(dc, 89, 216, 15, 14, 0x00AAFF, COL_WHITE);
        present(dc, 156, 216, 13, 11, 0xAA00AA, COL_YELLOW);
        darkField(dc, FaceConfig.DADOESQ, C, s(230), Graphics.FONT_TINY);
    }

    // ---------- Waving Santa ----------

    function drawWavingStyle(dc, time as String, count as String?, info as Gregorian.Info) as Void {
        dc.setColor(COL_WHITE, COL_WHITE);
        dc.clear();
        dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[s(168), 0], [2 * C, 0], [2 * C, 2 * C], [s(126), 2 * C]]);
        bauble(dc, 66, 0, 38, COL_RED);
        bauble(dc, 88, 0, 30, 0x00AA55);
        bauble(dc, 110, 0, 40, 0xFFAA00);

        var temp = temperature();
        text(dc, s(82), s(59), Graphics.FONT_TINY, battery().format("%d") + "%" + (temp != null ? "  " + temp : ""), 0x005500);
        var hc = FaceOptions.color(FaceConfig.CORHORAS) as Number;
        if (hc == COL_WHITE) { hc = Graphics.COLOR_BLACK; }     // the default white would not show on white
        text(dc, s(78), s(86), fit(dc, time, s(124), [Graphics.FONT_NUMBER_MILD, Graphics.FONT_LARGE]), time, hc);
        darkField(dc, FaceConfig.DADODIR, s(72), s(112), Graphics.FONT_XTINY);
        darkField(dc, FaceConfig.DADOBAIXO, s(72), s(138), Graphics.FONT_XTINY);
        if (count != null) {
            if (specialDay(info) != null) {
                text(dc, s(74), s(172), fit(dc, count, s(125), [Graphics.FONT_MEDIUM, Graphics.FONT_TINY, Graphics.FONT_XTINY]), count, COL_RED);
            } else {
                var n = daysToXmas(info);
                text(dc, s(74), s(166), Graphics.FONT_NUMBER_MILD, n.format("%d"), COL_RED);
                text(dc, s(76), s(188), Graphics.FONT_XTINY, n == 1 ? txtDayTo : txtDaysTo, Graphics.COLOR_BLACK);
            }
        }
        present(dc, 56, 220, 18, 13, COL_RED, COL_YELLOW);
        present(dc, 78, 223, 18, 16, 0x00AA55, COL_RED);
        present(dc, 100, 223, 16, 12, 0x00AAFF, COL_WHITE);
        tree(dc, s(150), s(242), s(28), 0x55AA55, true);
        sprite(dc, 0, s(138), s(50));
        var t = FaceOptions.get(FaceConfig.DADOESQ) as Number;
        if (t != FaceOptions.DATA_NONE) {
            drawIconValue(dc, t, s(186), s(212), fit(dc, FaceData.value(t)[0] as String, s(50), [Graphics.FONT_TINY, Graphics.FONT_XTINY]));
        }
    }

    // ---------- Analogue ----------

    function drawAnalogStyle(dc, clock as System.ClockTime, date as String, count as String?) as Void {
        flakes(dc, COL_WHITE, FLAKES_ANALOG);
        tree(dc, s(122), s(158), s(26), COL_WHITE, false);
        snow(dc, 151, COL_WHITE);
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6);
            var sn = Math.sin(a);
            var cs = -Math.cos(a);
            var r1 = C - (i % 5 == 0 ? s(11) : s(7));
            var x = C + r1 * sn;
            var y = C + r1 * cs;
            dc.setColor(onSnow(x, y) ? bg : COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(i % 5 == 0 ? 3 : 1);
            dc.drawLine(x, y, C + (C - s(3)) * sn, C + (C - s(3)) * cs);
            if (i % 5 == 0) {
                var tx = C + Math.round(s(107) * sn).toNumber();
                var ty = C + Math.round(s(107) * cs).toNumber();
                text(dc, tx, ty, Graphics.FONT_XTINY, (i == 0 ? 12 : i / 5).format("%d"), onSnow(tx, ty) ? bg : COL_WHITE);
            }
        }
        dc.setPenWidth(1);
        text(dc, C, s(46), Graphics.FONT_XTINY, date, COL_DATE);
        if (count != null) { text(dc, C, s(64), Graphics.FONT_XTINY, count, COL_YELLOW); }
        lightField(dc, FaceConfig.DADODIR, C - s(44), s(86), Graphics.FONT_XTINY);
        lightField(dc, FaceConfig.DADOBAIXO, C + s(44), s(86), Graphics.FONT_XTINY);

        sprite(dc, 0, s(48), s(127));
        snowman(dc, s(112), s(194), s(8));
        snowman(dc, s(152), s(200), s(9));
        tree(dc, s(190), s(202), s(58), 0x55AA55, true);
        darkField(dc, FaceConfig.DADOESQ, C, s(214), Graphics.FONT_XTINY);

        hand(dc, Math.toRadians((clock.hour % 12) * 30 + clock.min * 0.5), 56, 5);
        hand(dc, Math.toRadians(clock.min * 6), 90, 4);
        dc.setColor(COL_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(C, C, s(5));
    }

    function onSnow(x as Numeric, y as Numeric) as Boolean {
        var dx = (x - C) / (200.0 * FaceScale.k);
        var dy = (y - s(291)) / (140.0 * FaceScale.k);
        return dx * dx + dy * dy <= 1.0;
    }

    // pointed hand in the hour colour with a black outline
    function hand(dc, a as Decimal, len as Number, half as Number) as Void {
        for (var o = 2; o >= 0; o -= 2) {
            dc.setColor(o > 0 ? Graphics.COLOR_BLACK : FaceOptions.color(FaceConfig.CORHORAS), Graphics.COLOR_TRANSPARENT);
            var w = s(half) + o;
            var q = [[-w, s(12) + o], [w, s(12) + o], [w, -s(len - 10)], [0, -s(len) - 2 * o], [-w, -s(len - 10)]];
            for (var i = 0; i < 5; i++) {
                var px = q[i][0];
                var py = q[i][1];
                q[i] = [C + Math.round(px * Math.cos(a) - py * Math.sin(a)).toNumber(),
                        C + Math.round(px * Math.sin(a) + py * Math.cos(a)).toNumber()];
            }
            dc.fillPolygon(q);
        }
    }

    // ---------- Reindeer ----------

    function drawDeerStyle(dc, time as String, date as String, count as String?, track as Number) as Void {
        flakes(dc, COL_WHITE, FLAKES_DEER);
        tree(dc, s(30), s(206), s(46), track, false);
        tree(dc, s(58), s(204), s(60), track, false);
        tree(dc, s(206), s(204), s(60), track, false);
        tree(dc, s(234), s(206), s(44), track, false);
        snow(dc, 197, 0xAAAAFF);
        text(dc, C, s(44), fit(dc, time, s(160), [Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD]), time, FaceOptions.color(FaceConfig.CORHORAS));
        text(dc, C, s(74), Graphics.FONT_XTINY, date, COL_DATE);
        column(dc, FaceOptions.get(FaceConfig.DADOESQ), s(42), s(80));
        column(dc, 6, s(42), s(117));
        column(dc, FaceOptions.get(FaceConfig.DADOBAIXO), s(218), s(80));
        column(dc, FaceOptions.get(FaceConfig.DADODIR), s(218), s(117));
        sprite(dc, 0, s(70), s(146));
        sprite(dc, 2, s(141), s(146));
        sprite(dc, 1, s(86), s(108));
        present(dc, 44, 210, 16, 13, COL_RED, COL_YELLOW);
        present(dc, 63, 213, 18, 16, 0x00AA55, COL_WHITE);
        if (count != null) { text(dc, C, s(227), Graphics.FONT_TINY, count, bg); }
        else { text(dc, C, s(220), Graphics.FONT_XTINY, mood(battery()), bg); }
    }

    // ---------- Sleigh ----------

    function drawSleighStyle(dc, time as String, date as String, count as String?, info as Gregorian.Info) as Void {
        flakes(dc, COL_WHITE, FLAKES_SLEIGH);
        lightField(dc, FaceConfig.DADODIR, C - s(36), s(28), Graphics.FONT_XTINY);
        drawIconText(dc, 6, battery().format("%d") + "%", COL_WHITE, C + s(40), s(28), Graphics.FONT_XTINY);
        text(dc, C, s(46), Graphics.FONT_XTINY, date, COL_DATE);
        text(dc, C, s(78), fit(dc, time, s(146), [Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD]), time, FaceOptions.color(FaceConfig.CORHORAS));
        column(dc, FaceOptions.get(FaceConfig.DADOESQ), s(38), s(72));
        column(dc, FaceOptions.get(FaceConfig.DADOBAIXO), 2 * C - s(38), s(72));
        var temp = temperature();
        if (temp != null) { text(dc, s(36), s(112), Graphics.FONT_TINY, temp, COL_WHITE); }
        var special = specialDay(info);
        if (count != null && special == null) {
            star(dc, s(204), s(112), s(5));
            text(dc, s(230), s(112), Graphics.FONT_TINY, daysToXmas(info).format("%d"), COL_YELLOW);
        }

        snow(dc, 198, COL_WHITE);
        sprite(dc, 0, s(192), s(134));
        sprite(dc, 1, s(148), s(112));
        sprite(dc, 2, s(128), s(156));
        sprite(dc, 3, s(34), s(130));
        // golden rope with lights, from the reindeer to the sleigh
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(s(62), s(168), s(96), s(180));
        dc.drawLine(s(96), s(180), s(138), s(176));
        dc.setPenWidth(1);
        var ry = [171, 176, 180, 179, 177];
        for (var i = 0; i < 5; i++) {
            dc.setColor(BULBS[i], Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(s(70 + i * 15), s(ry[i]), s(3));
        }
        if (count != null && special != null) { text(dc, C, s(222), Graphics.FONT_TINY, special, COL_RED); }
        else { text(dc, C, s(219), Graphics.FONT_XTINY, mood(battery()), bg); }
    }
}
