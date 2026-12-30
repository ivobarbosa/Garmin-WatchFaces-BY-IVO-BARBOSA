// Brasa - customisable warm-toned watch face for the fēnix 7 Pro (260x260 MIP)
// Author: Ivo Barbosa
//
//  - 60-tick ring: lights up in the accent colour with the chosen data (default: step goal), from the lower left
//    over the top to the lower right
//  - Days of the week (initials) with today in the accent colour
//  - Date in a slanted capsule (QUA 9 DEZ / WED 9 DEC, day in the accent colour) with thin wing lines
//  - Time: font and colours chosen in the menu; seconds while the wrist is raised
//  - Slanted frame with two rows of data:
//      row 1: 3 fields chosen in the menu (default: altitude, heart rate, steps): icon, value and label
//      row 2: 2 fields chosen in the menu (default: Body Battery, intensity minutes) and the next sunrise/sunset
//  - Battery, calories and solar intensity (fixed) and the percentage of the ring
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

(:color)
class BrasaView extends WatchUi.WatchFace {

    var cx = 130;
    var cy = 130;
    var awake = true;
    var hourFont;

    const C_WHITE  = 0xFFFFFF;
    const C_GREY   = 0xAAAAAA;
    const C_DARK   = 0x555555;
    const C_AMBER  = 0xFFAA00;
    const C_YELLOW = 0xFFFF00;
    const C_RED    = 0xFF0000;

    // texts on the face: Portuguese on a watch set to Portuguese, English on the others
    var isPor as Boolean = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR;
    var dayLetters as Array<String> = isPor ? ["D", "S", "T", "Q", "Q", "S", "S"] : ["S", "M", "T", "W", "T", "F", "S"];
    var dayNames as Array<String> = isPor ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"]
                                          : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    var monthNames as Array<String> = isPor
        ? ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"]
        : ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
    // label of each data type (same order as FaceOptions.DATA_NAMES)
    var labels as Array<String> = isPor
        ? ["PASSOS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALTITUDE", "BATERIA", "ANDARES", "MIN INT", "DIST.", "NOTIF.", "SOLAR", ""]
        : ["STEPS", "BPM", "BODY BAT", "KCAL", "STRESS", "ALTITUDE", "BATTERY", "FLOORS", "INT MIN", "DIST.", "NOTIF.", "SOLAR", ""];
    // shorter labels, used when the label does not fit in its column
    var shortLabels as Array<String> = isPor
        ? ["PASS.", "BPM", "B.BAT", "KCAL", "STRESS", "ALT.", "BAT.", "AND.", "MIN", "DIST.", "NOTIF.", "SOLAR", ""]
        : ["STEPS", "BPM", "B.BAT", "KCAL", "STRESS", "ALT.", "BAT.", "FLRS", "MIN", "DIST.", "NOTIF.", "SOLAR", ""];
    var goalLabel as String = isPor ? "OBJETIVO" : "GOAL";
    var goalShort as String = isPor ? "OBJ." : "GOAL";
    var sunLabels as Array<String> = isPor ? ["NASCER", "OCASO"] : ["SUNRISE", "SUNSET"];
    var sunShort as Array<String> = isPor ? ["NASC.", "OCASO"] : ["RISE", "SET"];

    // next sunrise/sunset, recalculated every 10 minutes or when it has passed
    var sunTxt = "--:--";
    var sunUp = false;
    var sunAt = null;
    var lastSun = -100;

    // half width of the middle column, wider when its texts need it (measured in onUpdate)
    var midW = 23;

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    function onLayout(dc) {
        cx = dc.getWidth() / 2;
        cy = dc.getHeight() / 2;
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
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);
        var colF = dim(colA);       // frame lines: a darker shade of the accent colour
        var just = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        var clock = System.getClockTime();
        // resting screen, only on the AMOLED watches
        if (!awake) {
            if (FaceRest.draw(dc, FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min, colH, colM, false)) { return; }
        }

        // ---- Tick ring ----
        var ringT = FaceOptions.arcData(FaceConfig.ANEL);
        var pct = FaceData.fraction(ringT);
        drawTickRing(dc, pct != null ? pct : 0.0, colA);

        // ---- Days of the week ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var today = info.day_of_week - 1; // 0 = Sunday
        for (var i = 0; i < 7; i++) {
            dc.setColor(i == today ? colA : C_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + s((i - 3) * 15), s(31), FaceFont.xt(), dayLetters[i], center);
        }
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(cx + s((today - 3) * 15) - u(4), s(31) + u(9), u(8), u(2));     // under the letter (the font is not scaled)

