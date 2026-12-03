// Solar Face - customisable watch face for the fēnix 7 Pro (47 mm, 260x260 MIP)
// Author: Ivo Barbosa
//
// Customisation (watch menu or Connect IQ app; see settings.txt):
//  - time font, hour, minute and accent colours (date)
//  - data at the top, left, right and bottom
//  - data of the left and right arcs
// Defaults = original look: solar intensity at the top, heart rate and Body Battery, steps,
// battery arc (left) and step goal arc (right).
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class SolarFaceView extends WatchUi.WatchFace {

    const C_TEXT = 0xFFFFFF;
    const C_DIM  = 0xAAAAAA;

    var cx = 130;
    var cy = 130;
    var hourFont;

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

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);

        // ---- Side arcs ----
        FaceArc.draw(dc, cx, cy, cx - s(8), s(7), true, FaceConfig.ARCOESQ);
        FaceArc.draw(dc, cx, cy, cx - s(8), s(7), false, FaceConfig.ARCODIR);

        // ---- Top ----
        var t = FaceOptions.get(FaceConfig.TOPO);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIcon(dc, t, cx - s(20), s(38));
            dc.setColor(FaceData.DATA_COLORS[t], Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx - s(6), s(38), Graphics.FONT_XTINY, FaceData.value(t)[0], lm);
        }

        // ---- Date ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$ $2$ $3$", [info.day_of_week, info.day, info.month]).toUpper();
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, s(70), Graphics.FONT_TINY, dateStr, mm);

        // ---- Time ----
        var clock = System.getClockTime();
        hourFont.drawTime(dc, cx, cy + s(2), FaceOptions.get(FaceConfig.LETRAHORA),
            FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, colH, colM);

        // ---- Left / right ----
        drawSide(dc, FaceOptions.get(FaceConfig.ESQUERDA), cx - s(52), s(185));
        drawSide(dc, FaceOptions.get(FaceConfig.DIREITA), cx + s(18), s(185));

        // ---- Bottom (icon + value, centred) ----
        t = FaceOptions.get(FaceConfig.BAIXO);
        if (t != FaceOptions.DATA_NONE) {
            var txt = FaceData.value(t)[0];
            var w = 18 + dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY);
            var x0 = cx - w / 2;
            FaceData.drawIcon(dc, t, x0 + 8, s(214));
            dc.setColor(C_DIM, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + 18, s(214), Graphics.FONT_XTINY, txt, lm);
        }

        // ---- Battery (text, fixed) ----
        var batt = System.getSystemStats().battery;
        dc.setColor(batt <= 20 ? 0xFF0000 : (batt <= 50 ? 0xFFFF00 : 0x00FF00), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, s(238), Graphics.FONT_XTINY, batt.format("%d") + "%", mm);
    }

    // icon at x, value to the right (x + 10)
    function drawSide(dc, t, x, y) {
        if (t == FaceOptions.DATA_NONE) { return; }
        FaceData.drawIcon(dc, t, x, y);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 10, y, Graphics.FONT_TINY, FaceData.value(t)[0],
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
