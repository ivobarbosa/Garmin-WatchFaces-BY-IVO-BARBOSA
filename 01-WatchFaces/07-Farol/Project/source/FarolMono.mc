// Farol for the Instinct watches: 1-bit black and white screen (176x176, 166x166, 163x156) with a round window
// Author: Ivo Barbosa
//
// Same layout as the colour version (FarolView.mc), with the smallest changes the screen asks for:
//   - the top arc moves into the round window, with its icon and value
//   - row 1 stays left of the window: next sunrise/sunset and temperature
//   - hours cut by two bands and minutes solid, with the lighthouse as the colon; status icons on the left; notifications and seconds on the right
//   - row 2 with the icons at the outer sides, bottom value and 10 segments along the edge
//   - what is grey in the colour version is drawn with every other pixel
// Only the Instinct builds have this class (monkey.jungle); the other watches use FarolView.mc.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

(:mono)
class FarolView extends WatchUi.WatchFace {
    const WHITE = Graphics.COLOR_WHITE;
    const BLACK = Graphics.COLOR_BLACK;
    const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    const CENTRE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    var k as Float = 1.0;        // design (176 px) -> device pixels
    var C as Number = 88;        // centre of the main screen
    var wx as Number = 144;      // round window: centre and radius
    var wy as Number = 32;
    var wr as Number = 31;
    var hourFont as FaceHourFont;
    var awake = true;            // seconds only with the wrist raised

    // values recalculated only every 10 minutes (or when the shown sun event has passed)
    var lastSlow as Number = -100;
    var sunTxt as String = "--";
    var sunUp as Boolean = true;
    var sunAt as Number? = null;
    var tempTxt as String = "--";

