// Cumeada for the Instinct watches: 1-bit black and white screen (176x176, 166x166, 163x156) with a round window
// Author: Ivo Barbosa
//
// Same layout as the colour version (CumeadaView.mc), with the smallest changes the screen asks for:
//   - the left arc (battery) moves into the round window, with its icon and value; the right arc (steps goal) is drawn
//     at the left edge, because the window takes the place of the right one
//   - seven dots instead of the letters of the week days; the bell and its number above the seconds
//   - a person instead of the lightning bolt of Body Battery, which reads as the watch battery in black and white
//   - what is grey in the colour version is drawn with every other pixel
// Only the Instinct builds have this class (monkey.jungle); the other watches use CumeadaView.mc.
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

(:mono)
class CumeadaView extends CumeadaBase {
    const WHITE = Graphics.COLOR_WHITE;
    const BLACK = Graphics.COLOR_BLACK;
    const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    const CENTRE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    const X = Graphics.FONT_XTINY;

    var wx as Number = 144;      // round window: centre and radius
    var wy as Number = 32;
    var wr as Number = 31;
    var small as Boolean = false;           // Instinct 2S and E 40 mm
    var awake = true;            // seconds only with the wrist raised
    var hourFont = null;         // loaded project font (Condensed/Italic)
    var hourFontIdx as Number = -1;

    function initialize() { CumeadaBase.initialize(); }

    function onLayout(dc) {
        // the Instinct 2S is wider than high (163x156): the main screen is the 156 px square on the left
        k = dc.getHeight() / 176.0;
        C = dc.getHeight() / 2;
        small = k < 1.0;
        if (WatchUi has :getSubscreen) {
            var b = WatchUi.getSubscreen();
            if (b != null) {
                wr = b.width / 2;
                wx = b.x + wr;
                wy = b.y + b.height / 2;
            }
        }
        chX0 = C - s(35);
        chX1 = C - s(1);
        chYB = s(169);
        chH = small ? (k < 0.9 ? 9 : 10) : 14;
        lastSlow = -100;
    }

    // design value (176 px) -> device pixels
    function s(v as Numeric) as Number { return Math.round(v * k).toNumber(); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }

    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        var clock = System.getClockTime();
        var nowMin = clock.hour * 60 + clock.min;
        if (nowMin < lastSlow || nowMin - lastSlow >= 10) {
            updateElevation();
            lastSlow = nowMin;
        }
        var stats = System.getSystemStats();
        var act = ActivityMonitor.getInfo();
        var settings = System.getDeviceSettings();

