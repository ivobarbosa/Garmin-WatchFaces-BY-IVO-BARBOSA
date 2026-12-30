// Basalto - hexagonal data watch face (MIP 240/260/280 px)
// Author: Ivo Barbosa
//
// Layout (designed at 260 px, every coordinate goes through s()):
//   centre: hexagon with the hours above the minutes; seconds (awake only) in its right corner and the number of
//           notifications (if any) in its left corner
//   6 lines from the corners of the hexagon to the edge make 6 sectors:
//   top: weather, temperature and date; bottom: heart rate of the last 4 hours and the next sunrise/sunset
//   4 side sectors: one data field each, with its level in an arc on the edge
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

(:color)
class BasaltoView extends WatchUi.WatchFace {

    var C as Number = 130;          // screen centre (device pixels)
    const COL_WHITE = 0xFFFFFF;
    const COL_LIGHT = 0xAAAAAA;
    const COL_DARK  = 0x555555;
    const COL_BLUE  = 0x00AAFF;
    const COL_VIOLET = 0xAA55FF;
    const COL_PINK  = 0xFF0055;
    const COL_YELLOW = 0xFFFF00;
    const CENTRE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    const HEX_R = 70;               // hexagon: centre to corner
    const BARS = 24;                // heart rate chart: 24 bars of 10 minutes
    const BAR_SEC = 600;

    // colours of the data types, same order as FaceOptions.DATA_NAMES
    var dataColors as Array<Number> = [0xAA55FF, 0xFF0055, 0x00AAFF, 0xFF5500, 0xFFAA00, 0x00FFAA, 0x00FF00,
                                       0xAAFF00, 0xFFFF00, 0xFF55AA, 0xFFFFFF, 0xFFFF00, 0x555555];
    // texts on the face: Portuguese on a watch set to Portuguese, English on the others
    var days as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

    // label under the value of each side sector (same order as FaceOptions.DATA_NAMES), long and short form
    var labels as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["PASSOS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALTITUDE", "BATERIA", "ANDARES", "MIN INT", "DIST.", "NOTIF.", "SOLAR", ""]
        : ["STEPS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALTITUDE", "BATTERY", "FLOORS", "INT MIN", "DIST.", "NOTIF.", "SOLAR", ""];
    var shortLabels as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["PASSOS", "BPM", "BODY", "KCAL", "STRESS", "ALT.", "BAT.", "AND.", "MIN", "DIST.", "NOTIF.", "SOLAR", ""]
        : ["STEPS", "BPM", "BODY", "KCAL", "STRESS", "ALT.", "BATT.", "FLRS", "MIN", "DIST.", "NOTIF.", "SOLAR", ""];

    var hourFont as BasaltoHourFont;
    var dataFont as WatchUi.FontResource;    // medium size (dados_fonts.py), for values too wide for FONT_TINY
    var awake as Boolean = true;

    // values recalculated only every 5 minutes
    var lastSlow as Number = -100;
    var sunRise as Time.Moment? = null;      // today
    var sunSet as Time.Moment? = null;       // today
    var sunRise2 as Time.Moment? = null;     // tomorrow
    var hr as Array<Number>;                 // average of each bar, oldest first (0 = no data)
    var altMin as Float? = null;             // altitude range of the last 4 hours
    var altMax as Float? = null;

