// Solar Face for the Instinct watches (black and white, see FaceMono.mc)
// Author: Ivo Barbosa
//
// Same layout as the colour version: field at the top, date, time, row of three fields between thin lines and the steps
// of the last 7 days. The left arc stays on the edge, with its legend at the lower end; the right arc is the ring of the
// round window, with its icon and value inside.
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

(:mono)
class SolarFaceView extends FaceMonoView {
    function initialize() { FaceMonoView.initialize(); }

    function onUpdate(dc) {
        var clock = start(dc);
        var tl = FaceOptions.arcData(FaceConfig.ARCOESQ) as Number;
        var tr = FaceOptions.arcData(FaceConfig.ARCODIR) as Number;
        if (tl != FaceOptions.DATA_NONE) { edgeArc(dc, 225, -90, FaceData.fraction(tl) as Float?, 0, 0, s(30), 2 * C); }
        if (tr != FaceOptions.DATA_NONE) {
            windowRing(dc, FaceData.fraction(tr) as Float?);
            windowValue(dc, tr, fit(dc, legend(tr), 2 * wr - 20));
        }

        pair(dc, s(68), s(30), FaceOptions.get(FaceConfig.TOPO) as Number, s(66));
        text(dc, s(k < 1.0 ? 64 : 61), s(52), dateText(true), CENTRE);
        hourFont.drawTime(dc, C - s(3), s(82), FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min.format("%02d"), WHITE, WHITE, WHITE);

        // row of three fields between thin lines
        dc.fillRectangle(C - s(66), s(103), s(140), 1);
        dc.fillRectangle(C - s(20), s(107), 1, s(29));
        dc.fillRectangle(C + s(24), s(107), 1, s(29));
        stack(dc, C - s(43), s(114), s(15), FaceOptions.get(FaceConfig.ESQUERDA) as Number, s(38));
        stack(dc, C + s(2), s(114), s(15), FaceOptions.get(FaceConfig.BAIXO) as Number, s(38));
        stack(dc, C + s(48), s(114), s(15), FaceOptions.get(FaceConfig.DIREITA) as Number, s(38));
        dc.fillRectangle(C - s(50), s(139), s(104), 1);

        // legend of the left arc and steps of the last 7 days
        if (tl != FaceOptions.DATA_NONE) { icon(dc, tl, s(47), s(151)); text(dc, s(58), s(151), fit(dc, legend(tl), s(41)), LEFT); }
        var v = [0, 0, 0, 0, 0, 0, 0] as Array<Number>;
        var hist = ActivityMonitor.getHistory();
        for (var i = 0; i < 6; i++) {
            if (hist != null && i < hist.size() && hist[i] != null && hist[i].steps != null) { v[5 - i] = hist[i].steps as Number; }
        }
        var act = ActivityMonitor.getInfo();
        v[6] = act.steps != null ? act.steps as Number : 0;
        bars(dc, v, C + s(11), s(161), 3, 2, s(17), true);
    }

    // goal data (steps, floors, intensity minutes): percentage of the goal
    function legend(t as Number) as String {
        var v = FaceData.value(t);
        if ((t == 0 || t == 7 || t == 8) && v[1] != null) { return ((v[1] as Float) * 100).toNumber().format("%d") + "%"; }
        return v[0] as String;
    }
}
