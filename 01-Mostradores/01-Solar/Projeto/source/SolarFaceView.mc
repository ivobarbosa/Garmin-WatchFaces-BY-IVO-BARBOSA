// Solar Face – mostrador personalizável para fēnix 7 Pro Solar (47 mm, 260x260 MIP)
// Autor: Ivo Barbosa
//
// Personalização (menu no relógio ou app Connect IQ; ver definicoes.txt):
//  - letra da hora, cor das horas, dos minutos e de destaque (data)
//  - dado do topo, da esquerda, da direita e de baixo
//  - dado dos arcos esquerdo e direito
// Omissões = aspeto original: intensidade solar no topo, FC e Body Battery, passos,
// arco de bateria (esq.) e de objetivo de passos (dir.).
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
    }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var lm = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var mm = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var colH = FaceOptions.color(FaceConfig.CORHORAS);
        var colM = FaceOptions.color(FaceConfig.CORMINUTOS);
        var colA = FaceOptions.color(FaceConfig.CORDESTAQUE);

        // ---- Arcos laterais ----
        FaceArc.draw(dc, cx, cy, cx - 8, 7, true, FaceConfig.ARCOESQ);
        FaceArc.draw(dc, cx, cy, cx - 8, 7, false, FaceConfig.ARCODIR);

        // ---- Topo ----
        var t = FaceOptions.get(FaceConfig.TOPO);
        if (t != FaceOptions.DATA_NONE) {
            FaceData.drawIcon(dc, t, cx - 20, 38);
            dc.setColor(FaceData.DATA_COLORS[t], Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx - 6, 38, Graphics.FONT_XTINY, FaceData.value(t)[0], lm);
        }

        // ---- Data ----
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$ $2$ $3$", [info.day_of_week, info.day, info.month]).toUpper();
        dc.setColor(colA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 70, Graphics.FONT_TINY, dateStr, mm);

        // ---- Hora ----
        var clock = System.getClockTime();
        hourFont.drawTime(dc, cx, cy + 2, FaceOptions.get(FaceConfig.LETRAHORA),
            FaceHourFont.hourText(clock), clock.min.format("%02d"), colH, colH, colM);

        // ---- Esquerda / direita ----
        drawSide(dc, FaceOptions.get(FaceConfig.ESQUERDA), cx - 52, 185);
        drawSide(dc, FaceOptions.get(FaceConfig.DIREITA), cx + 18, 185);

        // ---- Baixo (ícone + valor, centrado) ----
        t = FaceOptions.get(FaceConfig.BAIXO);
        if (t != FaceOptions.DATA_NONE) {
            var txt = FaceData.value(t)[0];
            var w = 18 + dc.getTextWidthInPixels(txt, Graphics.FONT_XTINY);
            var x0 = cx - w / 2;
            FaceData.drawIcon(dc, t, x0 + 8, 214);
            dc.setColor(C_DIM, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + 18, 214, Graphics.FONT_XTINY, txt, lm);
        }

        // ---- Bateria (texto, fixo) ----
        var batt = System.getSystemStats().battery;
        dc.setColor(batt <= 20 ? 0xFF0000 : (batt <= 50 ? 0xFFFF00 : 0x00FF00), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 238, Graphics.FONT_XTINY, batt.format("%d") + "%", mm);
    }

    // ícone em x, valor à direita (x + 10)
    function drawSide(dc, t, x, y) {
        if (t == FaceOptions.DATA_NONE) { return; }
        FaceData.drawIcon(dc, t, x, y);
        dc.setColor(C_TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 10, y, Graphics.FONT_TINY, FaceData.value(t)[0],
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
