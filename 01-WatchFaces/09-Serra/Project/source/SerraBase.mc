// Serra - what the colour version (SerraView.mc) and the black and white one (SerraMono.mc) share:
// sunrise and sunset, weather, altitude history and the date
// Author: Ivo Barbosa
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class SerraBase extends WatchUi.WatchFace {

    var C = 130;          // screen centre (device pixels)
    var hourFont;
    var awake = true;

    // weather condition (Weather.CONDITION_* 0..53) -> icon: 0 clear, 1 partly cloudy, 2 cloudy, 3 rain, 4 snow
    const WX_ICON = [0, 1, 2, 3, 4, 2, 3, 4, 2, 2,
                     4, 3, 3, 3, 3, 3, 4, 4, 4, 4,
                     2, 4, 1, 0, 3, 3, 3, 3, 3, 2,
                     2, 3, 2, 2, 4, 2, 3, 2, 2, 2,
                     0, 3, 3, 4, 4, 3, 4, 4, 4, 3,
                     4, 4, 1, 2];

    const CHART_BARS = 6;      // levels of the altitude "mountain"

    // values recalculated only every 10 minutes
    var lastSlow = -100;
    var sunTxt = "--:--";
    var sunUp = true;           // next event: sunrise (true) or sunset (false)
    var srSec = null;           // today's sunrise/sunset (seconds since the epoch) for the night icon
    var ssSec = null;
    var wxIcon = -1;            // -1 = no weather
    var wxTemp = null;
    var chartW as Array<Float>? = null;     // width fraction of each level (top to bottom)
    var chartCur = -1;          // level of the current altitude
    var lastElev = null;

    function initialize() {
        WatchFace.initialize();
        hourFont = new FaceHourFont();
    }

    // icon size -> device pixels: unchanged on the MIP screens, scaled on the AMOLED screens (390 px and more)
    function u(v as Numeric) as Numeric { return FaceScale.px(v); }

    // "QUA 30 DEZ"
    function dateText() as String {
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        return (info.day_of_week as String).toUpper() + " " + (info.day as Number).format("%02d") + " " + (info.month as String).toUpper();
    }

    // altitude: also uses the last value of the elevation history
    function valueText(t) {
        if (t == 5) {
            var alt = getAltitude();
            return alt != null ? alt.format("%d") + "m" : "--";
        }
        return FaceData.value(t)[0];
    }

    // number of lit elements (0..n) for data type t
    function litCount(t, n) {
        if (t == FaceOptions.DATA_NONE) { return 0; }
        var f = FaceData.fraction(t);
        if (f == null) { return 0; }
        var k = (f * n + 0.5).toNumber();
        if (k < 0) { k = 0; }
        if (k > n) { k = n; }
        return k;
    }

    function isNight() {
        var now = Time.now().value();
        if (srSec != null && ssSec != null) { return now < srSec || now >= ssSec; }
        var h = System.getClockTime().hour;
        return h < 7 || h >= 19;
    }

    function updateSun() {
        sunTxt = "--:--";
        sunUp = true;
        srSec = null;
        ssSec = null;
        var sun = FaceSun.times();
        var sr = sun[0];
        var ss = sun[1];
        if (sr == null || ss == null) { return; }
        srSec = sr.value();
        ssSec = ss.value();
        var n = Time.now().value();
        if (n < srSec) {
            sunTxt = fmtMoment(sr);
        } else if (n < ssSec) {
            sunTxt = fmtMoment(ss);
            sunUp = false;
        } else {
            var sr2 = sun[2];
            if (sr2 != null) { sunTxt = fmtMoment(sr2); }
        }
    }

    function fmtMoment(m) {
        var i = Gregorian.info(m, Time.FORMAT_SHORT);
        return FaceHourFont.hourText(i) + ":" + (i.min as Number).format("%02d");
    }

    function updateWeather() {
        wxIcon = -1;
        wxTemp = null;
        if (!(Toybox has :Weather)) { return; }
        var cc = Weather.getCurrentConditions();
        if (cc == null) { return; }
        var c = cc.condition;
        if (c != null) {
            wxIcon = (c >= 0 && c < WX_ICON.size()) ? WX_ICON[c] : 2;
        }
        var tc = cc.temperature;
        if (tc != null) {
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                tc = tc * 9.0 / 5.0 + 32;
            }
            wxTemp = Math.round(tc).toNumber().format("%d");
        }
    }

    // Last 4 hours of elevation -> width of each level of the "mountain"
    function updateElevation() {
        chartW = null;
        chartCur = -1;
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getElevationHistory)) { return; }
        var it = SensorHistory.getElevationHistory({
            :period => new Time.Duration(4 * 3600),
            :order => SensorHistory.ORDER_OLDEST_FIRST
        });
        var vals = [] as Array<Float>;
        var mn = 99999.0;
        var mx = -99999.0;
        var smp = it.next();
        while (smp != null) {
            if (smp.data != null) {
                var v = smp.data.toFloat();
                vals.add(v);
                if (v < mn) { mn = v; }
                if (v > mx) { mx = v; }
            }
            smp = it.next();
        }
        var n = vals.size();
        if (n < 2) { return; }
        lastElev = vals[n - 1];
        var range = mx - mn;
        if (range < 20.0) { mn -= (20.0 - range) / 2; range = 20.0; }

        // level of each sample (0 = bottom .. CHART_BARS-1 = top), then cumulative from the top
        var cnt = new Array<Number>[CHART_BARS];
        for (var b = 0; b < CHART_BARS; b++) { cnt[b] = 0; }
        for (var i = 0; i < n; i++) {
            cnt[level(vals[i], mn, range)] += 1;
        }
        var w = new Array<Float>[CHART_BARS];
        var acc = 0;
        for (var b = CHART_BARS - 1; b >= 0; b--) {
            acc += cnt[b];
            w[CHART_BARS - 1 - b] = acc.toFloat() / n;     // index 0 = top bar
        }
        chartW = w;
        chartCur = CHART_BARS - 1 - level(vals[n - 1], mn, range);
    }

    function level(v, mn, range) as Number {
        var l = ((v - mn) / range * CHART_BARS).toNumber();
        if (l < 0) { l = 0; }
        if (l >= CHART_BARS) { l = CHART_BARS - 1; }
        return l;
    }

    function getAltitude() {
        var info = Activity.getActivityInfo();
        if (info != null && info.altitude != null) { return info.altitude.toNumber(); }
        if (lastElev != null) { return lastElev.toNumber(); }
        return null;
    }
}
