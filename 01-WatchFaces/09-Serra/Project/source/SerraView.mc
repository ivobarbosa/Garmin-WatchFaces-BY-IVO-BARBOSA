// Serra - customisable utility watch face for round screens in colour (designed at 260x260, scaled to the watch):
// fēnix / Enduro (MIP) and epix / Instinct 3 AMOLED. The black and white Instinct uses SerraMono.mc; the data of both
// is in SerraBase.mc
// Author: Ivo Barbosa
//
// Everything is drawn in code (no background bitmap):
// - outer 24-hour scale (hour ticks, numbers only at 24, 06 and 18) with a 24 h position marker in the accent colour
// - two coloured tick bands on the left and right edges that light from yellow to red as a value fills
// - upper left: 10-segment ring around a weather icon (sun / moon / cloud / rain / snow) + temperature
// - upper right: two data fields (heart rate and calories by default)
// - date | steps, large time (colon in the accent colour), vertical seconds bar when awake,
//   AM/PM + alarm on the left, notifications on the right
// - three data columns, next sunrise/sunset | altitude and a stepped "mountain" of the altitude history
// Customisable (settings.txt): time font and colours, accent, both bands, the ring and the 5 data fields.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

(:color)
class SerraView extends SerraBase {

    const COL_WHITE  = 0xFFFFFF;
    const COL_LGREY  = 0xAAAAAA;
    const COL_DGREY  = 0x555555;
    const COL_YELLOW = 0xFFFF00;
    const COL_ORANGE = 0xFFAA00;
    const COL_DORANGE = 0xFF5500;
    const COL_RED    = 0xFF0000;

    // warm icon colour of each data type (same order as FaceOptions.DATA_NAMES)
    const ICON_COLORS = [0xFFFF00, 0xFF0000, 0xFFAA00, 0xFF5500, 0xFFAA00, 0xFFFF00, 0xFFFF00,
                         0xFFFF55, 0xFFAA00, 0xFFFF00, 0xFFFFFF, 0xFFFF00, 0x555555];

    // MIP screens (fēnix / Enduro): medium size values, with the rows moved to make room for them;
    // the AMOLED screens keep the font of the watch, which is already larger there
    (:mip) const BIG = true;
    (:amoled) const BIG = false;
    (:mip) var text as FaceText = new FaceText();

    const BAND_TICKS = 11;     // ticks in each edge band
    const CHART_STATIC = [0.12, 0.28, 0.44, 0.6, 0.8, 1.0];   // decorative shape without history

    // geometry precomputed in onLayout (device pixels)
    var hourTicks as Array<Array<Number>> = [] as Array<Array<Number>>;   // [x1, y1, x2, y2, even]
    var numPts as Array<Array<Number>> = [] as Array<Array<Number>>;      // [x, y, hour]
    var bandL as Array<Array<Number>> = [] as Array<Array<Number>>;       // [x1, y1, x2, y2], bottom to top
    var bandR as Array<Array<Number>> = [] as Array<Array<Number>>;

    function initialize() { SerraBase.initialize(); }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
        // 24-hour ticks (one per hour), not where the edge bands are
        hourTicks = [] as Array<Array<Number>>;
        for (var h = 0; h < 24; h++) {
            var deg = h * 15;
            if ((deg >= 50 && deg <= 130) || (deg >= 230 && deg <= 310)) { continue; }
            var even = (h % 2 == 0) ? 1 : 0;
            var p1 = polar(deg, even == 1 ? 122 : 125);
            var p2 = polar(deg, 129);
            hourTicks.add([p1[0], p1[1], p2[0], p2[1], even]);
        }
        // only 24, 06 and 18 (12 is left out: the altitude chart sits there)
        numPts = [] as Array<Array<Number>>;
        for (var h = 6; h <= 24; h += 6) {
            if (h == 12) { continue; }
            var p = polar(h * 15, 110);
            numPts.add([p[0], p[1], h]);
        }
        // edge bands, filled from the bottom up
        bandL = [] as Array<Array<Number>>;
        bandR = [] as Array<Array<Number>>;
        for (var i = 0; i < BAND_TICKS; i++) {
            var aL = 235 + 7 * i;
            var aR = 125 - 7 * i;
            // short ticks outside the hour numbers (r = 110), so they never cross them
            var l1 = polar(aL, 123);
            var l2 = polar(aL, 129);
            var r1 = polar(aR, 123);
            var r2 = polar(aR, 129);
            bandL.add([l1[0], l1[1], l2[0], l2[1]]);
            bandR.add([r1[0], r1[1], r2[0], r2[1]]);
        }
        lastSlow = -100;
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    // small value: y is the middle of the digits on MIP screens (BIG), the old position of the text on AMOLED
    (:mip)
    function small(dc, x as Numeric, y as Numeric, txt as String, just as Number, maxW as Number) as Void {
        text.draw(dc, x, y, txt, just, maxW);
    }

