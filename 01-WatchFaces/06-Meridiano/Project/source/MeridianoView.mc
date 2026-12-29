// Meridiano - customisable utility watch face with a 24-hour daylight ring (MIP 240/260/280 px)
// Author: Ivo Barbosa
//
// Layout (designed at 260 px, every coordinate goes through s()):
//   outer 24-hour ring: noon at the top, midnight at the bottom; hour numbers every 3 h, hourly ticks,
//   daylight arc (sunrise -> sunset) in the accent colour and a white triangle at the current time of day
//   top: battery; upper grid: weather + date | calories + 7-day steps histogram
//   centre: time (customisable font/colours), AM/PM box, seconds (awake only), Bluetooth and alarm status
//   row of 3 data fields; lower grid: 2 data fields (label + value); bottom: 1 small data field
//   In the lower-right field and the bottom field the option "Nenhum" (none) shows the sun:
//   next sunrise/sunset time and the time left until it.
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

(:color)
class MeridianoView extends WatchUi.WatchFace {

    var C = 130;          // screen centre (device pixels)
    const COL_WHITE = 0xFFFFFF;
    const COL_LIGHT = 0xAAAAAA;
    const COL_DARK  = 0x555555;
    const COL_BLUE  = 0x00AAFF;
    const COL_YELLOW = 0xFFFF00;

    // icon ids beyond the FaceData types (0..11)
    const IC_NONE = -1;
    const IC_WEATHER = 100;
    const IC_BATTERY = 101;
    const IC_RISE = 102;
    const IC_SET = 103;
    const ICON_W = 18;    // pixels of the MIP screens, through u() like the icons
    const GAP = 4;

    // short labels of the data types (lower grid), same order as FaceOptions.DATA_NAMES
    // texts on the face: Portuguese on a watch set to Portuguese, English on the others
    var labels as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["PASSOS", "FC", "B. BATT", "CALORIAS", "STRESS", "ALTITUDE", "BATERIA", "ANDARES", "INTENS.", "DIST.", "NOTIF.", "SOLAR", ""]
        : ["STEPS", "HR", "B. BATT", "CALORIES", "STRESS", "ALTITUDE", "BATTERY", "FLOORS", "INTENS.", "DIST.", "NOTIF.", "SOLAR", ""];
    var sunLabels as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["NASCER", "OCASO"] : ["SUNRISE", "SUNSET"];
    var days as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

    var hourFont;
    var awake = true;

