// Serra - customisable utility watch face for round MIP watches (designed at 260x260, scaled to 240/280 px)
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
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class SerraView extends WatchUi.WatchFace {

    var C = 130;          // screen centre (device pixels)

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

    // weather condition (Weather.CONDITION_* 0..53) -> icon: 0 clear, 1 partly cloudy, 2 cloudy, 3 rain, 4 snow
    const WX_ICON = [0, 1, 2, 3, 4, 2, 3, 4, 2, 2,
                     4, 3, 3, 3, 3, 3, 4, 4, 4, 4,
                     2, 4, 1, 0, 3, 3, 3, 3, 3, 2,
                     2, 3, 2, 2, 4, 2, 3, 2, 2, 2,
                     0, 3, 3, 4, 4, 3, 4, 4, 4, 3,
                     4, 4, 1, 2];

    const BAND_TICKS = 11;     // ticks in each edge band
    const CHART_BARS = 6;      // levels of the altitude "mountain"
    const CHART_STATIC = [0.12, 0.28, 0.44, 0.6, 0.8, 1.0];   // decorative shape without history

    // geometry precomputed in onLayout (device pixels)
    var hourTicks as Array<Array<Number>> = [] as Array<Array<Number>>;   // [x1, y1, x2, y2, even]
    var numPts as Array<Array<Number>> = [] as Array<Array<Number>>;      // [x, y, hour]
    var bandL as Array<Array<Number>> = [] as Array<Array<Number>>;       // [x1, y1, x2, y2], bottom to top
    var bandR as Array<Array<Number>> = [] as Array<Array<Number>>;

    var hourFont;
    var awake = true;

    // values recalculated only every 10 minutes
    var lastSlow = -100;
    var sunTxt = "--:--";
    var sunUp = true;           // next event: sunrise (true) or sunset (false)
    var srSec = null;           // today's sunrise/sunset (seconds since the epoch) for the night icon
    var ssSec = null;
    var wxIcon = -1;            // -1 = no weather
    var wxTemp = null;
    var chartW as Array<Float>? = null;     // width fraction of each level (top to bottom)
    var chartCur = -1;          // level of the current altitude
    var lastElev = null;

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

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
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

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
        dc.drawText(s(59), s(70), Graphics.FONT_XTINY, wxTemp != null ? wxTemp + "°" : "--", rm);

        // ---- Upper right: two data fields, right aligned: value, small unit and icon ----
        drawField(dc, FaceOptions.get(FaceConfig.DIR1), s(54));
        drawField(dc, FaceOptions.get(FaceConfig.DIR2), s(82));
        var t;

        // ---- Date | steps ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var date = (info.day_of_week as String).toUpper() + " " + (info.day as Number).format("%02d") + " " + (info.month as String).toUpper();
        dc.setColor(COL_ORANGE, Graphics.COLOR_TRANSPARENT);
        // a wide date ("THU 17 DEC") moves the row to the right, away from the left band
        var xd = dc.getTextWidthInPixels(date, Graphics.FONT_TINY) - s(101);
        xd = C + (xd > 0 ? xd : 0);
        dc.drawText(xd - s(7), s(104), Graphics.FONT_TINY, date, rm);
        dc.setColor(COL_DGREY, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(xd - 1, s(95), 2, s(19));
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
            dc.setColor(COL_LGREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(s(47), s(144), Graphics.FONT_XTINY, clock.hour < 12 ? "AM" : "PM", mm);
        }
        drawAlarm(dc, s(27), s(155), settings.alarmCount > 0 ? colA : COL_DGREY);

        // ---- Right of the time: notifications ----
        var nc = settings.notificationCount;
        drawBell(dc, s(230), s(152), nc > 0 ? COL_WHITE : COL_DGREY);
        dc.setColor(nc > 0 ? COL_WHITE : COL_DGREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(s(226), s(170), Graphics.FONT_XTINY, nc.format("%d"), mm);

        // ---- Three data columns (icon above the value) between thin lines ----
        dc.setColor(COL_DGREY, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(C - s(75), s(170), s(150), 1);
        dc.fillRectangle(C - s(27), s(175), 1, s(30));
        dc.fillRectangle(C + s(27), s(175), 1, s(30));
        dc.fillRectangle(C, s(210), 1, s(13));      // sunrise/sunset | altitude
        for (var p = 0; p < 3; p++) {
            t = FaceOptions.get(FaceConfig.COLUNA1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            var cx = C + s(50 * (p - 1));
            drawIcon(dc, t, cx, s(182));
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, s(198), Graphics.FONT_XTINY, valueText(t), mm);
        }

        // ---- Next sunrise/sunset | altitude ----
        drawSunEvent(dc, C - s(57), s(219), sunUp ? COL_ORANGE : COL_DORANGE, sunUp);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C - s(7), s(216), Graphics.FONT_XTINY, sunTxt, rm);
        var altTxt = valueText(5);
        dc.drawText(C + s(7), s(216), Graphics.FONT_XTINY, altTxt, lm);
        var xAlt = C + s(7) + dc.getTextWidthInPixels(altTxt, Graphics.FONT_XTINY) + 12;     // "2412m" needs more room
        drawIcon(dc, 5, xAlt > C + s(57) ? xAlt : C + s(57), s(215));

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
            dc.setColor(COL_LGREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y + s(2), Graphics.FONT_XTINY, unit, rm);
            x -= dc.getTextWidthInPixels(unit, Graphics.FONT_XTINY) + s(3);
        }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_TINY, valueText(t), rm);
    }

    // altitude: also uses the last value of the elevation history
    function valueText(t) {
        if (t == 5) {
            var alt = getAltitude();
            return alt != null ? alt.format("%d") + "m" : "--";
        }
        return FaceData.value(t)[0];
    }

    // ---------- Drawing ----------

    function drawScale(dc) {
        for (var i = 0; i < hourTicks.size(); i++) {
            var tk = hourTicks[i];
            var even = tk[4] == 1;
            dc.setColor(even ? COL_LGREY : COL_DGREY, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(even ? 2 : 1);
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

    // number of lit elements (0..n) for data type t
    function litCount(t, n) {
        if (t == FaceOptions.DATA_NONE) { return 0; }
        var f = FaceData.fraction(t);
        if (f == null) { return 0; }
        var k = (f * n + 0.5).toNumber();
        if (k < 0) { k = 0; }
        if (k > n) { k = n; }
        return k;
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

    function isNight() {
        var now = Time.now().value();
        if (srSec != null && ssSec != null) { return now < srSec || now >= ssSec; }
        var h = System.getClockTime().hour;
        return h < 7 || h >= 19;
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
                dc.setPenWidth(2);
                for (var i = -1; i <= 1; i++) {
                    var dx = x + i * s(6);
                    dc.drawLine(dx + s(1), y + s(5), dx - s(2), y + s(11));
                }
                dc.setPenWidth(1);
            } else {
                dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
                for (var i = -1; i <= 1; i++) {
                    dc.fillCircle(x + i * s(6), y + s(8) + (i == 0 ? s(3) : 0), 2);
                }
            }
        }
    }

    function drawSun(dc, x, y, r) {
        dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setPenWidth(2);
        for (var i = 0; i < 8; i++) {
            var a = Math.toRadians(i * 45);
            var c = Math.cos(a);
            var sn = Math.sin(a);
            dc.drawLine(x + (r + 2) * c, y + (r + 2) * sn, x + (r + s(5)) * c, y + (r + s(5)) * sn);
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
        dc.setPenWidth(6);
        dc.drawArc(x, y, 3, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - 9, y + 1, 19, 1);
        if (up) {
            dc.fillPolygon([[x, y - 13], [x - 3, y - 10], [x + 3, y - 10]]);
        } else {
            dc.fillPolygon([[x, y - 9], [x - 3, y - 12], [x + 3, y - 12]]);
        }
    }

    // alarm clock
    function drawAlarm(dc, x, y, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawCircle(x, y, 6);
        dc.drawLine(x, y, x, y - 3);
        dc.drawLine(x, y, x + 3, y);
        dc.drawLine(x - 4, y + 5, x - 6, y + 8);
        dc.drawLine(x + 4, y + 5, x + 6, y + 8);
        dc.setPenWidth(1);
        dc.fillCircle(x - 6, y - 6, 2);
        dc.fillCircle(x + 6, y - 6, 2);
    }

    function drawBell(dc, x, y, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y - 1, 5);
        dc.fillRectangle(x - 5, y - 1, 11, 4);
        dc.fillRectangle(x - 7, y + 3, 15, 2);
        dc.fillCircle(x, y + 6, 2);
    }

    // icon of each data type in the warm palette, centred on (x, y)
    function drawIcon(dc, t, x, y) {
        if (t == 6) {   // battery: yellow / orange / red
            var b = System.getSystemStats().battery;
            FaceData.drawBatteryIcon(dc, x, y, b, b <= 20 ? COL_RED : (b <= 50 ? COL_ORANGE : COL_YELLOW));
            return;
        }
        if (t == 10) { drawBell(dc, x, y, COL_WHITE); return; }
        if (t == 11) { drawSun(dc, x, y, 3); return; }
        dc.setColor(ICON_COLORS[t], Graphics.COLOR_TRANSPARENT);
        if (t == 0) {          // steps
            dc.fillEllipse(x - 4, y - 3, 3, 5);
            dc.fillEllipse(x + 4, y + 1, 3, 5);
        } else if (t == 1) {   // heart
            dc.fillCircle(x - 3, y - 1, 4);
            dc.fillCircle(x + 3, y - 1, 4);
            dc.fillPolygon([[x - 7, y], [x + 7, y], [x, y + 7]]);
        } else if (t == 2) {   // bolt (Body Battery)
            dc.fillPolygon([[x + 3, y - 9], [x - 5, y + 1], [x, y + 1], [x - 3, y + 9], [x + 5, y - 1], [x, y - 1]]);
        } else if (t == 3) {   // flame (calories)
            dc.fillCircle(x, y + 3, 5);
            dc.fillPolygon([[x - 5, y + 3], [x + 5, y + 3], [x + 1, y - 9]]);
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y + 4, 2);
        } else if (t == 4) {   // wave (stress)
            FaceData.polyline(dc, x, y, FaceData.WAVE);
        } else if (t == 5) {   // mountain (altitude)
            dc.fillPolygon([[x - 9, y + 6], [x - 3, y - 6], [x + 1, y - 1], [x + 4, y - 4], [x + 9, y + 6]]);
        } else if (t == 7) {   // stairs (floors)
            FaceData.polyline(dc, x, y, FaceData.STAIRS);
        } else if (t == 8) {   // stopwatch (intensity minutes)
            dc.setPenWidth(2);
            dc.drawCircle(x, y + 1, 6);
            dc.drawLine(x, y + 1, x, y - 3);
            dc.setPenWidth(1);
            dc.fillRectangle(x - 2, y - 9, 5, 2);
        } else if (t == 9) {   // pin (distance)
            dc.fillCircle(x, y - 3, 5);
            dc.fillPolygon([[x - 5, y - 1], [x + 5, y - 1], [x, y + 8]]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y - 3, 2);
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
        var yb = s(242);
        for (var i = 0; i < CHART_BARS; i++) {
            var hw = wMin + ((wMax - wMin) * (widths as Array<Float>)[i]).toNumber();
            var y = yb - (CHART_BARS - i) * step + 1;
            dc.setColor(i == chartCur ? COL_DORANGE : col, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(C - hw, y, 2 * hw, bh);
        }
    }

    // ---------- Slow data ----------

    function updateSun() {
        sunTxt = "--:--";
        sunUp = true;
        srSec = null;
        ssSec = null;
        var sun = FaceSun.times();
        var sr = sun[0];
        var ss = sun[1];
        if (sr == null || ss == null) { return; }
        srSec = sr.value();
        ssSec = ss.value();
        var n = Time.now().value();
        if (n < srSec) {
            sunTxt = fmtMoment(sr);
        } else if (n < ssSec) {
            sunTxt = fmtMoment(ss);
            sunUp = false;
        } else {
            var sr2 = sun[2];
            if (sr2 != null) { sunTxt = fmtMoment(sr2); }
        }
    }

    function fmtMoment(m) {
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        return FaceHourFont.hourText(i) + ":" + (i.min as Number).format("%02d");
    }

    function updateWeather() {
        wxIcon = -1;
        wxTemp = null;
        if (!(Toybox has :Weather)) { return; }
        var cc = Weather.getCurrentConditions();
        if (cc == null) { return; }
        var c = cc.condition;
        if (c != null) {
            wxIcon = (c >= 0 && c < WX_ICON.size()) ? WX_ICON[c] : 2;
        }
        var tc = cc.temperature;
        if (tc != null) {
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                tc = tc * 9.0 / 5.0 + 32;
            }
            wxTemp = Math.round(tc).toNumber().format("%d");
        }
    }

    // Last 4 hours of elevation -> width of each level of the "mountain"
    function updateElevation() {
        chartW = null;
        chartCur = -1;
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getElevationHistory)) { return; }
        var it = SensorHistory.getElevationHistory({
            :period => new Time.Duration(4 * 3600),
            :order => SensorHistory.ORDER_OLDEST_FIRST
        });
        var vals = [] as Array<Float>;
        var mn = 99999.0;
        var mx = -99999.0;
        var smp = it.next();
        while (smp != null) {
            if (smp.data != null) {
                var v = smp.data.toFloat();
                vals.add(v);
                if (v < mn) { mn = v; }
                if (v > mx) { mx = v; }
            }
            smp = it.next();
        }
        var n = vals.size();
        if (n < 2) { return; }
        lastElev = vals[n - 1];
        var range = mx - mn;
        if (range < 20.0) { mn -= (20.0 - range) / 2; range = 20.0; }

        // level of each sample (0 = bottom .. CHART_BARS-1 = top), then cumulative from the top
        var cnt = new Array<Number>[CHART_BARS];
        for (var b = 0; b < CHART_BARS; b++) { cnt[b] = 0; }
        for (var i = 0; i < n; i++) {
            cnt[level(vals[i], mn, range)] += 1;
        }
        var w = new Array<Float>[CHART_BARS];
        var acc = 0;
        for (var b = CHART_BARS - 1; b >= 0; b--) {
            acc += cnt[b];
            w[CHART_BARS - 1 - b] = acc.toFloat() / n;     // index 0 = top bar
        }
        chartW = w;
        chartCur = CHART_BARS - 1 - level(vals[n - 1], mn, range);
    }

    function level(v, mn, range) as Number {
        var l = ((v - mn) / range * CHART_BARS).toNumber();
        if (l < 0) { l = 0; }
        if (l >= CHART_BARS) { l = CHART_BARS - 1; }
        return l;
    }

    function getAltitude() {
        var info = Activity.getActivityInfo();
        if (info != null && info.altitude != null) { return info.altitude.toNumber(); }
        if (lastElev != null) { return lastElev.toNumber(); }
        return null;
    }
}