    var days as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        // the Instinct 2S is wider than high (163x156): the main screen is the 156 px square on the left
        k = dc.getHeight() / 176.0;
        C = dc.getHeight() / 2;
        FaceScale.init(dc);
        if (WatchUi has :getSubscreen) {
            var b = WatchUi.getSubscreen();
            if (b != null) {
                wr = b.width / 2;
                wx = b.x + wr;
                wy = b.y + b.height / 2;
            }
        }
    }

    function s(v as Numeric) as Number { return Math.round(v * k).toNumber(); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        var clock = System.getClockTime();
        var nowMin = clock.hour * 60 + clock.min;
        var at = sunAt;
        if (at != null && Time.now().value() >= at) { lastSlow = -100; }
        if (nowMin < lastSlow || nowMin - lastSlow >= 10) {
            updateSun();
            updateTemperature();
            lastSlow = nowMin;
        }

        dc.setColor(BLACK, BLACK);
        dc.clear();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);

        drawWindow(dc);
        drawBottomArc(dc);

        // ---- Thin lines above and below the time, as in the colour version ----
        var x0 = C - s(64);
        var w = 2 * s(64);
        dc.fillRectangle(x0, s(67), w, 1);
        dc.fillRectangle(x0, s(121), s(118), 1);      // ends before the seconds

        // ---- Date, left of the window ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.drawText(x0 + s(41), s(18), Graphics.FONT_MEDIUM, days[(info.day_of_week as Number) - 1] + " " + (info.day as Number).format("%d"), CENTRE);

        drawRow1(dc, x0);
        drawTime(dc, clock);
        drawStatus(dc);

        // ---- Row 2: icons at the outer sides, values centred in their cells ----
        drawCell(dc, FarolOptions.row(2), C - s(76), C - s(34), s(133));
        drawCell(dc, FarolOptions.row(3), C + s(76), C + s(31), s(133));

        // ---- Value of the bottom arc (battery when the arc is off) ----
        var t = FaceOptions.arcData(FaceConfig.ARCOBAIXO) as Number;
        if (t == FaceOptions.DATA_NONE) { t = 6; }
        var txt = FaceData.value(t)[0] as String;
        var bx = C - (dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY) + 18) / 2;
        icon(dc, t, bx + 6, s(155));
        dc.drawText(bx + 18, s(155), Graphics.FONT_XTINY, txt, LEFT);
    }

    // grey on a black and white screen: every other pixel of the area back to black
    function grey(dc, x as Number, y as Number, w as Number, h as Number) as Void {
        dc.setPenWidth(1);
        dc.setClip(x, y, w, h);
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        // diagonals on even positions of the screen, so that neighbouring areas match
        var d0 = x - (y + h);
        if (d0 % 2 != 0) { d0 -= 1; }
        for (var d = d0; d < x + w - y; d += 2) { dc.drawLine(y + d - 1, y - 1, y + h + d, y + h); }
        dc.clearClip();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
    }

    // round window = the top arc of the colour version: level and remaining part (grey), with icon and value
    function drawWindow(dc) as Void {
        var t = FaceOptions.arcData(FaceConfig.ARCOCIMA) as Number;
        if (t == FaceOptions.DATA_NONE) { return; }
        var v = FaceData.value(t);
        var f = v[1] as Float?;
        var fill = f == null ? 0 : (f * 360).toNumber();
        if (fill > 360) { fill = 360; }
        // thinner ring and text a little higher on the smaller screens, so that 4 characters stay clear of the ring
        var pen = k < 1.0 ? 4 : 5;
        var r = k < 1.0 ? wr - 3 : wr - 4;
        dc.setPenWidth(pen);
        if (fill < 360) {
            dc.drawCircle(wx, wy, r);
            grey(dc, wx - wr, wy - wr, 2 * wr, 2 * wr);
            dc.setPenWidth(pen);
            if (fill >= 6) { dc.drawArc(wx, wy, r, Graphics.ARC_CLOCKWISE, 90, FaceData.norm(90 - fill)); }
        } else {
            dc.drawCircle(wx, wy, r);
        }
        dc.setPenWidth(1);
        // the lightning bolt of Body Battery reads as the watch battery in black and white: a person instead
        if (t == 2) { drawPerson(dc, wx, wy - s(11)); }
        else { icon(dc, t, wx, wy - s(k < 1.0 ? 12 : 11)); }
        // goal-based data can be long ("28456"): the window has room for 4 characters
        var txt = v[0] as String;
        if (txt.length() > 4 && f != null) { txt = (f * 100).toNumber().format("%d") + "%"; }
        var font = Graphics.FONT_MEDIUM;
        if (dc.getTextWidthInPixels(txt, font) > 2 * wr - s(31)) { font = Graphics.FONT_XTINY; }
        dc.drawText(wx, wy + s(k < 1.0 && font == Graphics.FONT_XTINY ? 5 : 8), font, txt, CENTRE);
    }

    // bottom: 10 segments from left to right (Garmin angles 230 -> 310), the empty ones in grey
    function drawBottomArc(dc) as Void {
        var t = FaceOptions.arcData(FaceConfig.ARCOBAIXO) as Number;
        if (t == FaceOptions.DATA_NONE) { return; }
        var lit = steps10(FaceData.value(t)[1] as Float?);
        var r = C - 3;
        dc.setPenWidth(4);
        for (var i = lit; i < 10; i++) { segment(dc, r, i); }
        if (lit < 10) { grey(dc, C - r, C + r / 2, 2 * r, C - r / 2); }
        dc.setPenWidth(4);
        for (var i = 0; i < lit; i++) { segment(dc, r, i); }
        dc.setPenWidth(1);
    }

    function segment(dc, r as Number, i as Number) as Void {
        dc.drawArc(C, C, r, Graphics.ARC_COUNTER_CLOCKWISE, 230 + 8 * i + 1, 230 + 8 * i + 7);
    }

    // row 1, left of the window: icon and value, divider, temperature
    function drawRow1(dc, x0 as Number) as Void {
        var y = s(50);
        var x = C - s(76) + 11;
        var o = FarolOptions.row(0);
        if (o != FarolOptions.ROW_NONE) {
            rowIcon(dc, o, C - s(76), y);
            var txt = rowText(o);
            // a distance next to the temperature loses its decimals when both do not fit left of the window
            var dot = txt.find(".");
            if (dot != null && FarolOptions.row(1) == FarolOptions.ROW_TEMP
                && x + dc.getTextWidthInPixels(txt + tempTxt, Graphics.FONT_XTINY) + 6 > x0 + s(80)) {
                txt = txt.substring(0, dot) + "km";
            }
            dc.drawText(x, y, Graphics.FONT_XTINY, txt, LEFT);
            x += dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY);
        }
        if (FarolOptions.row(1) != FarolOptions.ROW_TEMP) { return; }
        var end = x0 + s(80);
        var dx = x + 3 > x0 + s(44) ? x + 3 : x0 + s(44);
        if (o != FarolOptions.ROW_NONE) { dc.fillRectangle(dx, s(42), 1, s(16)); }
        dc.drawText((dx + end) / 2 + 1, y, Graphics.FONT_XTINY, tempTxt, CENTRE);
    }

    // hours (optionally with bands) and minutes between the status icons and the notifications
    function drawTime(dc, clock) as Void {
        var y = s(94);
        var letra = FaceOptions.get(FaceConfig.LETRAHORA) as Number;
        var f = hourFont.get(letra);
        var hh = FaceHourFont.hourText(clock);
        var mn = clock.min.format("%02d");
        var wH = dc.getTextWidthInPixels(hh, f);
        // between hours and minutes: the lighthouse, 9 px wide, with 3 px of air on each side (2 px on the smallest screen)
        var gap = k < 0.9 ? 6 : 7;
        var x = C - s(7) - (wH + 2 * gap + 1 + dc.getTextWidthInPixels(mn, f)) / 2;
        // the digits of the system font sit low in their line: up, so that they are level with the lighthouse
        var fy = letra == 1 ? y - (k < 1.0 ? 4 : 2) : y;
        dc.drawText(x, fy, f, hh, LEFT);
        if (FarolOptions.hatch()) { hatch(dc, x, wH, y); }
        x += wH + gap;
        drawLighthouse(dc, x, y);
        dc.drawText(x + 1 + gap, fy, f, mn, LEFT);

        // bell, notification box (filled when there are notifications) and seconds
        var cx = C + s(69);
        var n = System.getDeviceSettings().notificationCount;
        var txt = n > 99 ? "99" : n.format("%d");
        var bw = dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY) + 6;
        var bh = k < 1.0 ? 15 : 17;
        if (bw < bh) { bw = bh; }
        var by = s(94) + 1;
        dc.fillCircle(cx, by - 17, 3);
        dc.fillRectangle(cx - 3, by - 17, 7, 4);
        dc.fillRectangle(cx - 5, by - 13, 11, 2);
        dc.fillRectangle(cx - 1, by - 10, 3, 1);
        if (n > 0) {
            dc.fillRoundedRectangle(cx - bw / 2, by - bh / 2, bw, bh, 3);
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        } else {
            dc.drawRoundedRectangle(cx - bw / 2, by - bh / 2, bw, bh, 3);
        }
        dc.drawText(cx, by - 1, Graphics.FONT_XTINY, txt, CENTRE);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        if (awake) { dc.drawText(cx, by + (bh + 14) / 2, Graphics.FONT_XTINY, clock.sec.format("%02d"), CENTRE); }
    }

    // Bluetooth, Do Not Disturb and alarm left of the time: white when on, grey when off
    function drawStatus(dc) as Void {
        var set = System.getDeviceSettings();
        var x = C - s(76);
        var y = s(94);
        dc.setPenWidth(2);
        dc.drawLine(x - 4, y - 21, x + 3, y - 14);
        dc.drawLine(x + 3, y - 14, x, y - 11);
        dc.drawLine(x, y - 11, x, y - 24);
        dc.drawLine(x, y - 24, x + 3, y - 21);
        dc.drawLine(x + 3, y - 21, x - 4, y - 14);
        dc.setPenWidth(1);
        if (!set.phoneConnected) { grey(dc, x - 7, y - 26, 15, 17); }
        dc.fillCircle(x, y, 6);
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + 4, y - 3, 5);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        if (!((set has :doNotDisturb) && set.doNotDisturb)) { grey(dc, x - 7, y - 7, 15, 15); }
        dc.setPenWidth(2);
        var a = y + s(18);
        dc.drawCircle(x, a, 5);
        dc.setPenWidth(1);
        dc.drawLine(x, a - 3, x, a);
        dc.drawLine(x, a, x + 3, a);
        dc.fillCircle(x - 5, a - 6, 2);
        dc.fillCircle(x + 5, a - 6, 2);
        if (set.alarmCount == 0) { grey(dc, x - 8, a - 9, 17, 17); }
    }

    // two horizontal bands through the hour digits
    function hatch(dc, x0 as Number, w as Number, yc as Number) as Void {
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x0, yc - s(8), w, 2);
        dc.fillRectangle(x0, yc + s(7), w, 2);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
    }

    // the colon: roof, lamp, gallery and a tower in bands
    function drawLighthouse(dc, x as Number, y as Number) as Void {
        dc.fillPolygon([[x - 4, y - s(15)], [x, y - s(21)], [x + 4, y - s(15)]]);
        dc.fillRectangle(x - 2, y - s(13), 5, 5);
        dc.fillRectangle(x - 4, y - s(7), 9, 1);
        dc.fillRectangle(x - 2, y - s(4), 5, s(7));
        dc.fillRectangle(x - 3, y + s(5), 7, s(7));
        dc.fillRectangle(x - 4, y + s(14), 9, s(7));
    }

    // number of lit segments out of 10
    function steps10(f as Float?) as Number {
        if (f == null) { return 0; }
        var n = (f * 10 + 0.5).toNumber();
        if (n == 0 && f > 0.0) { return 1; }
        return n > 10 ? 10 : n;
    }

    // ---------- Values ----------

    // text of a row option (see FarolOptions)
    function rowText(o as Number) as String {
        if (o == FarolOptions.ROW_SUN) { return sunTxt; }
        if (o == FarolOptions.ROW_TEMP) { return tempTxt; }
        return FaceData.value(o - 2)[0] as String;
    }

    // icon at the outer side, value centred in its cell; heart rate also gets its unit
    function drawCell(dc, o as Number, ix as Number, cx as Number, y as Number) as Void {
        if (o == FarolOptions.ROW_NONE) { return; }
        rowIcon(dc, o, ix, y);
        var txt = rowText(o);
        var w = dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY);
        var unit = o - 2 == 1 ? "bpm" : "";
        var x = cx - (unit.length() > 0 ? w + 3 + dc.getTextWidthInPixels(unit, Graphics.FONT_XTINY) : w) / 2;
        dc.drawText(x, y, Graphics.FONT_XTINY, txt, LEFT);
        dc.drawText(x + w + 3, y, Graphics.FONT_XTINY, unit, LEFT);
    }

    function rowIcon(dc, o as Number, x as Number, y as Number) as Void {
        if (o == FarolOptions.ROW_SUN) { drawSunEvent(dc, x, y); }
        else if (o == FarolOptions.ROW_TEMP) { drawThermometer(dc, x, y); }
        else if (o == 2) { drawRunner(dc, x, y); }
        else if (o == 3) { drawHeart(dc, x, y); }
        else if (o == FarolOptions.ROW_CALORIES) { drawFlame(dc, x, y); }
        else { icon(dc, o - 2, x, y); }
    }

    function icon(dc, t as Number, x as Number, y as Number) as Void {
        FaceData.drawIcon(dc, t, x, y + 1);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
    }

    // horizon with a half sun and an arrow up (sunrise) or down (sunset)
    function drawSunEvent(dc, x as Number, y as Number) as Void {
        dc.setPenWidth(2);
        dc.drawArc(x, y + 5, 5, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - 8, y + 5, 17, 2);
        dc.fillRectangle(x, y - 10, 1, 8);
        for (var i = 0; i < 4; i++) {
            if (sunUp) { dc.fillRectangle(x - i, y - 10 + i, 2 * i + 1, 1); }
            else { dc.fillRectangle(x - i, y - 2 - i, 2 * i + 1, 1); }
        }
    }

    // standing figure (Body Battery)
    function drawPerson(dc, x as Number, y as Number) as Void {
        dc.fillCircle(x, y - 6, 2);
        dc.fillRoundedRectangle(x - 5, y - 2, 11, 3, 1);        // arms
        dc.fillRectangle(x - 2, y - 2, 5, 6);                   // body
        dc.fillRectangle(x - 2, y + 4, 2, 5);                   // legs
        dc.fillRectangle(x + 1, y + 4, 2, 5);
    }

    // flame (calories), with a dark core so that it does not look like a water drop
    function drawFlame(dc, x as Number, y as Number) as Void {
        dc.fillCircle(x, y + 2, 5);
        dc.fillPolygon([[x - 5, y + 2], [x - 5, y - 4], [x - 2, y - 2], [x + 1, y - 9], [x + 3, y - 4], [x + 5, y + 2]]);
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y + 4, 2);
        dc.fillPolygon([[x - 2, y + 4], [x + 1, y - 1], [x + 2, y + 4]]);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
    }

    // heart outline (heart rate)
    function drawHeart(dc, x as Number, y as Number) as Void {
        dc.setPenWidth(2);
        dc.drawArc(x - 3, y - 2, 3, Graphics.ARC_COUNTER_CLOCKWISE, 0, 210);
        dc.drawArc(x + 4, y - 2, 3, Graphics.ARC_COUNTER_CLOCKWISE, 330, 180);
        dc.drawLine(x - 6, y, x, y + 7);
        dc.drawLine(x + 7, y, x + 1, y + 7);
        dc.setPenWidth(1);
    }

    // running figure (steps)
    function drawRunner(dc, x as Number, y as Number) as Void {
        dc.fillCircle(x + 3, y - 7, 2);
        dc.setPenWidth(2);
        dc.drawLine(x + 2, y - 4, x - 1, y + 2);
        dc.drawLine(x - 5, y - 2, x - 1, y - 4);
        dc.drawLine(x - 1, y - 4, x + 2, y - 4);
        dc.drawLine(x + 2, y - 4, x + 6, y - 1);
        dc.drawLine(x - 1, y + 2, x + 3, y + 5);
        dc.drawLine(x + 3, y + 5, x + 2, y + 9);
        dc.drawLine(x - 1, y + 2, x - 4, y + 6);
        dc.drawLine(x - 4, y + 6, x - 7, y + 6);
        dc.setPenWidth(1);
    }

    function drawThermometer(dc, x as Number, y as Number) as Void {
        dc.fillCircle(x, y + 4, 4);
        dc.drawRoundedRectangle(x - 3, y - 9, 7, 13, 3);
        dc.fillRectangle(x - 1, y - 4, 3, 8);
    }

    // ---------- Slow data ----------

    // next sunrise or sunset (tomorrow's sunrise after sunset)
    function updateSun() as Void {
        sunTxt = "--";
        sunAt = null;
        var now = Time.now().value();
        var sun = FaceSun.times();
        var sr = sun[0] as Time.Moment?;
        var ss = sun[1] as Time.Moment?;
        if (sr == null || ss == null) { return; }
        var m = sr as Time.Moment?;
        sunUp = true;
        if (now >= ss.value()) {
            m = sun[2] as Time.Moment?;
        } else if (now >= sr.value()) {
            m = ss;
            sunUp = false;
        }
        if (m == null) { return; }
        sunAt = m.value();
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        var h = i.hour as Number;
        if (!System.getDeviceSettings().is24Hour) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        sunTxt = h.format("%d") + ":" + (i.min as Number).format("%02d");
    }

    function updateTemperature() as Void {
        tempTxt = "--";
        if (!(Toybox has :Weather)) { return; }
        var cc = Weather.getCurrentConditions();
        if (cc == null || cc.temperature == null) { return; }
        var v = (cc.temperature as Numeric).toFloat();
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) { v = v * 9 / 5 + 32; }
        tempTxt = Math.round(v).toNumber().format("%d") + "°";
    }
}