    // values recalculated only every 10 minutes
    var lastSlow = -100;
    var sunRise as Time.Moment? = null;      // today
    var sunSet as Time.Moment? = null;       // today
    var sunRise2 as Time.Moment? = null;     // tomorrow
    var riseMin = -1;                        // minutes of the day (daylight arc)
    var setMin = -1;
    var hist as Array<Number> = [-1, -1, -1, -1, -1, -1];   // steps of the previous 6 days, oldest first
    var weatherCond = -1;

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        C = dc.getWidth() / 2;
        FaceScale.init(dc);
    }

    // design value (260 px screen) -> device pixels
    function s(v) { return FaceScale.s(v); }

    // pixel size of the original -> device pixels: unchanged on the MIP screens, scaled on the AMOLED ones (390 px and more)
    function u(v as Numeric) as Numeric { return FaceScale.px(v); }

    function onExitSleep() { awake = true; WatchUi.requestUpdate(); }
    function onEnterSleep() { awake = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var clock = System.getClockTime();
        var nowMin = clock.hour * 60 + clock.min;
        if (nowMin < lastSlow || nowMin - lastSlow >= 10) {
            updateSun();
            updateHistory();
            lastSlow = nowMin;
        }
        var settings = System.getDeviceSettings();
        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // resting screen, only on the AMOLED watches
        if (!awake) {
            if (FaceRest.draw(dc, FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min, colH, colM, false)) { return; }
        }

        drawRing(dc, nowMin, colA);
        drawGrid(dc);

        // ---- Top: battery ----
        var batt = System.getSystemStats().battery;
        drawGroup(dc, C, s(41), IC_BATTERY, batt.format("%d") + "%", s(80), false, batt <= 15 ? 0xFF5555 : COL_WHITE, colA);

        // ---- Upper grid: weather + date (left), calories + steps histogram (right) ----
        var cc = Weather.getCurrentConditions();
        var temp = "--";
        weatherCond = -1;
        if (cc != null) {
            if (cc.condition != null) { weatherCond = cc.condition as Number; }
            if (cc.temperature != null) {
                var tc = (cc.temperature as Numeric).toFloat();
                if (settings.temperatureUnits == System.UNIT_STATUTE) { tc = tc * 9.0 / 5.0 + 32.0; }
                temp = Math.round(tc).toNumber().format("%d") + "°";
            }
        }
        drawGroup(dc, C - s(34), s(65), IC_WEATHER, temp, s(58), true, COL_WHITE, colA);
        drawCalories(dc, C + s(33), s(65), colA);

        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var dw = days[(info.day_of_week as Number) - 1];
        var dd = " " + (info.day as Number).format("%d");
        var wD = dc.getTextWidthInPixels(dw, FaceFont.tiny());
        var x0 = C - s(35) - (wD + dc.getTextWidthInPixels(dd, FaceFont.tiny())) / 2;
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0, s(87), FaceFont.tiny(), dw, lm);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + wD, s(87), FaceFont.tiny(), dd, lm);

        drawHistogram(dc, colA);

        // ---- Time (colon in the accent colour) ----
        var letra = FaceOptions.get(FaceConfig.LETRAHORA);
        hourFont.drawTime(dc, C, s(124), letra, FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, colA, colM);
        if (!settings.is24Hour) {
            var bx = s(45);
            var by = s(137);
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(bx - s(15), by - s(8), s(30), s(17), u(3));
            dc.drawText(bx, by, FaceFont.xt(), clock.hour < 12 ? "AM" : "PM", mm);
        }
        if (awake) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(s(215), s(137), FaceFont.xt(), clock.sec.format("%02d"), mm);
        }
        drawBluetooth(dc, s(45), s(111), settings.phoneConnected ? COL_BLUE : COL_DARK);
        drawAlarm(dc, s(215), s(111), settings.alarmCount > 0 ? COL_WHITE : COL_DARK);

        // ---- Row of 3 data fields ----
        for (var p = 0; p < 3; p++) {
            var t = FaceOptions.get(FaceConfig.LINHA1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            drawGroup(dc, C + s(52 * (p - 1)), s(164), t, FaceData.value(t)[0] as String, s(FaceScale.k > 1.2 ? 50 : 52), true, COL_WHITE, colA);
        }

        // ---- Lower grid: label + value ----
        var ev = nextSunEvent();
        var hasSun = Toybox has :Complications;    // without it (fēnix 6) the watch gives no sunrise or sunset: distance and altitude instead
        for (var p = 0; p < 2; p++) {
            var t = FaceOptions.get(FaceConfig.GRELHAESQ + p);
            if (p == 1 && t == FaceOptions.DATA_NONE && !hasSun) { t = 9; }
            var cx = C + (p == 0 ? -s(33) : s(33));
            if (t == FaceOptions.DATA_NONE) {
                if (p == 0) { continue; }
                // right field, "none": next sunrise / sunset
                var rise = (ev == null) || (ev[1] as Boolean);
                drawLabel(dc, cx, p, rise ? IC_RISE : IC_SET, sunLabels[rise ? 0 : 1], colA);
                drawGroup(dc, cx, s(208), IC_NONE, ev != null ? fmtMoment(ev[0] as Time.Moment, settings.is24Hour) : "--:--",
                          s(60), true, COL_WHITE, colA);
            } else {
                drawLabel(dc, cx, p, t, labels[t], colA);
                drawGroup(dc, cx, s(208), IC_NONE, FaceData.value(t)[0] as String, s(60), true, COL_WHITE, colA);
            }
        }

        // ---- Bottom: small field ("none" = time left until the next sunrise/sunset) ----
        var tb = FaceOptions.get(FaceConfig.RODAPE);
        if (tb == FaceOptions.DATA_NONE && !hasSun) { tb = 5; }
        if (tb == FaceOptions.DATA_NONE) {
            var txt = "--";
            var rise = true;
            if (ev != null) {
                rise = ev[1] as Boolean;
                var left = ((ev[0] as Time.Moment).value() - Time.now().value()) / 60;
                txt = left >= 60 ? (left / 60).format("%d") + "h" + (left % 60).format("%02d") : left.format("%d") + "m";
            }
            drawGroup(dc, C, s(233), rise ? IC_RISE : IC_SET, txt, s(80), false, COL_LIGHT, colA);
        } else {
            drawGroup(dc, C, s(233), tb, FaceData.value(tb)[0] as String, s(80), false, COL_WHITE, colA);
        }
    }

    // ---------- Drawing ----------

    // point of the 24 h ring for a minute of the day (noon at the top, clockwise)
    function ringX(m, r) { return C + r * Math.sin(Math.toRadians(m * 0.25 + 180)); }
    function ringY(m, r) { return C - r * Math.cos(Math.toRadians(m * 0.25 + 180)); }
    // Garmin arc angle (0 = 3 o'clock, counter-clockwise) for a minute of the day
    function arcDeg(m) { return FaceData.norm((-90 - m / 4).toNumber()); }

    function drawRing(dc, nowMin, colA) {
        var rArc = s(117);
        // night track + daylight arc
        dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawCircle(C, C, rArc);
        if (riseMin >= 0 && setMin >= 0 && setMin != riseMin) {
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(s(5));
            dc.drawArc(C, C, rArc, Graphics.ARC_CLOCKWISE, arcDeg(riseMin), arcDeg(setMin));
        }
        // hourly ticks, longer every 3 hours
        for (var h = 0; h < 24; h++) {
            var m = h * 60;
            var major = (h % 3 == 0);
            var r1 = s(major ? 121 : 123);
            dc.setColor(major ? COL_LIGHT : COL_DARK, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(u(major ? 2 : 1));
            dc.drawLine(ringX(m, r1), ringY(m, r1), ringX(m, s(129)), ringY(m, s(129)));
        }
        dc.setPenWidth(1);
        // hour numbers every 3 h (midnight, at the bottom, is left free for the bottom field)
        dc.setColor(COL_LIGHT, Graphics.COLOR_TRANSPARENT);
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        for (var h = 3; h < 24; h += 3) {
            dc.drawText(ringX(h * 60, s(106)), ringY(h * 60, s(106)), FaceFont.xt(), h.format("%02d"), mm);
        }
        // current time of day: white triangle pointing inwards, with a black edge
        var a = Math.toRadians(nowMin * 0.25 + 180);
        var sn = Math.sin(a);
        var cs = Math.cos(a);
        var tip = s(110);
        var base = s(129);
        var hw = s(6);
        var pts = [[C + tip * sn, C - tip * cs],
                   [C + base * sn + hw * cs, C - base * cs + hw * sn],
                   [C + base * sn - hw * cs, C - base * cs - hw * sn]];
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(3));
        dc.drawLine(pts[0][0], pts[0][1], pts[1][0], pts[1][1]);
        dc.drawLine(pts[0][0], pts[0][1], pts[2][0], pts[2][1]);
        dc.setPenWidth(1);
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
    }

    // thin grey grid lines
    function drawGrid(dc) {
        dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(1));
        dc.drawLine(C - s(56), s(53), C + s(57), s(53));
        dc.drawLine(C - s(88), s(99), C + s(89), s(99));
        dc.drawLine(C, s(53), C, s(99));
        dc.drawLine(C - s(88), s(150), C + s(89), s(150));
        dc.drawLine(C - s(80), s(178), C + s(81), s(178));
        dc.drawLine(C, s(178), C, s(219));
        dc.setPenWidth(1);
    }

    // 7 bars: steps of the previous 6 days and today (accent colour)
    function drawHistogram(dc, colA) {
        var act = ActivityMonitor.getInfo();
        var today = (act != null && act.steps != null) ? act.steps as Number : 0;
        var mx = today;
        for (var i = 0; i < 6; i++) { if (hist[i] > mx) { mx = hist[i]; } }
        if (mx < 1) { mx = 1; }
        var x0 = C + s(10);
        var yb = s(96);
        var hMax = s(19);
        var w = s(5);
        for (var i = 0; i < 7; i++) {
            var v = i < 6 ? hist[i] : today;
            var x = x0 + s(i * 7.6);
            if (v < 0) {
                dc.setColor(COL_DARK, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x, yb - u(1), w, u(2));
                continue;
            }
            var h = (hMax * v / mx).toNumber();
            if (h < u(2)) { h = u(2); }
            dc.setColor(i == 6 ? colA : COL_LIGHT, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, yb - h, w, h);
        }
    }

    // icon + text centred on (cx, y); tries FONT_TINY (if big), then FONT_XTINY, then drops the icon
    // label of a lower grid field (icon + name). A long name with its icon ("PASSOS", "STRESS", "NASCER") is wider
    // than the field: move it outwards (away from the centre line) instead of dropping the icon
    function drawLabel(dc, cx, p, icon, txt as String, colA) {
        var w = u(ICON_W + GAP) + dc.getTextWidthInPixels(txt, FaceFont.xt());
        // keep a small margin from the centre line
        var inner = s(5) + w / 2;
        if (p == 0 && cx > C - inner) { cx = C - inner; }
        if (p == 1 && cx < C + inner) { cx = C + inner; }
        drawGroup(dc, cx, s(190), icon, txt, w > s(64) ? w : s(64), false, COL_LIGHT, colA);
    }

    // calories: value + small grey "kcal"; the flame is drawn only when everything fits in the cell
    function drawCalories(dc, cx, y, colA) {
        var txt = FaceData.value(3)[0] as String;
        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var wU = dc.getTextWidthInPixels("kcal", FaceFont.xt()) + u(1);
        var font = FaceFont.tiny();
        if (dc.getTextWidthInPixels(txt, font) + wU > s(62)) { font = FaceFont.xt(); }
        var w = dc.getTextWidthInPixels(txt, font);
        var iw = u(ICON_W) + w + wU <= s(62) ? u(ICON_W) : 0;
        var x0 = cx - (iw + w + wU) / 2 + u(1);
        if (iw > 0) { drawIcon(dc, 3, x0 + u(7), y, colA); }
        dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + iw, y, font, txt, lm);
        dc.setColor(COL_LIGHT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + iw + w + u(1), y + (font == FaceFont.tiny() ? s(2) : 0), FaceFont.xt(), "kcal", lm);
    }

    function drawGroup(dc, cx, y, icon, txt as String, maxW, big, color, colA) {
        var font = big ? FaceFont.tiny() : FaceFont.xt();
        var iw = icon == IC_NONE ? 0 : u(ICON_W + GAP);
        var w = dc.getTextWidthInPixels(txt, font);
        if (big && iw + w > maxW) {
            font = FaceFont.xt();
            w = dc.getTextWidthInPixels(txt, font);
        }
        if (iw + w > maxW) { iw = 0; }
        var x0 = cx - (iw + w) / 2;
        if (iw > 0) { drawIcon(dc, icon, x0 + u(ICON_W) / 2, y, colA); }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + iw, y, font, txt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawIcon(dc, icon, x, y, colA) {
        if (icon == IC_WEATHER) {
            drawWeather(dc, x, y);
        } else if (icon == IC_BATTERY) {
            FaceData.drawBatteryIcon(dc, x - u(1), y, System.getSystemStats().battery, colA);
        } else if (icon == IC_RISE || icon == IC_SET) {
            drawSunHorizon(dc, x, y, colA, icon == IC_RISE);
        } else {
            FaceData.drawIcon(dc, icon, x, y);
        }
    }

    // half sun on a horizon line with a small arrow (up = sunrise, down = sunset)
    function drawSunHorizon(dc, x, y, color, up) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y + u(3), u(5));
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - u(6), y + u(4), u(13), u(6));
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - u(8), y + u(5), u(17), u(2));
        if (up) {
            dc.fillPolygon([[x, y - u(9)], [x - u(3), y - u(5)], [x + u(3), y - u(5)]]);
        } else {
            dc.fillPolygon([[x, y - u(4)], [x - u(3), y - u(8)], [x + u(3), y - u(8)]]);
        }
    }

    // simple weather icons drawn in code: sun, sun + cloud, cloud, rain, snow, storm
    function drawWeather(dc, x, y) {
        var c = weatherCond;
        var kind = 2;     // cloud
        if (c == 0 || c == 23 || c == 40) { kind = 0; }
        else if (c == 1 || c == 22) { kind = 1; }
        else if (c == 3 || c == 11 || c == 13 || c == 14 || c == 15 || c == 24 || c == 25 || c == 26 || c == 27 || c == 31 || c == 45) { kind = 3; }
        else if (c == 4 || c == 7 || c == 10 || c == 16 || c == 17 || c == 18 || c == 19 || c == 21 || c == 34 || c == 43 || c == 44) { kind = 4; }
        else if (c == 6 || c == 12 || c == 28 || c == 32 || c == 36 || c == 41 || c == 42) { kind = 5; }
        if (c < 0) { kind = 2; }

        if (kind == 0 || kind == 1) {
            var sx = kind == 0 ? x : x + u(3);
            var sy = kind == 0 ? y : y - u(3);
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sx, sy, u(4));
            dc.setPenWidth(u(2));
            for (var i = 0; i < 8; i++) {
                var a = i * Math.PI / 4;
                dc.drawLine(sx + u(6) * Math.cos(a), sy + u(6) * Math.sin(a), sx + u(8) * Math.cos(a), sy + u(8) * Math.sin(a));
            }
            dc.setPenWidth(1);
            if (kind == 0) { return; }
        }
        var cy = kind >= 3 ? y - u(3) : y + u(1);
        dc.setColor(kind == 1 ? COL_WHITE : COL_LIGHT, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - u(4), cy + u(1), u(4));
        dc.fillCircle(x + u(1), cy - u(2), u(5));
        dc.fillCircle(x + u(5), cy + u(1), u(4));
        dc.fillRectangle(x - u(4), cy + u(1), u(10), u(4));
        if (kind == 3) {
            dc.setColor(COL_BLUE, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(u(2));
            for (var i = -1; i <= 1; i++) { dc.drawLine(x + u(4) * i, cy + u(7), x + u(4) * i - u(2), cy + u(11)); }
            dc.setPenWidth(1);
        } else if (kind == 4) {
            dc.setColor(COL_WHITE, Graphics.COLOR_TRANSPARENT);
            for (var i = -1; i <= 1; i++) { dc.fillCircle(x + u(4) * i, cy + u(9), u(1)); }
        } else if (kind == 5) {
            dc.setColor(COL_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x + u(1), cy + u(5)], [x - u(3), cy + u(10)], [x, cy + u(10)], [x - u(2), cy + u(14)], [x + u(3), cy + u(8)], [x, cy + u(8)]]);
        }
    }

    function drawBluetooth(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawLine(x, y - u(8), x, y + u(8));
        dc.drawLine(x, y - u(8), x + u(5), y - u(4));
        dc.drawLine(x + u(5), y - u(4), x - u(4), y + u(4));
        dc.drawLine(x, y + u(8), x + u(5), y + u(4));
        dc.drawLine(x + u(5), y + u(4), x - u(4), y - u(4));
        dc.setPenWidth(1);
    }

    function drawAlarm(dc, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawCircle(x, y + u(1), u(6));
        dc.drawLine(x, y + u(1), x, y - u(3));
        dc.drawLine(x, y + u(1), x + u(3), y + u(2));
        dc.setPenWidth(1);
        dc.fillCircle(x - u(6), y - u(6), u(2));
        dc.fillCircle(x + u(6), y - u(6), u(2));
    }

    // ---------- Slow data ----------

    // [moment, isSunrise] of the next sunrise/sunset, or null without a location
    function nextSunEvent() as Array? {
        var now = Time.now().value();
        if (sunRise != null && now < (sunRise as Time.Moment).value()) { return [sunRise, true]; }
        if (sunSet != null && now < (sunSet as Time.Moment).value()) { return [sunSet, false]; }
        if (sunRise2 != null) { return [sunRise2, true]; }
        return null;
    }

    function updateSun() {
        sunRise = null;
        sunSet = null;
        sunRise2 = null;
        riseMin = -1;
        setMin = -1;
        var sun = FaceSun.times();
        sunRise = sun[0];
        sunSet = sun[1];
        sunRise2 = sun[2];
        if (sunRise != null) { riseMin = minuteOfDay(sunRise as Time.Moment); }
        if (sunSet != null) { setMin = minuteOfDay(sunSet as Time.Moment); }
    }

    function minuteOfDay(m as Time.Moment) as Number {
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        return (i.hour as Number) * 60 + (i.min as Number);
    }

    function fmtMoment(m as Time.Moment, is24 as Boolean) as String {
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        var h = i.hour as Number;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
            return h.format("%d") + ":" + (i.min as Number).format("%02d");
        }
        return h.format("%02d") + ":" + (i.min as Number).format("%02d");
    }

    // steps of the previous 6 days (ActivityMonitor history: index 0 = yesterday)
    function updateHistory() {
        hist = [-1, -1, -1, -1, -1, -1];
        if (!(ActivityMonitor has :getHistory)) { return; }
        var arr = ActivityMonitor.getHistory() as Array<ActivityMonitor.History>?;
        if (arr == null) { return; }
        for (var i = 0; i < 6 && i < arr.size(); i++) {
            var st = arr[i].steps;
            if (st != null) { hist[5 - i] = st as Number; }
        }
    }
}