    (:amoled)
    function small(dc, x as Numeric, y as Numeric, txt as String, just as Number, maxW as Number) as Void {
        dc.drawText(x, y, Graphics.FONT_XTINY, txt, just | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // width of a small value
    (:mip)
    function smallW(dc, txt as String) as Number { return text.width(dc, txt); }

    (:amoled)
    function smallW(dc, txt as String) as Number { return dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY); }

    // point at clock angle deg (0 = 12 o'clock, clockwise) and design radius r
    function polar(deg, r) as Array<Number> {
        var a = Math.toRadians(deg);
        var rr = r * FaceScale.k;
        return [Math.round(C + rr * Math.sin(a)).toNumber(), Math.round(C - rr * Math.cos(a)).toNumber()];
    }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }

    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var clock = System.getClockTime();
        var nowMin = clock.hour * 60 + clock.min;
        if (nowMin < lastSlow || nowMin - lastSlow >= 10) {
            updateSun();
            updateWeather();
            updateElevation();
            lastSlow = nowMin;
        }

        var settings = System.getDeviceSettings();
        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var rm = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (!awake && drawRest(dc, clock, colH, colM, colA)) { return; }      // AMOLED always-on

        // ---- 24-hour scale, edge bands and 24 h marker ----
        drawScale(dc);
        drawBand(dc, bandL, FaceOptions.arcData(FaceConfig.BANDAESQ));
        drawBand(dc, bandR, FaceOptions.arcData(FaceConfig.BANDADIR));
        var m = polar(nowMin / 4.0, 117);
        var m2 = polar(nowMin / 4.0, 129);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(s(4));
        dc.drawLine(m[0], m[1], m2[0], m2[1]);
        dc.setPenWidth(1);

        // ---- Weather ring + temperature ----
        drawGauge(dc, s(86), s(70), FaceOptions.arcData(FaceConfig.ANEL));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        small(dc, s(BIG ? 58 : 59), s(BIG ? 73 : 70), wxTemp != null ? wxTemp + "°" : "--", Graphics.TEXT_JUSTIFY_RIGHT, s(36));

        // ---- Upper right: two data fields, right aligned: value, small unit and icon ----
        drawField(dc, FaceOptions.get(FaceConfig.DIR1), s(54));
        drawField(dc, FaceOptions.get(FaceConfig.DIR2), s(82));
        var t;