        // ---- Date in a slanted capsule, with wing lines ----
        var dy = s(52);
        var tD = dayNames[today] + " ";
        var tN = (info.day as Number).format("%d");
        var tM = " " + monthNames[(info.month as Number) - 1];
        var f = FaceFont.xt();
        var wD = dc.getTextWidthInPixels(tD, f);
        var wN = dc.getTextWidthInPixels(tN, f);
        var wT = wD + wN + dc.getTextWidthInPixels(tM, f);
        var hw = wT / 2 + s(12);
        var sk = s(6);
        var top = dy - s(9);
        var bot = dy + s(9);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        drawPara(dc, cx - hw, top, cx + hw, bot, sk);
        dc.setPenWidth(1);
        dc.setColor(colF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawLine(cx - hw - s(3), dy, cx - s(70), dy);
        dc.drawLine(cx - s(70), dy, cx - s(82), dy + s(10));
        dc.drawLine(cx + hw + s(3), dy, cx + s(70), dy);
        dc.drawLine(cx + s(70), dy, cx + s(82), dy + s(10));
        dc.setPenWidth(1);
        var x = cx - wT / 2;
        dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, dy, f, tD, just);
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + wD, dy, f, tN, just);
        dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + wD + wN, dy, f, tM, just);

        // ---- Time ----
        var ty = s(89);
        var xEnd = hourFont.drawTime(dc, cx, ty, FaceOptions.get(FaceConfig.LETRAHORA),
            FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, C_DARK, colM);
        if (awake) {
            // seconds beside the bottom of the minutes, where the ring leaves room
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(xEnd + u(2), ty + s(17), FaceFont.xt(), clock.sec.format("%02d"), just);
        }

        // ---- Slanted frame with two rows of data ----
        var fy0 = s(117);
        var fy1 = s(199);
        var ry = s(165);        // line between the rows
        var fw = s(89);         // half width of the frame
        var fsk = s(8);
        dc.setColor(colF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        drawPara(dc, cx - fw, fy0, cx + fw, fy1, fsk);
        dc.setPenWidth(1);
        dc.setColor(C_DARK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(cx - fw + s(10), ry, 2 * fw - s(20), u(1));
        midW = middleWidth(dc);
        dc.setPenWidth(u(1));
        for (var d = -1; d <= 1; d += 2) {      // slanted dividers between the columns, in both rows
            var dx = cx + d * midW;
            dc.drawLine(dx + s(4), fy0 + s(6), dx - s(1), ry - s(5));
            dc.drawLine(dx + s(1), ry + s(5), dx - s(3), fy1 - s(5));
        }
        dc.setPenWidth(1);

        // row 1: icon, value and label, one under the other
        for (var p = 0; p < 3; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p);
            if (t == FaceOptions.DATA_NONE) { continue; }
            var xc = colX(p, s(140), fy0, fy1, fw, fsk);
            FaceData.drawIconIn(dc, t, xc, s(125) - (t == 10 ? u(1) : 0), t == 10 ? 9 : 11);
            var txt = cellText(t);
            var vf = dc.getTextWidthInPixels(txt, FaceFont.tiny()) > s(50) ? FaceFont.xt() : FaceFont.tiny();
            dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(xc, s(FaceScale.k >= 1.0 && FaceScale.k < 1.2 ? 140.5 : 139.5), vf, txt, center);
            dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
            var ly = s(FaceScale.k < 1.0 ? 156 : 157);
            dc.drawText(colX(p, ly, fy0, fy1, fw, fsk), ly, FaceFont.xt(), fit(dc, labels[t], shortLabels[t], colW(p, ly, fy0, fy1, fw, fsk)), center);
        }

        // row 2: icon beside the value, label under them (2 fields from the menu + next sunrise/sunset)
        var nowMin = clock.hour * 60 + clock.min;
        if (nowMin < lastSun || nowMin - lastSun >= 10 || (sunAt != null && Time.now().value() >= sunAt)) {
            updateSun();
            lastSun = nowMin;
        }
        var sunCell = (Toybox has :Complications) ? -1 : 9;     // without Complications (fēnix 6) the watch gives no sunrise or sunset: distance instead
        var vf2 = FaceFont.tiny();
        for (var p = 0; p < 3; p++) {
            var t = (p < 2) ? FaceOptions.get(FaceConfig.DADO4 + p) : sunCell;
            if (t == FaceOptions.DATA_NONE) { continue; }
            var txt = (t == -1) ? sunTxt : cellText(t);
            if (u(19) + dc.getTextWidthInPixels(txt, vf2) > colW(p, s(173), fy0, fy1, fw, fsk) - s(4)) { vf2 = FaceFont.xt(); }
        }
        for (var p = 0; p < 3; p++) {
            var vy = s(173);
            var xc = colX(p, vy, fy0, fy1, fw, fsk);
            var t = (p < 2) ? FaceOptions.get(FaceConfig.DADO4 + p) : sunCell;
            if (t == FaceOptions.DATA_NONE) { continue; }
            var txt = (t == -1) ? sunTxt : cellText(t);
            var lab = (t == -1) ? fit(dc, sunLabels[sunUp ? 0 : 1], sunShort[sunUp ? 0 : 1], colW(p, s(188), fy0, fy1, fw, fsk))
                                : fit(dc, labels[t], shortLabels[t], colW(p, s(188), fy0, fy1, fw, fsk));
            var iw = u(19);     // icon + space
            var tw = dc.getTextWidthInPixels(txt, vf2);
            if (iw + tw > colW(p, vy, fy0, fy1, fw, fsk) - s(4)) { iw = 0; }     // too long: value only (the label still says what it is)
            var x0 = xc - (iw + tw) / 2;
            if (iw > 0) {
                if (t == -1) { drawSunEvent(dc, x0 + u(9), vy + u(5), sunUp); }
                else { FaceData.drawIconIn(dc, t, x0 + u(8), vy + u(1), t == 8 ? 11 : 12); }
            }
            dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + iw, vy, vf2, txt, just);
            dc.setColor(C_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(colX(p, s(188), fy0, fy1, fw, fsk), s(188), FaceFont.xt(), lab, center);
        }

        // ---- Battery | calories | solar (fixed), centred as a whole ----
        var stats = System.getSystemStats();
        var batt = stats.battery;
        var bCol = batt <= 20 ? C_RED : (batt <= 50 ? C_AMBER : C_WHITE);
        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        // the AMOLED watches have no solar charging: outside temperature beside the sun instead
        var solTxt = FaceScale.k > 1.2 ? FaceData.temperature() : null;
        var pc = "%";
        var cols = [bCol, C_WHITE, C_YELLOW];
        var iws = [u(22), u(15), u(19)];      // icon + space
        var by = s(211);
        var bf = FaceFont.tiny();
        var yb = by + dc.getFontHeight(bf) * 2 / 5;     // bottom of the letters
        // on small screens the row is narrowed until it clears the ring: without "%", then closer together,
        // then without the solar intensity
        var txts = null;
        var gap = s(7);
        var n = 3;
        var w = 0;
        for (var step = -2; step < 4; step++) {
            if (step == -1) { gap = s(3); }
            if (step == 0) { bf = FaceFont.xt(); gap = s(7); yb = by + dc.getFontHeight(bf) * 2 / 5; }
            if (step == 1) { pc = ""; }
            if (step == 2) { gap = s(3); }
            if (step == 3) { n = 2; }
            txts = [batt.format("%d") + pc, FaceData.value(3)[0], solTxt != null ? solTxt : (solar != null && solar >= 0) ? solar.format("%d") + pc : "--"];
            w = (n - 1) * gap;
            for (var i = 0; i < n; i++) { w += iws[i] + dc.getTextWidthInPixels(txts[i], bf); }
            if (clearOfRing(w / 2 + 1, yb) && clearOfRing(w / 2 + 1, by)) { break; }
        }
        var bx = cx - w / 2;
        for (var i = 0; i < n; i++) {
            if (i == 0) { drawBattery(dc, bx + u(10), by, batt, bCol); }
            else if (i == 1) { FaceData.drawIconIn(dc, 3, bx + u(6), by, 14); }
            else { FaceData.drawIconIn(dc, 11, bx + u(8), by, 14); }
            dc.setColor(cols[i], Graphics.COLOR_TRANSPARENT);
            dc.drawText(bx + iws[i], by, bf, txts[i], just);
            bx += iws[i] + dc.getTextWidthInPixels(txts[i], bf) + gap;
        }

        // ---- Percentage of the ring (goal data: "goal", the others: name of the data) ----
        if (ringT != FaceOptions.DATA_NONE && pct != null) {
            var isGoal = ringT == 0 || ringT == 7 || ringT == 8;
            var gy = s(227);
            var gyb = gy + dc.getFontHeight(FaceFont.xt()) * 2 / 5;
            var num = (pct * 100).toNumber().format("%d") + "%";
            // full name, else the short one, else only the percentage (small screens)
            var txt = (isGoal ? goalLabel : labels[ringT]) + " " + num;
            if (!clearOfRing(dc.getTextWidthInPixels(txt, FaceFont.xt()) / 2 + 1, gyb)) {
                txt = (isGoal ? goalShort : shortLabels[ringT]) + " " + num;
                if (!clearOfRing(dc.getTextWidthInPixels(txt, FaceFont.xt()) / 2 + 1, gyb)) { txt = num; }
            }
            dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
            var gname = (isGoal ? goalLabel : labels[ringT]) + " ";
            var wG = dc.getTextWidthInPixels(gname, FaceFont.xt());
            var wP = dc.getTextWidthInPixels(num, FaceFont.tiny());
            var gyb2 = gy + dc.getFontHeight(FaceFont.tiny()) * 2 / 5;
            if (clearOfRing((wG + wP) / 2 + u(1), gyb2)) {
                dc.drawText(cx - (wG + wP) / 2, gy + u(1), FaceFont.xt(), gname, just);
                dc.drawText(cx - (wG + wP) / 2 + wG, gy, FaceFont.tiny(), num, just);
            } else {
                dc.drawText(cx, gy, FaceFont.xt(), txt, center);
            }
        }
    }

    // value of a cell: steps in thousands from 10000, distance without decimals from 100 km
    function cellText(t) as String {
        var txt = FaceData.value(t)[0] as String;
        if (t == 0) { return formatSteps(txt.toNumber()); }
        var dot = txt.find(".");
        if (t == 9 && dot != null && dot > 2) { return txt.substring(0, dot) + "km"; }
        return txt;
    }

    // true when the corners (cx +/- hw, yb) of a text are at least 2 px away from every tick of the ring
    function clearOfRing(hw, yb) {
        var dy = yb - cy;
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6 - 90);
            var ca = Math.cos(a);
            var sa = Math.sin(a);
            var r0 = s((i % 5 == 0) ? 114 : 119);
            // the tick runs from r0 to s(128) along (ca, sa); distance from the corner to it (both corners)
            for (var side = -1; side <= 1; side += 2) {
                var px = side * hw;
                var t = px * ca + dy * sa;
                if (t < r0) { t = r0; }
                var ex = px - t * ca;
                var ey = dy - t * sa;
                if (ex * ex + ey * ey < u(3) * u(3) + 1) { return false; }     // ticks are 3-4 px wide: keep a clear pixel between
            }
        }
        // and inside the ring
        return hw * hw + dy * dy < s(127) * s(127);
    }

    // ---------- Drawing ----------

    // a darker shade of a palette colour (FF -> AA, AA -> 55, 55 -> 00), for the frame lines
    function dim(c) {
        var out = 0;
        for (var sh = 0; sh <= 16; sh += 8) {
            var v = (c >> sh) & 0xFF;
            v = v >= 0xFF ? 0xAA : (v >= 0xAA ? 0x55 : 0);
            out |= v << sh;
        }
        return out == 0 ? C_DARK : out;
    }

    // the middle column takes the width that its texts need (a long label or value), the sides give way
    function middleWidth(dc) {
        var need = 0;
        for (var i = 0; i < 2; i++) {
            var t = FaceOptions.get(i == 0 ? FaceConfig.DADO2 : FaceConfig.DADO5);
            if (t == FaceOptions.DATA_NONE) { continue; }
            var txt = cellText(t);
            var w = dc.getTextWidthInPixels(txt, FaceFont.xt());
            if (i == 0) {
                var wt = dc.getTextWidthInPixels(txt, FaceFont.tiny());
                if (wt <= s(50)) { w = wt; }
            }
            var wl = dc.getTextWidthInPixels(shortLabels[t], FaceFont.xt());
            if (wl > w) { w = wl; }
            if (w > need) { need = w; }
        }
        var h = (need + s(4) + 1) / 2;
        return h < s(23) ? s(23) : (h > s(31) ? s(31) : h);
    }

    // left and right x of column p (0, 1, 2) of the slanted frame at height y
    function colEdges(p, y, fy0, fy1, fw, sk) as Array<Float> {
        var k = (y - fy0).toFloat() / (fy1 - fy0);
        var off = s(4) - s(7) * k;                       // slant of the dividers
        var dl = cx - midW + off;
        var dr = cx + midW + off;
        if (p == 1) { return [dl, dr]; }
        if (p == 0) { return [cx - fw + sk * (1 - k), dl]; }
        return [dr, cx + fw - sk * k];
    }

    function colX(p, y, fy0, fy1, fw, sk) {
        var e = colEdges(p, y, fy0, fy1, fw, sk) as Array<Float>;
        return ((e[0] + e[1]) / 2).toNumber();
    }

    // room for a text in column p, with a margin on each side
    function colW(p, y, fy0, fy1, fw, sk) {
        var e = colEdges(p, y, fy0, fy1, fw, sk) as Array<Float>;
        return (e[1] - e[0]).toNumber() - s(4);
    }

    // the long label when it fits in the width, otherwise the short one
    function fit(dc, long, short, w) {
        return dc.getTextWidthInPixels(long, FaceFont.xt()) <= w ? long : short;
    }

    // parallelogram slanted to the right: top edge shifted right by sk
    function drawPara(dc, x0, y0, x1, y1, sk) {
        dc.drawLine(x0 + sk, y0, x1, y0);
        dc.drawLine(x1, y0, x1 - sk, y1);
        dc.drawLine(x1 - sk, y1, x0, y1);
        dc.drawLine(x0, y1, x0 + sk, y0);
    }

    // 60 ticks; 45 of them form the gauge, from the lower left (tick 38) over the top to the lower right (tick 22)
    function drawTickRing(dc, pct, colA) {
        if (pct > 1.0) { pct = 1.0; }
        var lit = (pct * 45 + 0.5).toNumber();
        for (var i = 0; i < 60; i++) {
            var a = Math.toRadians(i * 6 - 90);
            var rIn = s((i % 5 == 0) ? 114 : 119);
            dc.setColor((i + 22) % 60 < lit ? colA : C_DARK, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(u(i % 5 == 0 ? 4 : 3));
            dc.drawLine(cx + rIn * Math.cos(a), cy + rIn * Math.sin(a),
                        cx + s(128) * Math.cos(a), cy + s(128) * Math.sin(a));
        }
        dc.setPenWidth(1);
    }

    function drawBattery(dc, x, y, pct, col) {
        dc.setColor(C_GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(x - u(10), y - u(5), u(18), u(10));
        dc.fillRectangle(x + u(8), y - u(2), u(2), u(4));
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        var w = (u(14) * pct / 100.0).toNumber();
        if (w > 0) { dc.fillRectangle(x - u(8), y - u(3), w, u(6)); }
    }

    // half sun on the horizon with an arrow up (sunrise) or down (sunset)
    function drawSunEvent(dc, x, y, up) {
        dc.setColor(C_AMBER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(6));
        dc.drawArc(x, y, u(3), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.setPenWidth(1);
        dc.fillRectangle(x - u(9), y + u(1), u(19), u(1));
        if (up) {
            dc.fillPolygon([[x, y - u(11)], [x - u(3), y - u(8)], [x + u(3), y - u(8)]]);
        } else {
            dc.fillPolygon([[x, y - u(7)], [x - u(3), y - u(10)], [x + u(3), y - u(10)]]);
        }
    }

    // next sunrise or sunset (times given by the watch, see FaceSun)
    function updateSun() {
        sunTxt = "--:--";
        sunUp = false;
        sunAt = null;
        var sun = FaceSun.times();
        var next = null;
        var now = Time.now().value();
        for (var i = 0; i < 3 && next == null; i++) {
            var m = sun[i] as Time.Moment?;
            if (m != null && m.value() > now) {
                next = m;
                sunUp = i != 1;
            }
        }
        if (next == null) { return; }
        sunAt = next.value();
        var g = Gregorian.info(next, Time.FORMAT_SHORT);
        sunTxt = FaceHourFont.hourText(g) + ":" + (g.min as Number).format("%02d");
    }

    function formatSteps(n) {
        if (n == null) { return "--"; }
        if (n >= 10000) {
            return (n / 1000.0).format("%.1f") + "k";
        }
        return n.format("%d");
    }
}