        dc.setColor(BLACK, BLACK);
        dc.clear();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);

        drawEdge(dc, CumeadaOptions.ARC_TO_DATA[CumeadaOptions.get(CumeadaOptions.ARCO_DIR)] as Number, act, stats, settings);
        drawWindow(dc, CumeadaOptions.ARC_TO_DATA[CumeadaOptions.get(CumeadaOptions.ARCO_ESQ)] as Number, act, stats, settings);

        // ---- Days of the week (Mon..Sun, a large dot for today) + date ----
        var today = ((Gregorian.info(Time.now(), Time.FORMAT_SHORT).day_of_week as Number) + 5) % 7;
        for (var i = 0; i < 7; i++) {
            var x = s(66) + (i - 3) * 9;
            if (i == today) { dc.fillCircle(x, s(30), 3); }
            else { dc.fillRectangle(x - 1, s(30) - 1, 3, 3); }
        }
        dc.drawText(small ? s(62) : 61, s(51), X, dateText(), CENTRE);

        drawTime(dc, clock);

        // ---- Bell, number of notifications and seconds, right of the time ----
        var rx = C + s(70);
        var n = settings.notificationCount;
        drawBell(dc, rx, s(80));
        dc.drawText(rx, s(93) - (small ? 1 : 0), X, n > 99 ? "99" : n.format("%d"), CENTRE);
        if (awake) { dc.drawText(rx, s(107) + (small ? 1 : 0), X, clock.sec.format("%02d"), CENTRE); }

        // ---- 2x2 grid (data chosen in the menu for each field) ----
        var gx = C - s(3);
        dc.fillRectangle(C - s(70), s(115), s(128), 1);
        dc.fillRectangle(gx, s(119), 1, s(33));
        drawField(dc, 0, C - s(67) - (k < 0.9 ? 1 : 0), s(122), gx, act, stats, settings);
        drawField(dc, 1, gx + 3, s(122), 0, act, stats, settings);
        var y2 = s(143) + (k < 0.9 ? 2 : (small ? 1 : 0));      // the font is not smaller on the small screens
        drawField(dc, 2, C - s(58), y2, gx, act, stats, settings);
        drawField(dc, 3, gx + 3, y2, 0, act, stats, settings);

        // ---- Bluetooth, elevation profile and altitude ----
        var by = k < 0.9 ? s(163) + 2 : s(163);
        drawBluetooth(dc, C - s(44), by);
        if (!settings.phoneConnected) { grey(dc, C - s(44) - 6, by - 8, 13, 17); }
        drawElevation(dc);
        var alt = getAltitude();
        dc.drawText(chX1 + 4, s(163), X, alt != null ? alt.format("%d") + "m" : "--", LEFT);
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

    // text that fits in w pixels: without its unit ("km", "m", "%") when it is too long, then without decimals or in thousands
    function fit(dc, txt as String, w as Number) as String {
        if (dc.getTextWidthInPixels(txt, X) <= w) { return txt; }
        var n = txt.length();
        while (n > 1 && "km%".find(txt.substring(n - 1, n) as String) != null) { n -= 1; }
        txt = txt.substring(0, n) as String;
        if (dc.getTextWidthInPixels(txt, X) <= w) { return txt; }
        var dot = txt.find(".");
        if (dot != null) { return txt.substring(0, dot) as String; }
        var v = txt.toNumber();
        if (v == null || v < 1000) { return txt; }
        return v > 9999 ? (v / 1000).format("%d") + "k" : (v / 1000.0).format("%.1f") + "k";
    }

    // left edge: ticks of the top scale and the arc that fills from bottom to top (the rest in grey)
    function drawEdge(dc, t as Number, act, stats, settings) as Void {
        if (t != CumeadaOptions.DATA_NONE) {
            var f = dataValue(t, act, stats, settings)[1] as Float?;
            // the arc ends above the icons of the second row
            var span = f == null ? 0 : (86 * f).toNumber();
            if (span > 86) { span = 86; }
            dc.setPenWidth(5);
            dc.drawArc(C, C, C - 3, Graphics.ARC_CLOCKWISE, 221, 135);
            if (span < 86) { grey(dc, 0, 0, s(34), 2 * C); }
            dc.setPenWidth(5);
            if (span >= 1) { dc.drawArc(C, C, C - 3, Graphics.ARC_CLOCKWISE, 221, 221 - span); }
        }
        for (var i = -13; i <= 4; i++) {
            var major = i % 10 == 0;
            var a = Math.toRadians(i * 3);
            var r = s(major ? 78 : 83);
            dc.setPenWidth(major ? 2 : 1);
            dc.drawLine(C + r * Math.sin(a), C - r * Math.cos(a), C + s(87) * Math.sin(a), C - s(87) * Math.cos(a));
        }
        dc.setPenWidth(1);
    }

    // round window = the left arc of the colour version: level and remaining part (grey), with icon and value
    function drawWindow(dc, t as Number, act, stats, settings) as Void {
        if (t == CumeadaOptions.DATA_NONE) { return; }
        var f = dataValue(t, act, stats, settings)[1] as Float?;
        var fill = f == null ? 0 : (f * 360).toNumber();
        if (fill > 360) { fill = 360; }
        dc.setPenWidth(5);
        dc.drawCircle(wx, wy, wr - 4);
        if (fill < 360) {
            grey(dc, wx - wr, wy - wr, 2 * wr, 2 * wr);
            dc.setPenWidth(5);
            if (fill >= 6) { dc.drawArc(wx, wy, wr - 4, Graphics.ARC_CLOCKWISE, 90, norm(90 - fill)); }
        }
        dc.setPenWidth(1);
        icon(dc, t, t == 6 ? wx - 1 : wx, wy - s(11));
        var room = 2 * wr - s(26);
        var txt = arcText(t, act, stats, settings);
        var big = dc.getTextWidthInPixels(txt, Graphics.FONT_MEDIUM) <= room;
        dc.drawText(wx, wy + s(8), big ? Graphics.FONT_MEDIUM : X, big ? txt : fit(dc, txt, room), CENTRE);
    }

    // time in LCD segments or in the chosen font, all in white
    function drawTime(dc, clock) as Void {
        var letra = CumeadaOptions.get(CumeadaOptions.LETRA_HORA) as Number;
        var hh = hourText(clock);
        var mn = clock.min.format("%02d");
        var y = s(92);
        if (letra == 0) {
            for (var i = 0; i < 4; i++) {
                drawDigit(dc, i, (i < 2 ? hh : mn).substring(i % 2, i % 2 + 1).toNumber(), y);
            }
            dc.fillRectangle(C - s(4), s(82), 5, 5);
            dc.fillRectangle(C - s(6), s(98), 5, 5);
            return;
        }
        if (letra != 1 && letra != hourFontIdx) {
            hourFont = null;     // free the previous one before loading the new one
            hourFont = WatchUi.loadResource(letra == 2 ? Rez.Fonts.HoraCond : Rez.Fonts.HoraItal);
            hourFontIdx = letra;
        }
        var f = letra == 1 ? Graphics.FONT_NUMBER_HOT : hourFont;
        var wH = dc.getTextWidthInPixels(hh, f);
        var x = C - s(6) - (wH + 13 + dc.getTextWidthInPixels(mn, f)) / 2;
        dc.drawText(x, y, f, hh, LEFT);
        x += wH + 4;
        dc.fillRectangle(x, y - s(10), 5, 5);
        dc.fillRectangle(x, y + s(6), 5, 5);
        dc.drawText(x + 9, y, f, mn, LEFT);
    }

    // digit d at position pos: the polygons of the colour version, at 70 %
    function drawDigit(dc, pos as Number, d as Number, yc as Number) as Void {
        var q = 0.70 * k;
        var x0 = C - s(4);
        var mask = CumeadaLayout.DIGIT_MASK[d];
        for (var g = 0; g < 7; g++) {
            if ((mask & (1 << g)) == 0) { continue; }
            var src = CumeadaLayout.SEG_POLYS[pos][g];
            var out = new [src.size()];
            for (var i = 0; i < src.size(); i++) {
                out[i] = [Math.round(x0 + (src[i][0] - 126) * q).toNumber(), Math.round(yc + (src[i][1] - 106) * q).toNumber()];
            }
            dc.fillPolygon(out);
        }
    }

    // one field of the grid: icon, value and small unit; data with a goal or percentage get a bar below the value.
    // xEnd = the line at the right of the field (0: the edge of the screen)
    function drawField(dc, p as Number, x as Number, y as Number, xEnd as Number, act, stats, settings) as Void {
        var t = CumeadaOptions.get(CumeadaOptions.DADO1 + p) as Number;
        if (t == CumeadaOptions.DATA_NONE) { return; }
        var v = dataValue(t, act, stats, settings);
        // the wide icons a little smaller, clear of the arc, the lines and the value
        if (t == 1 || t == 4 || t >= 5 && t <= 8 || t == 11) { iconK = 0.8; }
        icon(dc, t, x + (t == 7 ? 7 : 6), y + (t == 2 || t == 3 || t == 7 || t == 9 ? 2 : (t == 8 ? 1 : 0)));
        iconK = 1.0;
        x += 15;
        if (xEnd == 0) { xEnd = small && p == 1 ? C + s(62) : C + halfChord(C + s(3), y); }      // small screens: clear of the seconds
        var room = xEnd - 2 - x;
        var txt = fit(dc, v[0] as String, room);
        dc.drawText(x, y, X, txt, LEFT);
        var w = dc.getTextWidthInPixels(txt, X);
        var unit = t == 1 ? "bpm" : (t == 3 ? "kcal" : "");
        if (w + 2 + dc.getTextWidthInPixels(unit, X) <= room) { dc.drawText(x + w + 2, y, X, unit, LEFT); }
        var f = v[1] as Float?;
        if (f == null) { return; }
        var bw = room - 1 > s(40) ? s(40) : room - 1;
        var by = y + 9;
        dc.fillRectangle(x, by, bw, 2);
        if (f < 1.0) {
            grey(dc, x, by, bw, 2);
            dc.fillRectangle(x, by, (bw * f).toNumber(), 2);
        }
    }

    // icons of the data types: those of the colour version, except the ones that are not clear in black and white
    function icon(dc, t as Number, x as Number, y as Number) as Void {
        if (t == 0) {              // steps: smaller footprints
            dc.fillEllipse(x - 3, y - 2, 2, 4);
            dc.fillEllipse(x + 3, y + 1, 2, 4);
        } else if (t == 2) {       // Body Battery: a person
            dc.fillCircle(x, y - 7, 2);
            dc.fillRoundedRectangle(x - 5, y - 3, 11, 3, 1);
            dc.fillRectangle(x - 2, y - 3, 5, 6);
            dc.fillRectangle(x - 2, y + 3, 2, 5);
            dc.fillRectangle(x + 1, y + 3, 2, 5);
        } else if (t == 3) {       // calories: a flame with a dark core
            dc.fillCircle(x, y + 2, 5);
            dc.fillPolygon([[x - 5, y + 2], [x - 5, y - 4], [x - 2, y - 2], [x + 1, y - 9], [x + 3, y - 4], [x + 5, y + 2]]);
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y + 4, 2);
            dc.fillPolygon([[x - 2, y + 4], [x + 1, y - 1], [x + 2, y + 4]]);
        } else if (t == 10) {
            drawBell(dc, x, y);
        } else {
            drawIconColor(dc, t, x, y, WHITE);
        }
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
    }

    function drawBell(dc, x as Number, y as Number) as Void {
        dc.fillCircle(x, y - 2, 4);
        dc.fillRectangle(x - 4, y - 2, 9, 4);
        dc.fillRectangle(x - 6, y + 2, 13, 2);
        dc.fillRectangle(x - 1, y + 5, 3, 2);
    }

    function drawBluetooth(dc, x as Number, y as Number) as Void {
        for (var q = x; q < x + 2; q++) {
            dc.drawLine(q - 3, y - 3, q + 3, y + 3);
            dc.drawLine(q + 3, y + 3, q, y + 6);
            dc.drawLine(q, y + 6, q, y - 6);
            dc.drawLine(q, y - 6, q + 3, y - 3);
            dc.drawLine(q + 3, y - 3, q - 3, y + 3);
        }
    }

    // elevation of the last 4 hours: line in white, area below it in grey
    function drawElevation(dc) as Void {
        dc.drawLine(chX0, chYB, chX1, chYB);
        if (elevPts == null) { return; }
        var ep = elevPts as Array<Array<Number>>;
        var poly = [[chX0, chYB]];
        for (var i = 0; i < ep.size(); i++) { poly.add(ep[i]); }
        poly.add([chX1, chYB]);
        dc.fillPolygon(poly);
        grey(dc, chX0, chYB - chH, chX1 - chX0 + 1, chH);
        dc.setPenWidth(2);
        for (var i = 1; i < ep.size(); i++) { dc.drawLine(ep[i - 1][0], ep[i - 1][1], ep[i][0], ep[i][1]); }
        dc.setPenWidth(1);
    }
}
