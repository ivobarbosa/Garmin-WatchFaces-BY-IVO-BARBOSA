// Cumeada - what the colour version (CumeadaView.mc) and the black and white one (CumeadaMono.mc) share:
// readings, altitude history, icons and the texts of the date and time
// Author: Ivo Barbosa
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class CumeadaBase extends WatchUi.WatchFace {

    var C = 130;          // screen centre (device pixels)
    var k = 1.0;          // screen scale (device width / design width)

    // area of the elevation profile (device pixels, set in onLayout)
    var chX0 = 76;
    var chX1 = 160;
    var chYB = 226;
    var chH = 14;
    var lastSlow = -100;
    var elevPts as Array<Array<Number>>? = null;
    var lastElev = null;

    const WAVE = [[-8, 0], [-7, 4], [-5, 3], [-4, -2], [-3, -4], [-2, -1], [0, 3], [1, 3], [2, -1], [4, -4], [5, -2], [6, 2], [8, 4]];
    const RAYS = [[5, 0, 8, 0], [4, 4, 6, 6], [0, 5, 0, 8], [-4, 4, -6, 6], [-5, 0, -8, 0], [-4, -4, -6, -6], [0, -5, 0, -8], [4, -4, 6, -6]];

    var days as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"] : ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    var months as Array<String> = System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR
        ? ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"]
        : ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    function initialize() { WatchFace.initialize(); }

    // icon size -> device pixels: unchanged on the MIP screens, scaled on the AMOLED screens (390 px and more)
    function u(v as Numeric) as Numeric {
        if (iconK < 1.0) { return Math.round(v * iconK * (C > 150 ? C / 130.0 : 1.0)).toNumber(); }
        return C > 150 ? Math.round(v * C / 130.0).toNumber() : v;
    }
    var iconK as Float = 1.0;      // below 1 while a smaller icon is drawn

    // "QUA 30 DEZ"
    function dateText() as String {
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return days[(info.day_of_week as Number) - 1] + " " + (info.day as Number).format("%d") + " " + months[(info.month as Number) - 1];
    }

    // hours in the watch format (12/24 h), two digits
    function hourText(clock) as String {
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) { hour = 12; }
        }
        return hour.format("%02d");
    }

    // half of the width of a circle of radius r (centred on the screen) at height y
    function halfChord(r, y) {
        var d = r * r - (y - C) * (y - C);
        return d > 0 ? Math.sqrt(d).toNumber() : 0;
    }

    // text of an arc: data with a goal (steps, floors, intensity minutes) as a percentage of it, the others as they are
    function arcText(t, act, stats, settings) as String {
        var v = dataValue(t, act, stats, settings);
        if ((t == 0 || t == 7 || t == 8) && v[1] != null) { return ((v[1] as Float) * 100).toNumber().format("%d") + "%"; }
        return v[0] as String;
    }

    // returns [text, fraction 0..1 for bars/arcs or null]
    function dataValue(t, act, stats, settings) as Array {
        if (t == 0) {          // steps
            var steps = (act != null && act.steps != null) ? act.steps : 0;
            var goal = (act != null && act.stepGoal != null && act.stepGoal > 0) ? act.stepGoal : 10000;
            return [steps.format("%d"), steps.toFloat() / goal];
        } else if (t == 1) {   // heart rate
            return [fmt(getHeartRate()), null];
        } else if (t == 2) {   // Body Battery
            var bb = getBodyBattery();
            return [fmt(bb), bb != null ? bb / 100.0 : null];
        } else if (t == 3) {   // calories
            return [fmt(act != null ? act.calories : null), null];
        } else if (t == 4) {   // stress
            var st = getStress();
            return [fmt(st), st != null ? st / 100.0 : null];
        } else if (t == 5) {   // altitude
            var alt = getAltitude();
            return [alt != null ? alt.format("%d") + "m" : "--", null];
        } else if (t == 6) {   // battery
            var b = stats.battery;
            return [b.format("%d") + "%", b / 100.0];
        } else if (t == 7) {   // floors
            var fl = (act != null && (act has :floorsClimbed)) ? act.floorsClimbed : null;
            var fg = (act != null && (act has :floorsClimbedGoal) && act.floorsClimbedGoal != null && act.floorsClimbedGoal > 0) ? act.floorsClimbedGoal : 10;
            return [fmt(fl), fl != null ? fl.toFloat() / fg : null];
        } else if (t == 8) {   // intensity minutes (week)
            var am = null;
            var ag = 150;
            if (act != null && (act has :activeMinutesWeek) && act.activeMinutesWeek != null) { am = act.activeMinutesWeek.total; }
            if (act != null && (act has :activeMinutesWeekGoal) && act.activeMinutesWeekGoal != null && act.activeMinutesWeekGoal > 0) { ag = act.activeMinutesWeekGoal; }
            return [fmt(am), am != null ? am.toFloat() / ag : null];
        } else if (t == 9) {   // distance (today; the API gives cm)
            if (act != null && act.distance != null) {
                return [(act.distance / 100000.0).format("%.1f") + "km", null];
            }
            return ["--", null];
        } else if (t == 10) {  // notifications
            return [settings.notificationCount.format("%d"), null];
        } else if (t == 11) {  // solar intensity
            var sol = (stats has :solarIntensity) ? stats.solarIntensity : null;
            if (sol != null && sol >= 0) { return [sol.format("%d") + "%", sol / 100.0]; }
            return ["--", null];
        }
        return ["", null];
    }

    function fmt(v) { return v != null ? v.toNumber().format("%d") : "--"; }

    function norm(a) {
        while (a < 0) { a += 360; }
        while (a >= 360) { a -= 360; }
        return a;
    }

    function drawIconColor(dc, t, x, y, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (t == 0) {          // steps: two footprints
            dc.fillEllipse(x - u(4), y - u(3), u(3), u(5));
            dc.fillEllipse(x + u(4), y + u(1), u(3), u(5));
        } else if (t == 1) {   // heart
            dc.fillCircle(x - u(3), y - u(1), u(4));
            dc.fillCircle(x + u(3), y - u(1), u(4));
            dc.fillPolygon([[x - u(7), y], [x + u(7), y], [x, y + u(7)]]);
        } else if (t == 2) {   // bolt (Body Battery)
            dc.fillPolygon([[x + u(3), y - u(9)], [x - u(5), y + u(1)], [x, y + u(1)], [x - u(3), y + u(9)], [x + u(5), y - u(1)], [x, y - u(1)]]);
        } else if (t == 3) {   // flame (calories)
            dc.fillCircle(x, y + u(3), u(5));
            dc.fillPolygon([[x - u(5), y + u(3)], [x + u(5), y + u(3)], [x + u(1), y - u(9)]]);
        } else if (t == 4) {   // wave (stress)
            dc.setPenWidth(u(2));
            for (var i = 1; i < WAVE.size(); i++) {
                dc.drawLine(x + u(WAVE[i - 1][0]), y + u(WAVE[i - 1][1]), x + u(WAVE[i][0]), y + u(WAVE[i][1]));
            }
            dc.setPenWidth(1);
        } else if (t == 5) {   // mountain (altitude)
            dc.fillPolygon([[x - u(9), y + u(6)], [x - u(3), y - u(6)], [x + u(1), y - u(1)], [x + u(4), y - u(4)], [x + u(9), y + u(6)]]);
        } else if (t == 6) {   // battery icon
            drawBatteryIcon(dc, x, y, System.getSystemStats().battery, color);
        } else if (t == 7) {   // stairs (floors)
            dc.setPenWidth(u(2));
            var st = [[-8, 6], [-8, 1], [-3, 1], [-3, -4], [3, -4], [3, -9], [8, -9]];
            for (var i = 1; i < st.size(); i++) {
                dc.drawLine(x + u(st[i - 1][0]), y + u(st[i - 1][1]), x + u(st[i][0]), y + u(st[i][1]));
            }
            dc.setPenWidth(1);
        } else if (t == 8) {   // stopwatch (intensity minutes)
            dc.setPenWidth(u(2));
            dc.drawCircle(x, y + u(1), u(6));
            dc.drawLine(x, y + u(1), x, y - u(3));
            dc.setPenWidth(1);
            dc.fillRectangle(x - u(2), y - u(9), u(5), u(2));
        } else if (t == 9) {   // pin (distance)
            dc.fillCircle(x, y - u(3), u(5));
            dc.fillPolygon([[x - u(5), y - u(1)], [x + u(5), y - u(1)], [x, y + u(8)]]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y - u(3), u(2));
        } else if (t == 10) {  // bell (notifications)
            dc.fillCircle(x, y - u(1), u(5));
            dc.fillRectangle(x - u(5), y - u(1), u(11), u(4));
            dc.fillRectangle(x - u(7), y + u(3), u(15), u(2));
            dc.fillCircle(x, y + u(6), u(2));
        } else if (t == 11) {  // sun (solar intensity)
            dc.fillCircle(x, y, u(3));
            dc.setPenWidth(u(2));
            for (var i = 0; i < RAYS.size(); i++) {
                dc.drawLine(x + u(RAYS[i][0]), y + u(RAYS[i][1]), x + u(RAYS[i][2]), y + u(RAYS[i][3]));
            }
            dc.setPenWidth(1);
        }
    }

    function drawBatteryIcon(dc, x, y, batt, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(2));
        dc.drawRectangle(x - u(6), y - u(5), u(12), u(10));
        dc.setPenWidth(1);
        dc.fillRectangle(x + u(6), y - u(2), u(2), u(4));
        var bw = (u(8) * batt / 100).toNumber();
        if (bw > 0) { dc.fillRectangle(x - u(4), y - u(3), bw, u(6)); }
    }

    function updateElevation() {
        elevPts = null;
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getElevationHistory)) { return; }
        var it = SensorHistory.getElevationHistory({
            :period => new Time.Duration(4 * 3600),
            :order => SensorHistory.ORDER_OLDEST_FIRST
        });
        var vals = [];
        var s = it.next();
        while (s != null) {
            if (s.data != null) { vals.add(s.data.toFloat()); }
            s = it.next();
        }
        var n = vals.size();
        if (n < 2) { return; }
        lastElev = vals[n - 1];
        var buckets = 33;
        var pts = new [buckets];
        var mn = 99999.0;
        var mx = -99999.0;
        for (var b = 0; b < buckets; b++) {
            var i0 = (b * n) / buckets;
            var i1 = ((b + 1) * n) / buckets;
            if (i1 <= i0) { i1 = i0 + 1; }
            if (i1 > n) { i1 = n; }
            var sum = 0.0;
            for (var i = i0; i < i1; i++) { sum += vals[i]; }
            var v = sum / (i1 - i0);
            pts[b] = v;
            if (v < mn) { mn = v; }
            if (v > mx) { mx = v; }
        }
        var range = mx - mn;
        if (range < 20.0) { mn -= (20.0 - range) / 2; range = 20.0; }
        var w = chX1 - chX0;
        var h = chH - 3;
        elevPts = new Array<Array<Number>>[buckets];
        for (var b = 0; b < buckets; b++) {
            var x = chX0 + (w * b) / (buckets - 1);
            var y = chYB - 2 - (h * (pts[b] - mn) / range).toNumber();
            elevPts[b] = [x, y];
        }
    }

    function getBodyBattery() {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            return firstValue(SensorHistory.getBodyBatteryHistory({:period => new Time.Duration(7200), :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    // current stress: ActivityMonitor (API 5+) first, then the newest valid sample of the last 2 hours
    // (the newest sample is often empty: stress is not measured while moving)
    function getStress() {
        var act = ActivityMonitor.getInfo();
        if (act != null && (act has :stressScore) && act.stressScore != null && act.stressScore >= 0) {
            return act.stressScore;
        }
        if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
            return firstValue(SensorHistory.getStressHistory({:period => new Time.Duration(7200), :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    // newest valid sample of a sensor history (skips empty samples, at most 120)
    function firstValue(it) {
        if (it == null) { return null; }
        for (var i = 0; i < 120; i++) {
            var s = it.next();
            if (s == null) { return null; }
            if (s.data != null && s.data >= 0) { return s.data.toNumber(); }
        }
        return null;
    }

    function getHeartRate() {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) { return info.currentHeartRate; }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            if (it != null) {
                var s = it.next();
                if (s != null && s.heartRate != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    return s.heartRate;
                }
            }
        }
        return null;
    }

    function getAltitude() {
        var info = Activity.getActivityInfo();
        if (info != null && info.altitude != null) { return info.altitude.toNumber(); }
        if (lastElev != null) { return lastElev.toNumber(); }
        return null;
    }
}
