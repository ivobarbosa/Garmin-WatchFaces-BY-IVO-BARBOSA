// Resting screen of the AMOLED watches - same in every watch face
// Author: Ivo Barbosa
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// MIP screens keep the whole watch face
(:mip)
module FaceRest {
    function draw(dc as Graphics.Dc, letra as Number, hh as String, min as Number, colH as Number, colM as Number, stacked as Boolean) as Boolean { return false; }
}

// time in thin outlines and the date, in darker colours, moved a little every minute: far below the 10 % of lit
// pixels that Garmin allows, and no pixel stays lit for 3 minutes. Returns false when the whole face may stay on
(:amoled)
module FaceRest {
    const X = [-6, 0, -1, -5, 10, 6, 3];
    const Y = [-4, -8, -14, 14, 2];
    var font as WatchUi.FontResource? = null;
    var idx as Number = -1;

    // letra: time font as in FaceOptions.FONT_NAMES, here with the 5 fonts of BasaltoOptions
    function draw(dc as Graphics.Dc, letra as Number, hh as String, min as Number, colH as Number, colM as Number, stacked as Boolean) as Boolean {
        if (!System.getDeviceSettings().requiresBurnInProtection) { return false; }
        if (letra != idx) {
            font = null;
            font = WatchUi.loadResource(letra == 0 ? Rez.Fonts.FinaOxan : (letra == 1 ? Rez.Fonts.FinaLcd : (letra == 4 ? Rez.Fonts.FinaItal : Rez.Fonts.FinaCond))) as WatchUi.FontResource;
            idx = letra;
        }
        var f = font as WatchUi.FontResource;
        var x = dc.getWidth() / 2 + FaceScale.s(X[min % 7]);
        var y = dc.getHeight() / 2 + FaceScale.s(Y[min % 5]);
        var mn = min.format("%02d");
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var top = FaceScale.s(52);
        dc.setColor(dim(colH), Graphics.COLOR_TRANSPARENT);
        if (stacked) {      // hours above the minutes
            var h = FaceScale.s(4) + dc.getFontHeight(f) / 2;
            top = FaceScale.s(20) + 2 * h;
            dc.drawText(x, y - h, f, hh, mm);
            dc.setColor(dim(colM), Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y + h, f, mn, mm);
        } else {
            var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
            var wH = dc.getTextWidthInPixels(hh, f);
            var wC = dc.getTextWidthInPixels(":", f);
            var x0 = x - (wH + wC + dc.getTextWidthInPixels(mn, f)) / 2;
            dc.drawText(x0, y, f, hh, lm);
            dc.setColor(dim(colM), Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + wH, y, f, ":", lm);
            dc.drawText(x0 + wH + wC, y, f, mn, lm);
        }
        var days = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
            ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        dc.setColor(0x777777, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - top, FaceFont.tiny(), days[(info.day_of_week as Number) - 1] + " " + (info.day as Number).format("%d"), mm);
        return true;
    }

    // two thirds of the brightness of a colour
    function dim(c as Number) as Number {
        return (((c >> 16) & 0xFF) * 2 / 3) << 16 | (((c >> 8) & 0xFF) * 2 / 3) << 8 | ((c & 0xFF) * 2 / 3);
    }
}
