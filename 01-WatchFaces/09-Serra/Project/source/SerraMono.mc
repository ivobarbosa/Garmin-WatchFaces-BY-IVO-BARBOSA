// Serra for the Instinct watches: 1-bit black and white screen (176x176, 166x166, 163x156) with a round window
// Author: Ivo Barbosa
//
// Same layout as the colour version (SerraView.mc), with the smallest changes the screen asks for:
//   - the weather ring moves into the round window, with the temperature below the icon
//   - the two fields of the upper right go to the left of the window, above the date
//   - the steps have no room beside the date: they are the default of the first column (resources-mono/properties)
//   - without Complications (Instinct 2) the watch gives no sunrise or sunset: intensity minutes instead
//   - what is grey in the colour version is drawn with every other pixel
// The 24 h marker is hidden by the window from about 00:40 to 05:20.
// Only the Instinct builds have this class (monkey.jungle); the other watches use SerraView.mc.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

(:mono)
class SerraView extends SerraBase {
    const WHITE = Graphics.COLOR_WHITE;
    const BLACK = Graphics.COLOR_BLACK;
    const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    const RIGHT = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
    const CENTRE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    const X = Graphics.FONT_XTINY;
    const BAND_TICKS = 11;
    const CHART_STATIC = [0.12, 0.35, 0.65, 1.0];      // shape without history

    var k as Float = 1.0;        // design (176 px) -> device pixels
    var wx as Number = 144;      // round window: centre and radius
    var wy as Number = 32;
    var wr as Number = 31;

