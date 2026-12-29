// Shared code of the data fields (copy to source\ of each data field; identical in all of them)
// Author: Ivo Barbosa
// Support (buy me a coffee): https://ko-fi.com/ivobarbosa
import Toybox.Activity;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

module DF {

    // ---- colours: bright on a black background, darker tones on a white one ----
    var dark as Boolean = true;
    function setBackground(bg as Number) as Void { dark = (bg != Graphics.COLOR_WHITE); }
    function fg() as Number { return dark ? 0xFFFFFF : 0x000000; }
    function grey() as Number { return dark ? 0xAAAAAA : 0x000000; }   // grey text is hard to read on white (seen on the watch)
    function track() as Number { return dark ? 0x555555 : 0xAAAAAA; }
    function green() as Number { return dark ? 0x00FF55 : 0x00AA00; }
    function red() as Number { return dark ? 0xFF5555 : 0xAA0000; }
    function orange() as Number { return dark ? 0xFFAA00 : 0xFF5500; }
    function blue() as Number { return dark ? 0x55AAFF : 0x0055AA; }
    function teal() as Number { return dark ? 0x00FFAA : 0x00AA55; }

    // ---- size of the field: 2 = whole screen, 1 = half screen, 0 = smaller ----
    function sizeOf(w as Number, h as Number) as Number {
        var ds = System.getDeviceSettings();
        var sh = ds.screenHeight;
        if (h >= sh * 0.75 && w >= ds.screenWidth * 0.75) { return 2; }
        if (h >= sh * 0.4) { return 1; }
        return 0;
    }

    // ---- settings (phone app); tolerant to Number/Float/String values ----
    function prop(key as String) as Application.PropertyValueType {
        try { return Application.Properties.getValue(key); } catch (e) { return null; }
    }
    function num(key as String, def as Float) as Float {
        var v = prop(key);
        if (v instanceof Number) { return (v as Number).toFloat(); }
        if (v instanceof Float) { return v as Float; }
        if (v instanceof String) { var f = (v as String).toFloat(); if (f != null) { return f; } }
        return def;
    }
    function flag(key as String, def as Boolean) as Boolean {
        var v = prop(key);
        return (v instanceof Boolean) ? (v as Boolean) : def;
    }
    // time typed as "4:30" (h:mm) or "270" (minutes) -> minutes; 0 when empty or invalid
    function hm(key as String) as Float {
        var v = prop(key);
        if (v instanceof Number) { return (v as Number).toFloat(); }
        if (!(v instanceof String)) { return 0.0; }
        var str = v as String;
        var i = str.find(":");
        if (i == null) { var m = str.toFloat(); return (m != null && m > 0.0) ? m : 0.0; }
        var hh = str.substring(0, i as Number);
        var mm = str.substring((i as Number) + 1, str.length());
        var h = (hh != null) ? hh.toNumber() : null;
        var m2 = (mm != null) ? mm.toNumber() : null;
        if (h == null || m2 == null) { return 0.0; }
        return ((h as Number) * 60 + (m2 as Number)).toFloat();
    }

    // ---- text ----
    // Portuguese on a watch set to Portuguese, English on the others
    function t(pt as String, en as String) as String {
        return System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR ? pt : en;
    }
    // duration for a number font: [text, unit] - "4:12" "h" or "47" "min"
    function dur(sec as Number) as Array<String> {
        if (sec < 0) { sec = 0; }
        if (sec >= 3600) {
            var m = (sec / 60) % 60;
            return [(sec / 3600).toString() + ":" + m.format("%02d"), "h"];
        }
        return [((sec + 59) / 60).toString(), "min"];
    }
    // duration in one string for normal fonts: "4h12" or "47 min"
    function durTxt(sec as Number) as String {
        if (sec < 0) { sec = 0; }
        if (sec >= 3600) { return (sec / 3600).toString() + "h" + ((sec / 60) % 60).format("%02d"); }
        return ((sec + 59) / 60).toString() + " min";
    }
    // minutes and seconds "8:05"
    function mmss(sec as Number) as String {
        if (sec < 0) { sec = 0; }
        return (sec / 60).toString() + ":" + (sec % 60).format("%02d");
    }
    // clock time of a moment, "12:42" or "12:42p"
    function clock(m as Time.Moment) as String {
        var c = Gregorian.info(m, Time.FORMAT_SHORT);
        var h = c.hour as Number;
        var suf = "";
        if (!System.getDeviceSettings().is24Hour) { suf = h < 12 ? "a" : "p"; h = h % 12; if (h == 0) { h = 12; } }
        return h.toString() + ":" + (c.min as Number).format("%02d") + suf;
    }
    // number with one decimal: "23,4" in Portuguese, "23.4" in English
    function dec1(v as Float) as String {
        var n = Math.round(v * 10).toNumber();
        return (n / 10).toString() + t(",", ".") + (n % 10).toString();
    }

