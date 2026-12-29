// Cume for the Instinct watches (black and white, see FaceMono.mc)
// Author: Ivo Barbosa
//
// Same layout as the colour version: column of four fields on the left, hours above the minutes with the line between
// them, elevation profile and two fields at the bottom, an arc on each side. The heart rate circle is the round window,
// so the right arc is shorter; at the top, only the next sunrise or sunset (calories where the watch gives none).
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:mono)
class CumeView extends FaceMonoView {
    const N = 27;
    var elev as Array<Number>? = null;       // elevation profile, 0..100

    function initialize() { FaceMonoView.initialize(); }

    function onUpdate(dc) {
        var clock = start(dc);
        var settings = System.getDeviceSettings();
        var tl = FaceOptions.arcData(FaceConfig.ARCOESQ) as Number;
        var tr = FaceOptions.arcData(FaceConfig.ARCODIR) as Number;
        if (tl != FaceOptions.DATA_NONE) { edgeArc(dc, 225, -90, FaceData.fraction(tl) as Float?, 0, 0, s(28), 2 * C); }
        if (tr != FaceOptions.DATA_NONE) { edgeArc(dc, 315, 50, FaceData.fraction(tr) as Float?, 2 * C - s(28), s(66), s(28), 2 * C - s(66)); }

        // heart rate in the window
        dc.setPenWidth(2);
        dc.drawCircle(wx, wy, wr - 3);
        dc.setPenWidth(1);
        windowValue(dc, 1, value(1));

        // next sunrise or sunset, date
        var next = nextSun();
        if (next != null) {
            sunIcon(dc, s(47), s(18), next[1] as Boolean);
            text(dc, s(57), s(18), next[0] as String, LEFT);
        } else { pair(dc, s(70), s(18), 3, s(60)); }
        text(dc, s(68), s(36), dateText(false), CENTRE);

        // time: hours above the minutes with a line between them
        var f = hourFont.get(FaceOptions.get(FaceConfig.LETRAHORA));
        var tx = C - s(1);
        dc.drawText(tx, s(67), f, FaceHourFont.hourText(clock), CENTRE);
        dc.drawText(tx, s(107), f, clock.min.format("%02d"), CENTRE);
        dc.fillRectangle(tx - s(20), s(88) - 1, s(41), 2);

        // left column
        for (var p = 0; p < 4; p++) {
            var t = FaceOptions.get(FaceConfig.DADO1 + p) as Number;
            if (t == FaceOptions.DATA_NONE) { continue; }
            var y = s(57) + p * s(18.5);
            icon(dc, t, s(22), y);
            text(dc, s(33), y, fit(dc, value(t), s(30)), LEFT);
        }

        // right: seconds, sun, notifications
        if (awake) { text(dc, C + s(45), s(81), clock.sec.format("%02d"), CENTRE); }
        var solar = value(11);
        weatherSmall(dc, C + s(33), s(98));
        text(dc, C + s(43), s(98), fit(dc, solar.equals("--") ? temp : solar, s(30)), LEFT);
        icon(dc, 10, C + s(33), s(115));
        var n = settings.notificationCount;
        text(dc, C + s(43), s(115), n > 99 ? "99" : n.format("%d"), LEFT);

        drawElevation(dc);

        // bottom fields
        var t = FaceOptions.get(FaceConfig.BAIXOESQ) as Number;
        pair(dc, C - s(25), s(156), t, s(56));
        pair(dc, C + s(29), s(156), FaceOptions.get(FaceConfig.BAIXODIR) as Number, s(55));
    }

    // small sun beside the solar intensity (the temperature on the watches without solar charging)
    function weatherSmall(dc, x as Number, y as Number) as Void {
        dc.fillCircle(x, y, 3);
        for (var i = 0; i < 8; i++) { mark(dc, x, y, i * 45, 5, 7, 1); }
    }

    function drawElevation(dc) as Void {
        var yb = s(143);
        var x0 = C - s(52);
        var w = s(104);
        dc.fillRectangle(x0, yb, w + 1, 1);
        var e = elev;
        if (e == null) { return; }
        var h = s(14);
        for (var i = 1; i < N; i++) {
            var a = yb - 2 - e[i - 1] * h / 100;
            var b = yb - 2 - e[i] * h / 100;
            var xa = x0 + (i - 1) * w / (N - 1);
            var xb = x0 + i * w / (N - 1);
            dc.drawLine(xa, a, xb, b);
            dc.drawLine(xa, a - 1, xb, b - 1);
        }
        dc.fillCircle(x0 + w, yb - 2 - e[N - 1] * h / 100, 2);
    }

    // last 4 hours of elevation
    function slow() as Void {
        elev = null;
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getElevationHistory)) { return; }
        var it = SensorHistory.getElevationHistory({:period => new Time.Duration(4 * 3600), :order => SensorHistory.ORDER_OLDEST_FIRST});
        var v = [] as Array<Float>;
        var p = it.next();
        while (p != null && v.size() < 240) {
            if (p.data != null) { v.add((p.data as Numeric).toFloat()); }
            p = it.next();
        }
        var n = v.size();
        if (n < 2) { return; }
        var lo = v[0];
        var hi = v[0];
        for (var i = 1; i < n; i++) { if (v[i] < lo) { lo = v[i]; } if (v[i] > hi) { hi = v[i]; } }
        if (hi - lo < 20.0) { lo -= (20.0 - hi + lo) / 2; hi = lo + 20.0; }
        var out = new Array<Number>[N];
        for (var i = 0; i < N; i++) { out[i] = ((v[i * (n - 1) / (N - 1)] - lo) * 100 / (hi - lo)).toNumber(); }
        elev = out;
    }
}