    function initialize() {
        WatchFace.initialize();
        hourFont = new BasaltoHourFont();
        dataFont = WatchUi.loadResource(Rez.Fonts.Dados) as WatchUi.FontResource;
        hr = new Array<Number>[BARS];
        for (var i = 0; i < BARS; i++) { hr[i] = 0; }
    }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
    }

    // design value (260 px screen) -> device pixels
    function s(v as Numeric) as Number { return FaceScale.s(v); }

    // pixel size of the original -> device pixels: unchanged on the MIP screens, scaled on the AMOLED ones (390 px and more)
    function u(v as Numeric) as Numeric { return FaceScale.px(v); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var clock = System.getClockTime();
        var nowMin = clock.hour * 60 + clock.min;
        if (nowMin < lastSlow || nowMin - lastSlow >= 5) {
            updateSun();
            updateHeartRate();
            updateAltitudeRange();
            lastSlow = nowMin;
        }
        var settings = System.getDeviceSettings();
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE) as Number;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // resting screen, only on the AMOLED watches
        if (!awake) {
            if (FaceRest.draw(dc, BasaltoOptions.font(), FaceHourFont.hourText(clock), clock.min, FaceOptions.color(FaceConfig.CORHORAS), FaceOptions.color(FaceConfig.CORMINUTOS), true)) { return; }
        }

        drawHexagon(dc, colA);

        // ---- Time ----
        var font = hourFont.get(dc, BasaltoOptions.font(), s(76));
        dc.setColor(FaceOptions.color(FaceConfig.CORHORAS), Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(102), font, FaceHourFont.hourText(clock), CENTRE);
        dc.setColor(FaceOptions.color(FaceConfig.CORMINUTOS), Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(158), font, clock.min.format("%02d"), CENTRE);
        if (awake) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(s(182), s(130), FaceFont.xt(), clock.sec.format("%02d"), CENTRE);
        }
        var notif = settings.notificationCount;
        if (notif != null && notif > 0) {
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.drawText(s(78), s(130), FaceFont.xt(), notif > 9 ? "9+" : notif.format("%d"), CENTRE);
        }

        // ---- Top: weather and date ----
        drawWeather(dc, settings);
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(C, s(51), FaceFont.tiny(), days[(info.day_of_week as Number) - 1] + " " + (info.day as Number).format("%d"), CENTRE);

        // ---- Side sectors: centre of the icon, of the value, start angle of the arc and its direction ----
        drawField(dc, FaceConfig.DADOCIMAESQ, 52, 68, 46, 91, 124, 1);
        drawField(dc, FaceConfig.DADOCIMADIR, 208, 68, 214, 91, 56, -1);
        drawField(dc, FaceConfig.DADOBAIXOESQ, 50, 166, 55, 187, 184, 1);
        drawField(dc, FaceConfig.DADOBAIXODIR, 210, 166, 205, 187, 356, -1);

        // ---- Bottom: heart rate chart and next sunrise/sunset ----
        drawChart(dc);
        if (Toybox has :Complications) {
            drawSun(dc, settings.is24Hour);
        } else {        // the fēnix 6 does not give the sun: calories
            var kcal = FaceData.value(3)[0] as String;
            var kx = C - (s(20) + dc.getTextWidthInPixels(kcal, FaceFont.xt())) / 2 + s(8);
            drawIcon(dc, 3, kx, s(237), dataColors[3]);
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(kx + s(12), s(238), FaceFont.xt(), kcal, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // ---------- Drawing ----------

    function drawHexagon(dc, colA as Number) as Void {
        var r = HEX_R * FaceScale.k;
        var edge = 127 * FaceScale.k;
        var px = 0;
        var py = 0;
        for (var i = 0; i <= 6; i++) {
            var a = i * Math.PI / 3;
            var cs = Math.cos(a);
            var sn = Math.sin(a);
            var x = Math.round(C + r * cs).toNumber();
            var y = Math.round(C + r * sn).toNumber();
            if (i > 0) {
                dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(u(2));
                dc.drawLine(x, y, Math.round(C + edge * cs).toNumber(), Math.round(C + edge * sn).toNumber());
                dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(u(3));
                dc.drawLine(px, py, x, y);
            }
            px = x;
            py = y;
        }
        dc.setPenWidth(1);
    }

    // one side sector; the arc spans 52 degrees and fills from a0 (dir 1 = counter-clockwise, -1 = clockwise)
    function drawField(dc, opt as Number, ix as Number, iy as Number, vx as Number, vy as Number, a0 as Number, dir as Number) as Void {
        var t = FaceOptions.get(opt) as Number;
        if (t == FaceOptions.DATA_NONE) { return; }
        var v = FaceData.value(t);
        var txt = v[0] as String;
        var col = dataColors[t];
        drawIcon(dc, t, s(ix), s(iy), col);
        drawValue(dc, txt, s(vx), s(vy) + u(2), iy < 100);
        drawLabel(dc, t, s(vx), s(iy < 100 ? vy + 16 : vy + 18), iy < 100);

        var way = dir > 0 ? Graphics.ARC_COUNTER_CLOCKWISE : Graphics.ARC_CLOCKWISE;
        dc.setPenWidth(s(5));
        dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(C, C, s(124), way, a0, a0 + dir * 52);
        var f = level(t, v[1] as Float?);
        if (f != null) {
            var span = (52 * (f > 1.0 ? 1.0 : f)).toNumber();
            if (span >= 1) {
                dc.setColor(col, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(C, C, s(124), way, a0, a0 + dir * span);
            }
        }
        dc.setPenWidth(1);
    }

    // value of a side sector, in the largest font that fits between the edge arc and the lines of the sector
    // (y = middle of the digits; worked out on the left side, a right sector is its mirror image)
    function drawValue(dc, txt as String, x as Number, y as Number, top as Boolean) as Void {
        var right = x > C;
        var xm = right ? 2 * C - x : x;
        var h = s(8);
        var dy = top ? C - y + h : y + h - C;                    // the edge of the digits farthest from the centre
        var r = s(124) - s(5) / 2 - u(3);
        var lo = C - Math.sqrt(r * r - dy * dy);
        var hi = top ? C - s(HEX_R) + (C - y - h) * 0.5774 - u(6)
                     : C - s(HEX_R) / 2 - (y + h - C - s(HEX_R) * 0.866) * 0.5774 - u(4);
        var font = FaceFont.tiny() as Graphics.FontType;
        // from 100 km (or miles) up, without decimals: otherwise it would run over the lines of the sector
        var dot = txt.find(".");
        if (dot != null && dot >= 3) { txt = (txt.substring(0, dot) as String) + txt.substring(dot + 2, txt.length()); }
        var up = u(2);                                              // the text sits this much below y
        var w = dc.getTextWidthInPixels(txt, font);
        if (w > hi - lo) { font = dataFont; up = u(3); w = dc.getTextWidthInPixels(txt, font); }
        if (w > hi - lo) { font = FaceFont.xt(); up = u(2); w = dc.getTextWidthInPixels(txt, font); }
        if (xm + w / 2 > hi) { xm = (hi - w / 2).toNumber(); }
        if (xm - w / 2 < lo) { xm = Math.ceil(lo + w / 2.0).toNumber(); }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(right ? 2 * C - xm : xm, y - up, font, txt, CENTRE);
    }

    // small grey label under the value, kept between the edge arc and the lines of the sector (the room is
    // worked out on the left side; a right sector is its mirror image)
    function drawLabel(dc, t as Number, x as Number, y as Number, top as Boolean) as Void {
        var right = x > C;
        var xm = right ? 2 * C - x : x;
        var yb = y + dc.getFontHeight(FaceFont.xt()) / 4;     // lower edge of the capitals
        var dy = (yb - C).abs();
        var r = s(124) - s(5) / 2 - u(2);
        var lo = C - Math.sqrt(r * r - dy * dy) + u(1);
        var hi = top ? C - s(HEX_R) + (C - yb) * 0.5774 - u(3)                       // edge of the hexagon
                     : C - s(HEX_R) / 2 - (yb - C - s(HEX_R) * 0.866) * 0.5774 - u(4); // line from the lower corner
        var txt = labels[t];
        var w = dc.getTextWidthInPixels(txt, FaceFont.xt());
        if (w > hi - lo) {
            txt = shortLabels[t];
            w = dc.getTextWidthInPixels(txt, FaceFont.xt());
        }
        if (w > hi - lo) { return; }       // no room even for the short form (the icon still says what it is)
        if (xm - w / 2 < lo) { xm = (lo + w / 2).toNumber(); }
        if (xm + w / 2 > hi) { xm = (hi - w / 2).toNumber(); }
        dc.setColor(COL_LIGHT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(right ? 2 * C - xm : xm, y, FaceFont.xt(), txt, CENTRE);
    }

    // level 0..1 of the arc: the goal or percentage of the data; heart rate = 40 to 190 bpm;
    // altitude = between the lowest and the highest point of the last 4 hours
    function level(t as Number, f as Float?) as Float? {
        if (t == 1) {
            var h = FaceData.heartRate();
            return h != null ? ((h as Number) - 40) / 150.0 : null;
        }
        if (t == 5) {
            var a = FaceData.altitude();
            var lo = altMin;
            var hi = altMax;
            if (a == null || lo == null || hi == null || hi - lo < 5.0) { return null; }
            return ((a as Number) - lo) / (hi - lo);
        }
        return f;
    }

    function drawChart(dc) as Void {
        var lo = 300;
        var hi = 0;
        for (var i = 0; i < BARS; i++) {
            if (hr[i] > 0) {
                if (hr[i] < lo) { lo = hr[i]; }
                if (hr[i] > hi) { hi = hr[i]; }
            }
        }
        // at least 40 bpm from bottom to top, so that a quiet period looks quiet
        if (hi - lo < 40) { hi = lo + 40; }
        var step = s(3);
        var x0 = C - (BARS * step) / 2;
        var yb = s(224);
        var hMax = s(26);
        for (var i = 0; i < BARS; i++) {
            var h = u(2);
            var col = COL_DARK;
            if (hr[i] > 0) {
                h = u(3) + (hMax - u(3)) * (hr[i] - lo) / (hi - lo);
                col = hr[i] >= 120 ? COL_PINK : (hr[i] >= 90 ? COL_VIOLET : COL_BLUE);
            }
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x0 + i * step, yb - h, step - u(1), h);
        }
    }

    function drawSun(dc, is24 as Boolean) as Void {
        var m = null as Time.Moment?;
        var rise = true;
        var now = Time.now().value();
        var r1 = sunRise;
        var s1 = sunSet;
        if (r1 != null && now < r1.value()) { m = r1; }
        else if (s1 != null && now < s1.value()) { m = s1; rise = false; }
        else { m = sunRise2; }
        var txt = "--:--";
        if (m != null) {
            var i = Gregorian.info(m, Time.FORMAT_SHORT);
            var h = i.hour as Number;
            if (!is24) { h = h % 12; if (h == 0) { h = 12; } }
            txt = h.format(is24 ? "%02d" : "%d") + ":" + (i.min as Number).format("%02d");
        }
        var w = dc.getTextWidthInPixels(txt, FaceFont.xt());
        var x = C - (s(22) + w) / 2 + s(9);
        var y = s(238);
        // half sun on the horizon, arrow up = sunrise, down = sunset
        dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
        shape(dc, x, y, [[-7, 4], [-5, 0], [-2, -2], [2, -2], [5, 0], [7, 4]]);
        dc.fillRectangle(x - s(9), y + s(5), s(18), u(2));
        shape(dc, x, y, rise ? [[-3, -5], [0, -9], [3, -5]] : [[-3, -9], [3, -9], [0, -5]]);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + s(13), y, FaceFont.xt(), txt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // filled polygon around (x, y), points designed for 260 px
    function shape(dc, x as Number, y as Number, pts as Array<Array<Number>>) as Void {
        var out = new Array<Array<Number>>[pts.size()];
        for (var i = 0; i < pts.size(); i++) { out[i] = [x + s(pts[i][0]), y + s(pts[i][1])]; }
        dc.fillPolygon(out);
    }

    // open line around (x, y)
    function line(dc, x as Number, y as Number, pts as Array<Array<Number>>) as Void {
        dc.setPenWidth(u(2));
        for (var i = 1; i < pts.size(); i++) {
            dc.drawLine(x + s(pts[i - 1][0]), y + s(pts[i - 1][1]), x + s(pts[i][0]), y + s(pts[i][1]));
        }
        dc.setPenWidth(1);
    }

    // Basalto's own angular icons, one per data type
    function drawIcon(dc, t as Number, x as Number, y as Number, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        if (t == 0) {          // steps: shoe
            shape(dc, x, y, [[-8, -6], [-3, -6], [0, -1], [8, 1], [8, 4], [-8, 4]]);
            dc.fillRectangle(x - s(8), y + s(6), s(16) + u(1), u(2));
        } else if (t == 1) {   // heart rate: pulse
            line(dc, x, y, [[-9, 0], [-4, 0], [-1, -7], [2, 7], [4, 0], [9, 0]]);
        } else if (t == 2) {   // Body Battery: person
            dc.fillCircle(x, y - s(5), s(3));
            shape(dc, x, y, [[-6, 8], [-6, 2], [-3, -1], [3, -1], [6, 2], [6, 8]]);
        } else if (t == 3) {   // calories: angular flame
            shape(dc, x, y, [[1, -9], [6, 0], [5, 6], [2, 8], [-2, 8], [-5, 6], [-6, 1], [-3, -3], [-1, 0]]);
        } else if (t == 4) {   // stress: zigzag between two lines
            line(dc, x, y, [[-9, 4], [-5, -4], [-1, 4], [3, -4], [7, 4]]);
            dc.fillRectangle(x - s(9), y + s(7), s(17), u(2));
        } else if (t == 5) {   // altitude: two peaks
            shape(dc, x, y, [[-9, 6], [-2, -7], [5, 6]]);
            shape(dc, x, y, [[3, 0], [5, -2], [10, 6], [7, 6]]);
        } else if (t == 6) {   // battery: upright cell with its level
            var b = System.getSystemStats().battery;
            dc.setPenWidth(u(2));
            dc.drawRectangle(x - s(5), y - s(6), s(10), s(14));
            dc.setPenWidth(1);
            dc.fillRectangle(x - s(2), y - s(9), s(4), s(2));
            var h = (s(10) * b / 100.0).toNumber();
            if (h > 0) { dc.fillRectangle(x - s(3), y + s(6) - h, s(6), h); }
        } else if (t == 7) {   // floors: solid steps
            shape(dc, x, y, [[-8, 7], [-8, 3], [-3, 3], [-3, -2], [2, -2], [2, -7], [8, -7], [8, 7]]);
        } else if (t == 8) {   // intensity minutes: double chevron
            shape(dc, x, y, [[-8, -7], [-4, -7], [1, 0], [-4, 7], [-8, 7], [-3, 0]]);
            shape(dc, x, y, [[0, -7], [4, -7], [9, 0], [4, 7], [0, 7], [5, 0]]);
        } else if (t == 9) {   // distance: route between two points
            line(dc, x, y, [[-6, 5], [-1, 5], [1, -5], [6, -5]]);
            dc.fillCircle(x - s(7), y + s(5), s(3));
            dc.fillCircle(x + s(7), y - s(5), s(3));
        } else if (t == 10) {  // notifications: speech bubble
            shape(dc, x, y, [[-8, -7], [8, -7], [8, 3], [0, 3], [-4, 8], [-4, 3], [-8, 3]]);
        } else if (t == 11) {  // solar intensity: hexagonal sun with rays
            shape(dc, x, y, [[4, 0], [2, 4], [-2, 4], [-4, 0], [-2, -4], [2, -4]]);
            for (var i = 0; i < 6; i++) {
                var a = i * Math.PI / 3;
                dc.setPenWidth(u(2));
                dc.drawLine(x + s(6 * Math.cos(a)), y + s(6 * Math.sin(a)), x + s(9 * Math.cos(a)), y + s(9 * Math.sin(a)));
            }
            dc.setPenWidth(1);
        }
    }

    // icon + temperature (in the unit of the watch), centred at the top
    function drawWeather(dc, settings as System.DeviceSettings) as Void {
        var txt = "--";
        var cond = -1;
        var cc = (Toybox has :Weather) ? Weather.getCurrentConditions() : null;
        if (cc != null) {
            if (cc.condition != null) { cond = cc.condition as Number; }
            if (cc.temperature != null) {
                var tc = (cc.temperature as Numeric).toFloat();
                if (settings.temperatureUnits == System.UNIT_STATUTE) { tc = tc * 9.0 / 5.0 + 32.0; }
                txt = Math.round(tc).toNumber().format("%d") + "°";
            }
        }
        var w = dc.getTextWidthInPixels(txt, FaceFont.tiny());
        var x0 = C - (s(26) + w) / 2;
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + s(26), s(26), FaceFont.tiny(), txt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        drawSky(dc, weatherKind(cond), x0 + s(10), s(25));
    }

    // 0 clear, 1 partly cloudy, 2 cloudy, 3 rain, 4 snow, 5 storm (same groups as Meridiano)
    function weatherKind(c as Number) as Number {
        if (c == 0 || c == 23 || c == 40) { return 0; }
        if (c == 1 || c == 22) { return 1; }
        if (c == 3 || c == 11 || c == 13 || c == 14 || c == 15 || c == 24 || c == 25 || c == 26 || c == 27 || c == 31 || c == 45) { return 3; }
        if (c == 4 || c == 7 || c == 10 || c == 16 || c == 17 || c == 18 || c == 19 || c == 21 || c == 34 || c == 43 || c == 44) { return 4; }
        if (c == 6 || c == 12 || c == 28 || c == 32 || c == 36 || c == 41 || c == 42) { return 5; }
        return 2;
    }

    function drawSky(dc, kind as Number, x as Number, y as Number) as Void {
        if (kind == 0) {
            drawIcon(dc, 11, x, y, COL_YELLOW);
            return;
        }
        if (kind == 1) {
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + s(5), y - s(4), s(5));
        }
        var cy = kind >= 3 ? y - s(3) : y + s(1);
        dc.setColor(kind == 1 ? COL_WHITE : COL_LIGHT, Graphics.COLOR_TRANSPARENT);
        shape(dc, x, cy, [[-10, 6], [-10, 1], [-7, -2], [-4, -2], [-2, -6], [4, -6], [7, -1], [10, 2], [10, 6]]);
        if (kind == 3) {
            dc.setColor(COL_BLUE, Graphics.COLOR_TRANSPARENT);
            for (var i = -1; i <= 1; i++) { line(dc, x + s(6 * i), cy, [[1, 8], [-1, 13]]); }
        } else if (kind == 4) {
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            for (var i = -1; i <= 1; i++) { dc.fillRectangle(x + s(6 * i) - u(1), cy + s(i == 0 ? 11 : 8), u(3), u(3)); }
        } else if (kind == 5) {
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            shape(dc, x, cy, [[1, 5], [-4, 11], [0, 11], [-2, 15], [4, 9], [1, 9]]);
        }
    }

    // ---------- Slow data ----------

    function updateSun() as Void {
        sunRise = null;
        sunSet = null;
        sunRise2 = null;
        var sun = FaceSun.times();
        sunRise = sun[0];
        sunSet = sun[1];
        sunRise2 = sun[2];
    }

    // average heart rate of each 10 minutes of the last 4 hours
    function updateHeartRate() as Void {
        var sum = new Array<Number>[BARS];
        var cnt = new Array<Number>[BARS];
        for (var i = 0; i < BARS; i++) { sum[i] = 0; cnt[i] = 0; hr[i] = 0; }
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getHeartRateHistory)) { return; }
        var it = SensorHistory.getHeartRateHistory({:period => new Time.Duration(BARS * BAR_SEC), :order => SensorHistory.ORDER_NEWEST_FIRST});
        var now = Time.now().value();
        var smp = it.next();
        var guard = 0;
        while (smp != null && guard < 400) {        // keep the work bounded
            var d = smp.data;
            if (d != null && d > 0 && d < 250) {
                var i = BARS - 1 - (now - smp.when.value()) / BAR_SEC;
                if (i < 0) { break; }
                if (i < BARS) {
                    sum[i] += d.toNumber();
                    cnt[i] += 1;
                }
            }
            smp = it.next();
            guard++;
        }
        for (var i = 0; i < BARS; i++) {
            if (cnt[i] > 0) { hr[i] = sum[i] / cnt[i]; }
        }
    }

    function updateAltitudeRange() as Void {
        altMin = null;
        altMax = null;
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getElevationHistory)) { return; }
        var it = SensorHistory.getElevationHistory({:period => new Time.Duration(4 * 3600)});
        var lo = it.getMin();
        var hi = it.getMax();
        if (lo != null && hi != null) {
            altMin = lo.toFloat();
            altMax = hi.toFloat();
        }
    }
}
