// Meridiano for the Instinct watches (black and white, see FaceMono.mc)
// Author: Ivo Barbosa
//
// Same grid as the colour version. The 24-hour ring with the daylight is in the round window, with the time left until
// the next sunrise or sunset inside; the battery takes the place of that field at the bottom.
// The Instinct 2 does not know the sun: its ring has no daylight, with the battery inside, and the calories take the place of the sun field.
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:mono)
class MeridianoView extends FaceMonoView {
    function initialize() { FaceMonoView.initialize(); }

    function onUpdate(dc) {
        var clock = start(dc);
        var settings = System.getDeviceSettings();
        drawWindow(dc, clock.hour * 60 + clock.min);

        // upper grid: weather and date | steps of the last 7 days
        weatherIcon(dc, s(33), s(25));
        text(dc, s(45), s(25), fit(dc, temp, s(25)), LEFT);
        text(dc, s(44), s(45), dateText(false), CENTRE);
        dc.fillRectangle(s(73), s(17), 1, s(36));
        var v = [0, 0, 0, 0, 0, 0, 0] as Array<Number>;
        var hist = ActivityMonitor.getHistory();
        for (var i = 0; i < 6; i++) {
            if (hist != null && i < hist.size() && hist[i] != null && hist[i].steps != null) { v[5 - i] = hist[i].steps as Number; }
        }
        var act = ActivityMonitor.getInfo();
        v[6] = act.steps != null ? act.steps as Number : 0;
        bars(dc, v, s(76), s(53), 2, 2, s(29), true);
        dc.fillRectangle(s(9), s(58), s(100), 1);

        // time, with the phone and the alarm at the sides
        hourFont.drawTime(dc, C, s(88), FaceOptions.get(FaceConfig.LETRAHORA), FaceHourFont.hourText(clock), clock.min.format("%02d"), WHITE, WHITE, WHITE);
        if (settings.phoneConnected) { bluetoothIcon(dc, s(22), s(82)); }
        if (!settings.is24Hour) { text(dc, s(22), s(98), clock.hour < 12 ? "AM" : "PM", CENTRE); }
        if (settings.alarmCount > 0) { alarmIcon(dc, 2 * C - s(22), s(81)); }
        if (awake) { text(dc, 2 * C - s(22), s(97), clock.sec.format("%02d"), CENTRE); }
        dc.fillRectangle(s(8), s(108), s(160), 1);

        // row of three fields
        var small = k < 1.0;
        for (var p = 0; p < 3; p++) { pair(dc, C + (p - 1) * s(50), s(small ? 119 : 118), FaceOptions.get(FaceConfig.LINHA1 + p) as Number, s(48)); }
        dc.fillRectangle(s(13), s(small ? 130 : 127), s(150), 1);
        dc.fillRectangle(C, s(small ? 133 : 128), 1, s(small ? 17 : 30));

        // lower grid: name and value (only the icon and the value on the smaller screens)
        cell(dc, C - s(36), FaceOptions.get(FaceConfig.GRELHAESQ) as Number, false);
        cell(dc, C + s(36), FaceOptions.get(FaceConfig.GRELHADIR) as Number, true);

        // bottom: the small field, or the battery instead of the sun, which is in the window
        // (altitude when the window shows the battery)
        var tb = FaceOptions.get(FaceConfig.RODAPE) as Number;
        if (tb == FaceOptions.DATA_NONE) { tb = nextSun() != null ? 6 : 5; }
        pair(dc, C, s(small ? 160 : 166), tb, s(62));
    }

    // name, then icon and value
    function cell(dc, x as Number, t as Number, sunField as Boolean) as Void {
        var names = por ? ["PASSOS", "BPM", "BODY", "KCAL", "STRESS", "ALTITUDE", "BATERIA", "ANDARES", "MINUTOS", "DIST.", "NOTIF.", "SOLAR"]
                        : ["STEPS", "BPM", "BODY", "KCAL", "STRESS", "ALTITUDE", "BATTERY", "FLOORS", "MINUTES", "DIST.", "NOTIF.", "SOLAR"];
        var small = k < 1.0;
        var y = s(small ? 126 : 135);
        if (t == FaceOptions.DATA_NONE) {
            if (!sunField) { return; }
            var next = nextSun();
            if (next != null) {
                var up = next[1] as Boolean;
                if (!small) { text(dc, x, y, por ? (up ? "NASCER" : "OCASO") : (up ? "SUNRISE" : "SUNSET"), CENTRE); }
                sunIcon(dc, x - s(18), y + s(16), up);
                text(dc, x - s(8), y + s(16), next[0] as String, LEFT);
                return;
            }
            t = 3;
        }
        if (!small) { text(dc, x, y, names[t], CENTRE); }
        pair(dc, x, y + s(16), t, s(62));
    }

    // 24-hour ring: noon at the top, midnight at the bottom; daylight thick, marker at the present time
    function drawWindow(dc, now as Number) as Void {
        var r = minuteOfDay(sun[0] as Time.Moment?);
        var e = minuteOfDay(sun[1] as Time.Moment?);
        dc.drawCircle(wx, wy, wr - 4);
        if (r >= 0 && e >= 0 && r != e) {
            dc.setPenWidth(5);
            dc.drawArc(wx, wy, wr - 4, Graphics.ARC_CLOCKWISE, FaceData.norm(-90 - r / 4), FaceData.norm(-90 - e / 4));
        }
        for (var h = 0; h < 24; h += 3) { mark(dc, wx, wy, h * 15 + 180, wr - 8, wr - 1, 1); }
        var a = now / 4.0 + 180;
        dc.setColor(BLACK, CLEAR);
        dc.fillPolygon([polar(wx, wy, a, wr - 12), polar(wx, wy, a + 17, wr + 1), polar(wx, wy, a - 17, wr + 1)]);
        dc.setColor(WHITE, CLEAR);
        dc.fillPolygon([polar(wx, wy, a, wr - 9), polar(wx, wy, a + 10, wr - 1), polar(wx, wy, a - 10, wr - 1)]);
        var next = nextSun();
        if (next != null) {
            var left = next[2] as Number;
            sunIcon(dc, wx, wy - s(9), next[1] as Boolean);
            text(dc, wx, wy + s(5), left >= 60 ? (left / 60).format("%d") + "h" + (left % 60).format("%02d") : left.format("%d") + "m", CENTRE);
        } else { windowValue(dc, 6, fit(dc, value(6), 2 * wr - 24)); }
    }
}