        // ---- Date | steps ----
        var date = dateText();
        dc.setColor(COL_ORANGE, Graphics.COLOR_TRANSPARENT);
        // a wide date ("THU 17 DEC") moves the row to the right, away from the left band
        var xd = dc.getTextWidthInPixels(date, Graphics.FONT_TINY) - s(101);
        xd = C + (xd > 0 ? xd : 0);
        dc.drawText(xd - s(7), s(104), Graphics.FONT_TINY, date, rm);
        dc.setColor(COL_DGREY, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(xd - u(1), s(95), u(2), s(19));
        drawIcon(dc, 0, xd + s(15), s(105));
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(xd + s(25), s(104), Graphics.FONT_TINY, FaceData.value(0)[0], lm);

        // ---- Time (colon in the accent colour) + vertical seconds bar ----
        var ty = s(144);
        var x1 = hourFont.drawTime(dc, C, ty, FaceOptions.get(FaceConfig.LETRAHORA),
                                   FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, colA, colM);
        if (awake) {
            var bx = x1 + s(8);
            var bh = s(38);
            var by = ty - bh / 2;
            dc.setColor(COL_DGREY, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(bx, by, s(3), bh);
            var fh = (bh * clock.sec / 59.0).toNumber();
            if (fh > 0) {
                dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(bx, by + bh - fh, s(3), fh);
            }
        }

        // ---- Left of the time: AM/PM + alarm ----
        if (!settings.is24Hour) {
            dc.setColor(BIG ? COL_WHITE : COL_LGREY, Graphics.COLOR_TRANSPARENT);
            small(dc, s(BIG ? 44 : 47), s(BIG ? 140 : 144), clock.hour < 12 ? "AM" : "PM", Graphics.TEXT_JUSTIFY_CENTER, s(40));
        }
        drawAlarm(dc, s(27), s(155), settings.alarmCount > 0 ? colA : COL_DGREY);

        // ---- Right of the time: notifications ----
        var nc = settings.notificationCount;
        drawBell(dc, s(230), s(152), nc > 0 ? COL_WHITE : COL_DGREY);
        dc.setColor(nc > 0 ? COL_WHITE : COL_DGREY, Graphics.COLOR_TRANSPARENT);
        small(dc, s(BIG ? 229 : 226), s(BIG ? 174 : 170), nc.format("%d"), Graphics.TEXT_JUSTIFY_CENTER, s(24));

        // ---- Three data columns (icon above the value) between thin lines ----
        dc.setColor(COL_DGREY, Graphics.COLOR_TRANSPARENT);
        var half = BIG ? 33 : 27;      // half width of the middle column
        dc.fillRectangle(C - s(75), s(170), s(150), u(1));
        dc.fillRectangle(C - s(half), s(BIG ? 174 : 175), u(1), s(30));
        dc.fillRectangle(C + s(half), s(BIG ? 174 : 175), u(1), s(30));
        dc.fillRectangle(C, s(BIG ? 211 : 210), u(1), s(13));      // sunrise/sunset | altitude
        for (var p = 0; p < 3; p++) {
            t = FaceOptions.get(FaceConfig.COLUNA1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            var cx = C + s((BIG ? 57 : 50) * (p - 1));
            drawIcon(dc, t, cx, s(BIG ? 181 : 182));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            var txt = valueText(t);
            var n = txt.length();
            // wide fonts (Forerunner 165): "km" left out when it would touch the lines
            if (C > 150 && n > 2 && dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY) > s(52) && txt.substring(n - 2, n).equals("km")) {
                txt = txt.substring(0, n - 2);
            }
            small(dc, cx, s(BIG ? 199 : 198), txt, Graphics.TEXT_JUSTIFY_CENTER, s(p == 1 ? 62 : 46));
        }

        // ---- Next sunrise/sunset | altitude (without Complications, fēnix 6: intensity minutes instead of the sun) ----
        var hasSun = Toybox has :Complications;
        var leftTxt = hasSun ? sunTxt : valueText(8);
        var xSun = C - s(7) - smallW(dc, leftTxt) - u(BIG ? 12 : 11);     // more to the left with wide fonts
        xSun = (BIG || C > 150) && xSun < C - s(57) ? xSun : C - s(57);
        if (hasSun) {
            drawSunEvent(dc, xSun, s(BIG ? 222 : 219), sunUp ? COL_ORANGE : COL_DORANGE, sunUp);
        } else {
            xSun = C - s(7) - smallW(dc, leftTxt) - u(14);        // next to the value
            drawIcon(dc, 8, xSun, s(BIG ? 217 : 218));
        }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        small(dc, C - s(7), s(BIG ? 217 : 216), leftTxt, Graphics.TEXT_JUSTIFY_RIGHT, s(56));
        var altTxt = valueText(5);
        small(dc, C + s(7), s(BIG ? 217 : 216), altTxt, Graphics.TEXT_JUSTIFY_LEFT, s(56));
        var xAlt = C + s(7) + smallW(dc, altTxt) + u(12);     // "2412m" needs more room
        drawIcon(dc, 5, xAlt > C + s(57) ? xAlt : C + s(57), s(BIG ? 217 : 215));

        // ---- Altitude "mountain" ----
        drawChart(dc);
    }

    // data field at the upper right: value, small grey unit and the icon at the right end
    function drawField(dc, t, y) {
        if (t == FaceOptions.DATA_NONE) { return; }
        var rm = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
        drawIcon(dc, t, s(204), y);
        var x = s(193);
        if (t == 1 || t == 3) {
            var unit = t == 1 ? "bpm" : "kcal";
            dc.setColor(BIG ? COL_WHITE : COL_LGREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y + s(2), Graphics.FONT_XTINY, unit, rm);
            x -= dc.getTextWidthInPixels(unit, Graphics.FONT_XTINY) + s(BIG ? 4 : 3);
        }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_TINY, valueText(t), rm);
    }