    function initialize() { SerraBase.initialize(); }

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
        lastSlow = -100;
    }

    function s(v as Numeric) as Number { return Math.round(v * k).toNumber(); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }

    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        var clock = System.getClockTime();
        var nowMin = clock.hour * 60 + clock.min;
        if (nowMin < lastSlow || nowMin - lastSlow >= 10) {
            updateSun();
            updateWeather();
            updateElevation();
            lastSlow = nowMin;
        }
        var settings = System.getDeviceSettings();

        dc.setColor(BLACK, BLACK);
        dc.clear();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);

        drawScale(dc, nowMin);
        drawWindow(dc);

        // ---- Two data fields left of the window, then the date ----
        drawField(dc, FaceOptions.get(FaceConfig.DIR1) as Number, s(93), s(29));
        drawField(dc, FaceOptions.get(FaceConfig.DIR2) as Number, s(96), s(47));
        dc.drawText(s(65), s(65), X, dateText(), CENTRE);

        drawTime(dc, clock);

        // ---- Left of the time: alarm; right: notifications ----
        drawAlarm(dc, s(21), s(107));
        if (settings.alarmCount == 0) { grey(dc, s(21) - 9, s(107) - 9, 18, 18); }
        var n = settings.notificationCount;
        drawBell(dc, 2 * C - s(23), s(103));
        dc.drawText(2 * C - s(23), s(103) + 13, X, n > 99 ? "99" : n.format("%d"), CENTRE);

        // ---- Three data columns (icon above the value) between thin lines ----
        dc.fillRectangle(C - s(56), s(118), s(106), 1);
        dc.fillRectangle(C - s(22), s(121), 1, s(25));
        dc.fillRectangle(C + s(22), s(121), 1, s(25));
        for (var p = 0; p < 3; p++) {
            var t = FaceOptions.get(FaceConfig.COLUNA1 + p) as Number;
            if (t == FaceOptions.DATA_NONE) { continue; }
            icon(dc, t, C + s([-45, 0, 42][p]), s(127));
            dc.drawText(C + s([-46, 0, 44][p]), s(140), X, fit(dc, valueText(t), s(p == 1 ? 38 : 42)), CENTRE);
        }

        drawSunRow(dc, nowMin);
        drawChart(dc);
    }

    // point at clock angle deg (0 = 12 o'clock, clockwise) and design radius r (176 px)
    function polar(deg as Numeric, r as Numeric) as Array<Number> {
        var a = Math.toRadians(deg);
        return [Math.round(C + r * k * Math.sin(a)).toNumber(), Math.round(C - r * k * Math.cos(a)).toNumber()];
    }

    function tick(dc, deg as Numeric, r as Numeric, pen as Number) as Void {
        var a = polar(deg, r);
        var b = polar(deg, 88);
        dc.setPenWidth(pen);
        dc.drawLine(a[0], a[1], b[0], b[1]);
        dc.setPenWidth(1);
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

    // text that fits in w pixels: without its unit ("km", "m", "%") when it is too long
    function fit(dc, txt as String, w as Number) as String {
        if (dc.getTextWidthInPixels(txt, X) <= w) { return txt; }
        var n = txt.length();
        while (n > 1 && "km%".find(txt.substring(n - 1, n) as String) != null) { n -= 1; }
        return txt.substring(0, n) as String;
    }

    // 24-hour scale (ticks only where the bands and the window leave room), edge bands and 24 h marker
    function drawScale(dc, nowMin as Number) as Void {
        for (var h = 21; h <= 24; h++) { tick(dc, h * 15, h % 2 == 0 ? 83 : 85, h % 2 == 0 ? 2 : 1); }
        drawBand(dc, 240, 6.5, FaceOptions.arcData(FaceConfig.BANDAESQ) as Number);
        drawBand(dc, 125, -4.2, FaceOptions.arcData(FaceConfig.BANDADIR) as Number);
        var m = polar(nowMin / 4.0, 86);
        var m2 = polar(nowMin / 4.0, 88);
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(10);
        dc.drawLine(m[0], m[1], m2[0], m2[1]);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawLine(m[0], m[1], m2[0], m2[1]);
        dc.setPenWidth(1);
        dc.drawText(C, s(12), X, "24", CENTRE);
        // with the 12-hour clock, AM/PM takes the place of the 18
        dc.drawText(s(19), C, X, System.getDeviceSettings().is24Hour ? "18" : (nowMin < 720 ? "AM" : "PM"), CENTRE);
        dc.drawText(2 * C - s(17), C, X, "06", CENTRE);
    }

    // 11 ticks from the bottom up: the lit ones thick, the others thin
    function drawBand(dc, a0 as Numeric, step as Numeric, t as Number) as Void {
        var lit = litCount(t, BAND_TICKS);
        for (var i = 0; i < BAND_TICKS; i++) { tick(dc, a0 + step * i, i < lit ? 84 : 86, i < lit ? 3 : 1); }
    }

    // round window: 10-segment ring (the empty ones in grey), weather icon and temperature
    function drawWindow(dc) as Void {
        var lit = litCount(FaceOptions.arcData(FaceConfig.ANEL), 10);
        dc.setPenWidth(5);
        for (var i = lit; i < 10; i++) { segment(dc, i); }
        if (lit < 10) { grey(dc, wx - wr, wy - wr, 2 * wr, 2 * wr); }
        dc.setPenWidth(5);
        for (var i = 0; i < lit; i++) { segment(dc, i); }
        dc.setPenWidth(1);
        if (wxIcon < 0) { dc.drawText(wx, wy - s(9), X, "--", CENTRE); }
        else { drawWeather(dc, wx - 1, wy - s(9)); }
        dc.drawText(wx + 1, wy + s(11), X, wxTemp != null ? wxTemp + "°" : "--", CENTRE);
    }

    function segment(dc, i as Number) as Void {
        dc.drawArc(wx, wy, wr - 4, Graphics.ARC_CLOCKWISE, FaceData.norm(87 - i * 36), FaceData.norm(57 - i * 36));
    }

    // data field, right aligned: value, unit and the icon at the right end
    function drawField(dc, t as Number, ix as Number, y as Number) as Void {
        if (t == FaceOptions.DATA_NONE) { return; }
        icon(dc, t, ix, y);
        var x = ix - 10;
        if (t == 1 || t == 3) {
            var unit = t == 1 ? "bpm" : "kcal";
            dc.drawText(x, y, X, unit, RIGHT);
            x -= dc.getTextWidthInPixels(unit, X) + 3;
        }
        dc.drawText(x, y, X, valueText(t), RIGHT);
    }

    // time in one colour + vertical seconds bar
    function drawTime(dc, clock) as Void {
        var y = s(95);
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        var hh = FaceHourFont.hourText(clock);
        var mn = clock.min.format("%02d");
        var wH = dc.getTextWidthInPixels(hh, f);
        var w = wH + 13 + dc.getTextWidthInPixels(mn, f);
        var x = C - s(4) - w / 2;
        dc.drawText(x, y, f, hh, LEFT);
        dc.fillRectangle(x + wH + 4, y - s(10), 5, 5);
        dc.fillRectangle(x + wH + 4, y + s(5), 5, 5);
        dc.drawText(x + wH + 13, y, f, mn, LEFT);
        if (!awake) { return; }
        var h = s(34);
        var on = h * clock.sec / 59;
        dc.fillRectangle(x + w + 4, y - h / 2, 3, h);
        grey(dc, x + w + 4, y - h / 2, 3, h);
        dc.fillRectangle(x + w + 4, y - h / 2 + h - on, 3, on);
    }

    // next sunrise or sunset (intensity minutes when the watch cannot give it) | altitude, centred as a group
    function drawSunRow(dc, nowMin as Number) as Void {
        var y = s(155);
        var sun = Toybox has :Complications;
        var txt = sun ? sunTxt : FaceData.value(8)[0] as String;
        var alt = valueText(5);
        var iw = sun ? 12 : 13;
        var w = dc.getTextWidthInPixels(txt, X);
        // a little to the side, away from the 24 h marker (at the lower right before noon and at the lower left after it)
        var off = nowMin < 540 || nowMin > 900 ? 0 : (nowMin < 720 ? -5 : 5);
        var x = C + off - (iw + w + 5 + dc.getTextWidthInPixels(alt, X)) / 2;
        dc.drawText(x + iw, y, X, txt, LEFT);
        dc.fillRectangle(x + iw + w + 2, y - 5, 1, 10);
        dc.drawText(x + iw + w + 5, y, X, alt, LEFT);
        if (sun) {
            // half sun over the horizon with an arrow up (sunrise) or down (sunset)
            x += 4;
            for (var i = 0; i < 3; i++) {
                dc.fillRectangle(x - 1 - i, y + i, 3 + 2 * i, 1);
                var a = sunUp ? i : 2 - i;
                dc.fillRectangle(x - a, y - 6 + i, 1 + 2 * a, 1);
            }
            dc.fillRectangle(x - 4, y + 4, 9, 2);
        } else {
            // small stopwatch
            x += 5;
            dc.setPenWidth(2);
            dc.drawCircle(x, y + 1, 4);
            dc.setPenWidth(1);
            dc.drawLine(x, y + 1, x, y - 1);
            dc.fillRectangle(x - 1, y - 6, 3, 1);
        }
    }

    // altitude "mountain": 4 of the 6 levels of the colour version (3 on the small screens)
    function drawChart(dc) as Void {
        var cw = chartW;
        for (var i = k < 1.0 ? 1 : 0; i < 4; i++) {
            var f = cw != null ? (cw as Array<Float>)[[0, 2, 3, 5][i]] : CHART_STATIC[i];
            var hw = 3 + (s(20) * f).toNumber();
            dc.fillRectangle(C - hw, 2 * C - 11 + i * 3, 2 * hw, 2);
        }
    }

    // ---------- Icons ----------

    // those of the colour version, except the ones that are not clear in black and white
    function icon(dc, t as Number, x as Number, y as Number) as Void {
        if (t == 0) {              // steps: smaller footprints
            dc.fillEllipse(x - 3, y - 2, 2, 4);
            dc.fillEllipse(x + 3, y + 1, 2, 4);
        } else if (t == 2) {       // Body Battery: a person (the bolt reads as the watch battery)
            dc.fillCircle(x, y - 6, 2);
            dc.fillRoundedRectangle(x - 5, y - 2, 11, 3, 1);
            dc.fillRectangle(x - 2, y - 2, 5, 5);
            dc.fillRectangle(x - 2, y + 3, 2, 4);
            dc.fillRectangle(x + 1, y + 3, 2, 4);
        } else if (t == 3) {       // calories: a flame with a dark core
            dc.fillCircle(x, y + 2, 5);
            dc.fillPolygon([[x - 5, y + 2], [x - 5, y - 4], [x - 2, y - 2], [x + 1, y - 9], [x + 3, y - 4], [x + 5, y + 2]]);
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y + 4, 2);
            dc.fillPolygon([[x - 2, y + 4], [x + 1, y - 1], [x + 2, y + 4]]);
        } else if (t == 9) {       // distance: a smaller pin
            dc.fillCircle(x, y - 3, 4);
            dc.fillPolygon([[x - 4, y - 2], [x + 5, y - 2], [x, y + 6]]);
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y - 3, 1);
        } else if (t == 10) {
            drawBell(dc, x, y);
        } else {
            FaceData.drawIcon(dc, t, x, y - 1);
        }
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
    }

    function drawBell(dc, x as Number, y as Number) as Void {
        dc.fillCircle(x, y - 2, 4);
        dc.fillRectangle(x - 4, y - 2, 9, 4);
        dc.fillRectangle(x - 6, y + 2, 13, 2);
        dc.fillRectangle(x - 1, y + 5, 3, 2);
    }

    function drawAlarm(dc, x as Number, y as Number) as Void {
        dc.setPenWidth(2);
        dc.drawCircle(x, y, 5);
        dc.setPenWidth(1);
        dc.drawLine(x, y - 3, x, y);
        dc.drawLine(x, y, x + 3, y);
        dc.fillCircle(x - 5, y - 6, 2);
        dc.fillCircle(x + 5, y - 6, 2);
    }

    function drawWeather(dc, x as Number, y as Number) as Void {
        var night = isNight();
        if (wxIcon == 0) {
            if (night) { drawMoon(dc, x + 1, y, 7); } else { drawSun(dc, x + 1, y, 4); }
            return;
        }
        if (wxIcon == 1) {
            if (night) {               // the crescent opens to the left, or the cloud would hide it
                dc.fillCircle(x + 5, y - 4, 4);
                dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + 3, y - 6, 3);
            } else { drawSun(dc, x + 4, y - 4, 4); }
        }
        var cy = wxIcon < 3 ? y : y - 3;
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 5, cy + 2, 5);
        dc.fillCircle(x + 1, cy, 7);
        dc.fillCircle(x + 6, cy + 3, 5);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 5, cy + 3, 3);
        dc.fillCircle(x + 1, cy + 1, 5);
        dc.fillCircle(x + 6, cy + 3, 3);
        dc.fillRectangle(x - 5, cy + 3, 12, 4);
        for (var i = -1; i <= 1; i++) {
            if (wxIcon == 3) { dc.drawLine(x + 1 + i * 5, cy + 8, x - 1 + i * 5, cy + 12); }
            if (wxIcon == 4) { dc.fillRectangle(x + i * 5, cy + 9 + (i == 0 ? 2 : 0), 2, 2); }
        }
    }

    function drawSun(dc, x as Number, y as Number, r as Number) as Void {
        dc.fillCircle(x, y, r);
        for (var i = 0; i < 8; i++) {
            var a = Math.toRadians(i * 45);
            dc.drawLine(x + (r + 2) * Math.cos(a), y + (r + 2) * Math.sin(a), x + (r + 5) * Math.cos(a), y + (r + 5) * Math.sin(a));
        }
    }

    function drawMoon(dc, x as Number, y as Number, r as Number) as Void {
        dc.fillCircle(x, y, r);
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + r / 2 + 1, y - r / 3, r - 1);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
    }
}