    // ---- sun ----
    // last known location: activity GPS, then the weather location
    var lastLoc as Position.Location? = null;
    function location(info as Activity.Info?) as Position.Location? {
        if (info != null && info.currentLocation != null) { lastLoc = info.currentLocation; }
        if (lastLoc == null && (Toybox has :Weather) && (Weather has :getCurrentConditions)) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.observationLocationPosition != null) { lastLoc = cc.observationLocationPosition; }
        }
        return lastLoc;
    }
    // next sunset from now (today's, or tomorrow's when it has passed); null without a location
    function sunset(info as Activity.Info?) as Time.Moment? {
        var loc = location(info);
        if (loc == null || !(Toybox has :Weather) || !(Weather has :getSunset)) { return null; }
        var now = Time.now();
        return Weather.getSunset(loc, now);
    }

    // ---- drawing ----
    function text(dc as Graphics.Dc, x as Number, y as Number, font as Graphics.FontDefinition, str as String, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
    // big number with a small unit to its right, centred as a whole
    function numUnit(dc as Graphics.Dc, x as Number, y as Number, big as Graphics.FontDefinition, n as String,
                     small as Graphics.FontDefinition, u as String, col as Number, ucol as Number) as Void {
        var wn = dc.getTextWidthInPixels(n, big);
        var wu = (u.length() > 0) ? dc.getTextWidthInPixels(u, small) + 3 : 0;
        var x0 = x - (wn + wu) / 2;
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0, y, big, n, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        if (wu > 0) {
            var hb = dc.getFontHeight(big);
            var hs = dc.getFontHeight(small);
            dc.setColor(ucol, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + wn + 3, y + hb / 2 - hs * 6 / 10 - hb / 8, small, u, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
    // rounded progress bar
    function bar(dc as Graphics.Dc, x0 as Number, y as Number, w as Number, h as Number, p as Float, col as Number) as Void {
        if (p < 0.0) { p = 0.0; } else if (p > 1.0) { p = 1.0; }
        dc.setColor(track(), Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x0, y, w, h, h / 2);
        var pw = (w * p).toNumber();
        if (pw >= h) { dc.setColor(col, Graphics.COLOR_TRANSPARENT); dc.fillRoundedRectangle(x0, y, pw, h, h / 2); }
    }
    // pill with centred text (coloured background, text in background colour)
    function pill(dc as Graphics.Dc, x as Number, y as Number, font as Graphics.FontDefinition, str as String, col as Number) as Void {
        var w = dc.getTextWidthInPixels(str, font) + 16;
        var h = dc.getFontHeight(font) + 2;
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - w / 2, y - h / 2, w, h, h / 2);
        text(dc, x, y, font, str, dark ? 0x000000 : 0xFFFFFF);
    }
    // ring around a round screen, from 12 o'clock clockwise (p = 0..1), or an arc from a0 to a1 degrees
    function ring(dc as Graphics.Dc, p as Float, col as Number, pen as Number) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var r = (cx < cy ? cx : cy) - pen / 2 - 2;
        dc.setPenWidth(pen);
        dc.setColor(track(), Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, r);
        if (p > 0.005) {
            if (p > 0.999) { p = 0.999; }
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, (450 - (360 * p).toNumber()) % 360);
        }
        dc.setPenWidth(1);
    }

    // ---- half or a third of the screen: a name and one big number, as big as the watch's own fields ----
    // (Ivo, 17/12: small text cannot be read while running). Kept away from the round edge: lower in a
    // field at the top of the screen, higher in one at the bottom; the unit goes when the number is too wide.
    function nameNumber(dc as Graphics.Dc, size as Number, flags as Number, label as String, lcol as Number,
                        n as String, unit as String, col as Number, kind as Number, icol as Number) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var x = w / 2;
        var wide = w >= System.getDeviceSettings().screenWidth * 3 / 4;
        var big = (size == 1) ? (wide ? Graphics.FONT_NUMBER_THAI_HOT : Graphics.FONT_NUMBER_HOT) : Graphics.FONT_NUMBER_MEDIUM;
        var lf = (size == 1) ? Graphics.FONT_SMALL : Graphics.FONT_TINY;
        var top = (flags & WatchUi.DataField.OBSCURE_TOP) != 0;
        var bottom = (flags & WatchUi.DataField.OBSCURE_BOTTOM) != 0;
        var room = (top != bottom) ? w * 66 / 100 : w * 82 / 100;   // narrower where the number sits near the round edge
        if (noValue(n) || dc.getTextWidthInPixels(n, big) + dc.getTextWidthInPixels(unit, lf) + 3 > room) { unit = ""; }
        label = fitLabel(dc, label, lf, w * 82 / 100 - iconRoom(dc, lf));
        var yl = h * 24 / 100;
        var yn = h * 61 / 100;
        if (top && !bottom) { yl = h * 34 / 100; yn = h * 70 / 100; }
        else if (bottom && !top) { yl = h * 17 / 100; yn = h * 52 / 100; }
        iconText(dc, x, yl, lf, label, lcol, kind, icol);
        numUnit(dc, x, yn, big, n, lf, unit, col, fg());
    }

    // "--" and the like: no unit after them (a lone "%" under the dashes, Ivo 29/12)
    function noValue(n as String) as Boolean {
        var a = n.toCharArray();
        for (var i = 0; i < a.size(); i++) { if (a[i] >= '0' && a[i] <= '9') { return false; } }
        return true;
    }

    // only the last words of a label while it is wider than room
    function fitLabel(dc as Graphics.Dc, label as String, f as Graphics.FontDefinition, room as Number) as String {
        while (dc.getTextWidthInPixels(label, f) > room && label.find(" ") != null) {
            label = label.substring((label.find(" ") as Number) + 1, label.length()) as String;
        }
        return label;
    }

    // the room an icon and its gap take before a label in font f
    function iconRadius(dc as Graphics.Dc, f as Graphics.FontDefinition) as Number { return (dc.getFontHeight(f) * 27 + 50) / 100; }
    function iconRoom(dc as Graphics.Dc, f as Graphics.FontDefinition) as Number { var r = iconRadius(dc, f); return 2 * r + r * 2 / 3; }   // the widest icon and its gap

    // a label centred on x with the field's icon in its colour before it (Ivo, 29/12); kind < 0: no icon
    function iconText(dc as Graphics.Dc, x as Number, y as Number, f as Graphics.FontDefinition, label as String, lcol as Number,
                      kind as Number, icol as Number) as Void {
        if (kind < 0) { text(dc, x, y, f, label, lcol); return; }
        var r = iconRadius(dc, f);
        iconLabel(dc, x, y, f, label, lcol, kind, icol, r, r * 2 / 3);
    }

    // icon + label as one block centred on x: every icon in a box as tall as the capitals, its centre on theirs,
    // and the same gap from the icon's right edge to the text, whatever its shape (Ivo, 29/12: all aligned alike)
    function iconLabel(dc as Graphics.Dc, x as Number, y as Number, f as Graphics.FontDefinition, label as String, lcol as Number,
                       kind as Number, icol as Number, r as Number, gap as Number) as Void {
        var iw = iconWidth(kind, r);
        var tw = dc.getTextWidthInPixels(label, f);
        var x0 = x - (iw + gap + tw) / 2;
        // the capitals of a VCENTER text sit about one pixel below y
        icon(dc, kind, x0 + iw / 2, y + 1, r, icol);
        dc.setColor(lcol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + iw + gap, y, f, label, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // drawn width of each icon (see icon())
    function iconWidth(kind as Number, r as Number) as Number {
        if (kind == 2) { return (r * 4 / 3) | 1; }
        return 2 * r;
    }

    // the fields' icons, centred on (cx, y) in a box 2r tall: 0 finish flag, 1 mountain, 2 drop, 3 two stacked bars (Dupla).
    // Each fills the box from top to bottom so that none looks higher or lower than the others.
    function icon(dc as Graphics.Dc, kind as Number, cx as Number, y as Number, r as Number, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        var t = y - r;
        var h = 2 * r;
        if (kind == 0) {
            // flag: a pole the whole height and a 3 x 3 chequered cloth in its top part
            var x0 = cx - r;
            dc.fillRectangle(x0, t, 2, h);
            var c = (h - 2) / 3;
            for (var i = 0; i < 3; i++) {
                for (var j = 0; j < 2; j++) {
                    if ((i + j) % 2 == 0) { dc.fillRectangle(x0 + 2 + i * c, t + j * c, c, c); }
                }
            }
            dc.drawRectangle(x0 + 2, t, 3 * c, 2 * c);
        } else if (kind == 1) {
            dc.fillPolygon([[cx - r, t + h], [cx - r / 3, t], [cx + r / 4, t + r * 3 / 4], [cx + r / 2, t + r / 2], [cx + r, t + h]]);
        } else if (kind == 2) {
            var rr = r * 2 / 3;
            dc.fillCircle(cx, t + h - rr - 1, rr);
            dc.fillPolygon([[cx, t], [cx - rr, t + h - rr - 1], [cx + rr, t + h - rr - 1]]);
        } else {
            var bh = r * 4 / 5;
            dc.fillRectangle(cx - r, t, 2 * r, bh);
            dc.fillRectangle(cx - r, t + h - bh, 2 * r, bh);
        }
    }

    // the field's name, small and low on the whole screen, at the same height in all fields, with its icon
    // before it in the field's colour (Ivo, 28/12: to tell them apart). icon: see icon()
    function footer(dc as Graphics.Dc, name as String, kind as Number, col as Number) as Void {
        var h = dc.getHeight();
        iconLabel(dc, dc.getWidth() / 2, s(233, h), Graphics.FONT_XTINY, name, dark ? 0xAAAAAA : 0x555555, kind, col, s(6, h), s(4, h));
    }

    // scale a 260 px design value to this field's full-screen size
    function s(v as Number, h as Number) as Number { return (v * h + 130) / 260; }
}