    function drawScale(dc) {
        for (var i = 0; i < hourTicks.size(); i++) {
            var tk = hourTicks[i];
            var even = tk[4] == 1;
            dc.setColor(even ? COL_LGREY : COL_DGREY, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(u(even ? 2 : 1));
            dc.drawLine(tk[0], tk[1], tk[2], tk[3]);
        }
        dc.setPenWidth(1);
        dc.setColor(COL_LGREY, Graphics.COLOR_TRANSPARENT);
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        for (var i = 0; i < numPts.size(); i++) {
            var np = numPts[i];
            dc.drawText(np[0], np[1], Graphics.FONT_XTINY, np[2].format("%02d"), mm);
        }
    }

    // colour of a lit tick/segment at position i of n: yellow -> orange -> red
    function warm(i, n) {
        var f = i.toFloat() / (n - 1);
        if (f < 0.34) { return COL_YELLOW; }
        if (f < 0.67) { return COL_ORANGE; }
        if (f < 0.9) { return COL_DORANGE; }
        return COL_RED;
    }

    function drawBand(dc, ticks as Array<Array<Number>>, t) {
        var lit = litCount(t, BAND_TICKS);
        for (var i = 0; i < BAND_TICKS; i++) {
            var tk = ticks[i];
            if (i < lit) {
                dc.setColor(warm(i, BAND_TICKS), Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(s(4));
            } else {
                dc.setColor(COL_DGREY, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(s(2));
            }
            dc.drawLine(tk[0], tk[1], tk[2], tk[3]);
        }
        dc.setPenWidth(1);
    }

    // 10-segment ring (clockwise from the top) with the weather icon inside
    function drawGauge(dc, x, y, t) {
        var lit = litCount(t, 10);
        var r = s(23);
        dc.setPenWidth(s(5));
        for (var i = 0; i < 10; i++) {
            dc.setColor(i < lit ? warm(i, 10) : COL_DGREY, Graphics.COLOR_TRANSPARENT);
            var a0 = 87 - i * 36;
            dc.drawArc(x, y, r, Graphics.ARC_CLOCKWISE, FaceData.norm(a0), FaceData.norm(a0 - 30));
        }
        dc.setPenWidth(1);
        drawWeather(dc, x, y);
    }

    function drawWeather(dc, x, y) {
        if (wxIcon < 0) {
            dc.setColor(COL_DGREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, Graphics.FONT_XTINY, "--", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
        var night = isNight();
        if (wxIcon == 0) {
            if (night) { drawMoon(dc, x, y, s(8)); } else { drawSun(dc, x, y, s(5)); }
        } else if (wxIcon == 1) {
            if (night) { drawMoon(dc, x - s(4), y - s(4), s(6)); } else { drawSun(dc, x - s(4), y - s(4), s(4)); }
            drawCloud(dc, x + s(2), y + s(3), COL_WHITE);
        } else if (wxIcon == 2) {
            drawCloud(dc, x, y, COL_LGREY);
        } else {
            drawCloud(dc, x, y - s(4), COL_LGREY);
            if (wxIcon == 3) {
                dc.setColor(0x00AAFF, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(u(2));
                for (var i = -1; i <= 1; i++) {
                    var dx = x + i * s(6);
                    dc.drawLine(dx + s(1), y + s(5), dx - s(2), y + s(11));
                }
                dc.setPenWidth(1);
            } else {
                dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
                for (var i = -1; i <= 1; i++) {
                    dc.fillCircle(x + i * s(6), y + s(8) + (i == 0 ? s(3) : 0), u(2));
                }
            }
        }
    }

    function drawSun(dc, x, y, r) {
        dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setPenWidth(u(2));
        for (var i = 0; i < 8; i++) {
            var a = Math.toRadians(i * 45);
            var c = Math.cos(a);
            var sn = Math.sin(a);
            dc.drawLine(x + (r + u(2)) * c, y + (r + u(2)) * sn, x + (r + s(5)) * c, y + (r + s(5)) * sn);
        }
        dc.setPenWidth(1);
    }

    function drawMoon(dc, x, y, r) {
        dc.setColor(0xFFFFAA, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + r / 2 + 1, y - r / 3, r - 1);
    }

    function drawCloud(dc, x, y, col) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - s(11), y - s(7), s(22), s(14), s(5));
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - s(4), y - s(1), s(5));
        dc.fillCircle(x + s(3), y - s(3), s(6));
        dc.fillRoundedRectangle(x - s(10), y, s(20), s(6), s(3));
    }

    // half sun on the horizon with an arrow up (sunrise) or down (sunset)
    function drawSunEvent(dc, x, y, color, up) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(6));
        dc.drawArc(x, y, u(3), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - u(9), y + u(1), u(19), u(1));
        if (up) {
            dc.fillPolygon([[x, y - u(13)], [x - u(3), y - u(10)], [x + u(3), y - u(10)]]);
        } else {
            dc.fillPolygon([[x, y - u(9)], [x - u(3), y - u(12)], [x + u(3), y - u(12)]]);
        }
    }

    // alarm clock
    function drawAlarm(dc, x, y, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawCircle(x, y, u(6));
        dc.drawLine(x, y, x, y - u(3));
        dc.drawLine(x, y, x + u(3), y);
        dc.drawLine(x - u(4), y + u(5), x - u(6), y + u(8));
        dc.drawLine(x + u(4), y + u(5), x + u(6), y + u(8));
        dc.setPenWidth(1);
        dc.fillCircle(x - u(6), y - u(6), u(2));
        dc.fillCircle(x + u(6), y - u(6), u(2));
    }

    function drawBell(dc, x, y, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y - u(1), u(5));
        dc.fillRectangle(x - u(5), y - u(1), u(11), u(4));
        dc.fillRectangle(x - u(7), y + u(3), u(15), u(2));
        dc.fillCircle(x, y + u(6), u(2));
    }

