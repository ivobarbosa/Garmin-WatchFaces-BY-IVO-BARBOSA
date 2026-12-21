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
    // scale a 260 px design value to this field's full-screen size
    function s(v as Number, h as Number) as Number { return (v * h + 130) / 260; }
}
