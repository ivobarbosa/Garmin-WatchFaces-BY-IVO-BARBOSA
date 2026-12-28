// Consoada - Christmas watch face (MIP 240/260/280 px), two styles chosen in the settings
// Author: Ivo Barbosa
//
// Layout (designed at 260 px, every coordinate goes through s()). This file: choice of the style and the first two styles;
// the other five, the sprites and the shared drawing are in ConsoadaScenes.mc
//   Santa Claus: ring = watch battery; time and date; illustrated Santa who smiles above 30 % and sleeps below;
//                a data field on each side and one under it; battery % with a short funny line; days to Christmas
//   Hat on the time: ring = steps goal; very large time with a Santa hat on the first digit; date, the 3 data fields
//                and, on the snow, the funny line and the days to Christmas
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class ConsoadaView extends ConsoadaScenes {

    function initialize() {
        ConsoadaScenes.initialize();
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
        txtDaysTo = t[12];
        txtDayTo = t[13];
    }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var bgI = ConsoadaOptions.get(ConsoadaOptions.BACKGROUND);
        dc.setColor(ConsoadaOptions.BG_VALUES[bgI], ConsoadaOptions.BG_VALUES[bgI]);
        dc.clear();

        var clock = System.getClockTime();
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var style = currentStyle(info);
        loadSprites(style);
        var date = threeLetters(days, (info.day_of_week as Number) - 1) + " " + (info.day as Number).format("%d") + " "
                   + threeLetters(months, (info.month as Number) - 1);
        var time = FaceHourFont.hourText(clock) + ":" + clock.min.format("%02d");
        var count = ConsoadaOptions.get(ConsoadaOptions.COUNTDOWN) == 0 ? countdown(info) : null;
        var track = ConsoadaOptions.TRACKS[bgI];
        green = bgI == 2 ? 0x55FF55 : 0x00AA55;

        bg = ConsoadaOptions.BG_VALUES[bgI];
        if (style == 0) { drawSantaStyle(dc, time, date, count, track); }
        else if (style == 1) { drawHatStyle(dc, time, date, count, track); }
        else if (style == 2) { drawNightStyle(dc, time, date, count, clock.min % 2 == 0, track); }
        else if (style == 3) { drawWavingStyle(dc, time, count, info); }
        else if (style == 4) { drawAnalogStyle(dc, clock, date, count); }
        else if (style == 5) { drawDeerStyle(dc, time, date, count, track); }
        else { drawSleighStyle(dc, time, date, count, info); }
    }

    // ---------- Santa Claus style ----------

    function drawSantaStyle(dc, time as String, date as String, count as String?, track as Number) as Void {
        var batt = battery();
        var col = batt > 50 ? green : (batt > 20 ? 0xFFAA00 : COL_RED);
        drawRing(dc, batt / 100.0, col, track);

        var font = dc.getTextWidthInPixels(time, Graphics.FONT_NUMBER_MEDIUM) <= s(160) ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD;
        dc.setColor(FaceOptions.color(FaceConfig.CORHORAS), Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(46), font, time, CENTRE);
        dc.setColor(COL_DATE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(76), Graphics.FONT_XTINY, date, CENTRE);

        sprite(dc, batt > 30 ? 0 : 1, C - s(48), s(84));

        // data fields: on each side of the head and under it
        drawSideField(dc, FaceConfig.DADOESQ, s(56));
        drawSideField(dc, FaceConfig.DADODIR, 2 * C - s(56));
        var low = FaceOptions.get(FaceConfig.DADOBAIXO) as Number;
        if (low != FaceOptions.DATA_NONE) { drawIconValue(dc, low, C, s(175), Graphics.FONT_TINY); }

        // battery %, funny line and days to Christmas
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(194), Graphics.FONT_TINY, batt.format("%d") + "%", CENTRE);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(213), Graphics.FONT_XTINY, mood(batt), CENTRE);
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
        // small label under the value, in a colour that stands out on the chosen background
        var pt = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR;
        var names = pt ? ["PASSOS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALTITUDE", "BATERIA", "ANDARES", "MIN INT", "DIST.", "NOTIF.", "SOLAR"]
                       : ["STEPS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALTITUDE", "BATTERY", "FLOORS", "INT MIN", "DIST.", "NOTIF.", "SOLAR"];
        dc.setColor(bg == 0x555555 ? COL_WHITE : 0xAAAAFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, s(160), Graphics.FONT_XTINY, names[t], CENTRE);
    }

    // ---------- Hat on the time style ----------

    function drawHatStyle(dc, time as String, date as String, count as String?, track as Number) as Void {
        var steps = 0;
        var goal = 10000;
        var act = ActivityMonitor.getInfo();
        if (act != null && act.steps != null) { steps = act.steps as Number; }
        if (act != null && act.stepGoal != null && (act.stepGoal as Number) > 0) { goal = act.stepGoal as Number; }
        drawRing(dc, steps.toFloat() / goal, green, track);

        // snowy night: flakes, moon, sleigh and the ground that carries the last two lines
        flakes(dc, track, FLAKES);
        moon(dc, C, s(32), s(11));
        sleighShadow(dc, s(160), s(52));
        tree(dc, s(50), s(214), s(24), 0x00AA55, false);
        tree(dc, s(210), s(214), s(24), 0x00AA55, false);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(C, s(350), s(400), s(140));      // flatter ground than snow(): the funny line has to fit on it

        var font = Graphics.FONT_NUMBER_THAI_HOT;
        if (dc.getTextWidthInPixels(time, font) > s(206)) { font = Graphics.FONT_NUMBER_HOT; }
        var y = s(117);
        dc.setColor(FaceOptions.color(FaceConfig.CORHORAS), Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, y, font, time, CENTRE);
        var x0 = C - dc.getTextWidthInPixels(time, font) / 2;
        var w1 = dc.getTextWidthInPixels(time.substring(0, 1) as String, font);
        // hat sprite (turned 14 degrees) with the middle of its band on the top of the first digit
        sprite(dc, 0, x0 + (w1 * 0.55).toNumber() - s(28), y - (dc.getFontHeight(font) * 0.34).toNumber() - s(41));

        dc.setColor(COL_DATE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(156), Graphics.FONT_TINY, date, CENTRE);

        // left and right data side by side; alone, a field goes to the centre
        var left = FaceOptions.get(FaceConfig.DADOESQ) as Number;
        var right = FaceOptions.get(FaceConfig.DADODIR) as Number;
        var off = (left == FaceOptions.DATA_NONE || right == FaceOptions.DATA_NONE) ? 0 : s(47);
        // both in the smaller font when one of them is wide (e.g. "23.4km")
        var small = dc.getTextWidthInPixels(FaceData.value(left)[0] as String, Graphics.FONT_TINY) > s(56)
                    || dc.getTextWidthInPixels(FaceData.value(right)[0] as String, Graphics.FONT_TINY) > s(56);
        var sideFont = small ? Graphics.FONT_XTINY : Graphics.FONT_TINY;
        if (left != FaceOptions.DATA_NONE) { drawIconValue(dc, left, C - off, s(176), sideFont); }
        if (right != FaceOptions.DATA_NONE) { drawIconValue(dc, right, C + off, s(176), sideFont); }

        // bottom data: large value with its icon
        var low = FaceOptions.get(FaceConfig.DADOBAIXO) as Number;
        if (low != FaceOptions.DATA_NONE) {
            var txt = low == 0 ? thousands(steps) : FaceData.value(low)[0] as String;
            var lowCol = low == 0 ? COL_STEPS_TXT : (low == 1 ? COL_HEART_TXT : FaceData.DATA_COLORS[low]);
            drawIconText(dc, low, txt, lowCol, C, s(197), Graphics.FONT_MEDIUM);
        }

        // funny line of the battery, as in the Santa style
        dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(221), Graphics.FONT_XTINY, mood(battery()), CENTRE);
        if (count != null) {
            dc.setColor(COL_RED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(C, s(237), Graphics.FONT_XTINY, count, CENTRE);
        }
    }
}