    // icon of each data type in the warm palette, centred on (x, y)
    function drawIcon(dc, t, x, y) {
        if (t == 6) {   // battery: yellow / orange / red
            var b = System.getSystemStats().battery;
            FaceData.drawBatteryIcon(dc, x, y, b, b <= 20 ? COL_RED : (b <= 50 ? COL_ORANGE : COL_YELLOW));
            return;
        }
        if (t == 10) { drawBell(dc, x, y, COL_WHITE); return; }
        if (t == 11) { drawSun(dc, x, y, u(3)); return; }
        dc.setColor(ICON_COLORS[t], Graphics.COLOR_TRANSPARENT);
        if (t == 0) {          // steps
            dc.fillEllipse(x - u(4), y - u(3), u(3), u(5));
            dc.fillEllipse(x + u(4), y + u(1), u(3), u(5));
        } else if (t == 1) {   // heart
            dc.fillCircle(x - u(3), y - u(1), u(4));
            dc.fillCircle(x + u(3), y - u(1), u(4));
            dc.fillPolygon([[x - u(7), y], [x + u(7), y], [x, y + u(7)]]);
        } else if (t == 2) {   // bolt (Body Battery)
            dc.fillPolygon([[x + u(3), y - u(9)], [x - u(5), y + u(1)], [x, y + u(1)], [x - u(3), y + u(9)], [x + u(5), y - u(1)], [x, y - u(1)]]);
        } else if (t == 3) {   // flame (calories)
            dc.fillCircle(x, y + u(3), u(5));
            dc.fillPolygon([[x - u(5), y + u(3)], [x + u(5), y + u(3)], [x + u(1), y - u(9)]]);
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y + u(4), u(2));
        } else if (t == 4) {   // wave (stress)
            FaceData.polyline(dc, x, y, FaceData.WAVE);
        } else if (t == 5) {   // mountain (altitude)
            dc.fillPolygon([[x - u(9), y + u(6)], [x - u(3), y - u(6)], [x + u(1), y - u(1)], [x + u(4), y - u(4)], [x + u(9), y + u(6)]]);
        } else if (t == 7) {   // stairs (floors)
            FaceData.polyline(dc, x, y, FaceData.STAIRS);
        } else if (t == 8) {   // stopwatch (intensity minutes)
            dc.setPenWidth(u(2));
            dc.drawCircle(x, y + u(1), u(6));
            dc.drawLine(x, y + u(1), x, y - u(3));
            dc.setPenWidth(1);
            dc.fillRectangle(x - u(2), y - u(9), u(5), u(2));
        } else if (t == 9) {   // pin (distance)
            dc.fillCircle(x, y - u(3), u(5));
            dc.fillPolygon([[x - u(5), y - u(1)], [x + u(5), y - u(1)], [x, y + u(8)]]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y - u(3), u(2));
        }
    }

    // stacked horizontal bars, narrow at the top and wide at the bottom: the width of each level is the share
    // of the last 4 hours spent at or above that altitude (static decorative shape without history)
    function drawChart(dc) {
        var widths = chartW;
        var col = COL_YELLOW;
        if (widths == null) {
            widths = CHART_STATIC;
            col = 0xAAAA00;
        }
        var wMin = s(4);
        var wMax = s(38);
        var step = s(3);
        var bh = s(2);
        var yb = s(BIG ? 245 : 242);
        for (var i = 0; i < CHART_BARS; i++) {
            var hw = wMin + ((wMax - wMin) * (widths as Array<Float>)[i]).toNumber();
            var y = yb - (CHART_BARS - i) * step + 1;
            dc.setColor(i == chartCur ? COL_DORANGE : col, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(C - hw, y, 2 * hw, bh);
        }
    }

    // ---------- Always-on (only the AMOLED screens need it) ----------

    // true when the resting screen was drawn; MIP screens keep the whole watch face
    (:mip)
    function drawRest(dc, clock, colH, colM, colA) as Boolean { return false; }

    // time in thin outlines and the date, in darker colours, moved a little every minute: far below the 10 % of lit
    // pixels that Garmin allows
    (:amoled)
    function drawRest(dc, clock, colH, colM, colA) as Boolean {
        if (!System.getDeviceSettings().requiresBurnInProtection) { return false; }
        var letra = FaceOptions.get(FaceConfig.LETRAHORA);
        var x = C + s(REST_X[clock.min % 7]);
        var y = C + s(REST_Y[clock.min % 5]);
        var hh = FaceHourFont.hourText(clock);
        var mn = clock.min.format("%02d");
        var f = restFont(letra);
        var wH = dc.getTextWidthInPixels(hh, f);
        var wC = dc.getTextWidthInPixels(":", f);
        var x0 = x - (wH + wC + dc.getTextWidthInPixels(mn, f)) / 2;
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(dim(colH), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0, y, f, hh, lm);
        dc.setColor(dim(colA), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + wH, y, f, ":", lm);
        dc.setColor(dim(colM), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + wH + wC, y, f, mn, lm);
        dc.setColor(0x777777, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - s(46), Graphics.FONT_TINY, dateText(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        return true;
    }

    (:amoled) var restF as WatchUi.FontResource? = null;
    (:amoled) var restIdx as Number = -1;
    (:amoled) const REST_X = [-6, 0, -1, -5, 10, 6, 3];
    (:amoled) const REST_Y = [-4, -8, -14, 14, 2];

    // outlined version of the chosen time font (the watch's own font has none: Condensed)
    (:amoled)
    function restFont(letra as Number) as WatchUi.FontResource {
        if (letra != restIdx) {
            restF = null;
            restF = WatchUi.loadResource(letra == 0 ? Rez.Fonts.FinaLcd : (letra == 3 ? Rez.Fonts.FinaItal : Rez.Fonts.FinaCond)) as WatchUi.FontResource;
            restIdx = letra;
        }
        return restF as WatchUi.FontResource;
    }

    // two thirds of the brightness of a colour
    (:amoled)
    function dim(c as Number) as Number {
        return (((c >> 16) & 0xFF) * 2 / 3) << 16 | (((c >> 8) & 0xFF) * 2 / 3) << 8 | ((c & 0xFF) * 2 / 3);
    }
}
