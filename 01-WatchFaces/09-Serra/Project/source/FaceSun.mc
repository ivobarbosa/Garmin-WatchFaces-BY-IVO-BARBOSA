// Sunrise and sunset, shared by the watch faces that show them (copy to source\ of each one after changing it)
// Author: Ivo Barbosa
//
// The times come from the watch itself (Complications, API 4.2+, permission ComplicationSubscriber). The location is
// always null for a watch face without the location permission, so calculating them from it is only the fallback.
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Weather;

module FaceSun {
    // [today's sunrise, today's sunset, tomorrow's sunrise] as Time.Moment; null = not known
    function times() as Array {
        var sr = null as Time.Moment?;
        var ss = null as Time.Moment?;
        if (Toybox has :Complications) {        // API 4.2+: the Instinct 2 and the fēnix 6 do not have it
            sr = watchTime(Complications.COMPLICATION_TYPE_SUNRISE);
            ss = watchTime(Complications.COMPLICATION_TYPE_SUNSET);
        }
        var day = new Time.Duration(86400);
        if (sr != null && ss != null && sr.value() != ss.value()) {
            return [sr, ss, sr.add(day)];       // tomorrow's sunrise differs by a couple of minutes at most
        }
        if (!(Toybox has :Weather) || !(Weather has :getSunrise)) { return [null, null, null]; }
        var loc = FaceData.location();          // GPS, weather or the last known location
        if (loc == null) { return [null, null, null]; }
        var now = Time.now();
        return [Weather.getSunrise(loc, now), Weather.getSunset(loc, now), Weather.getSunrise(loc, now.add(day))];
    }

    // the complication gives the seconds since the local midnight
    function watchTime(type as Complications.Type) as Time.Moment? {
        try {
            var v = Complications.getComplication(new Complications.Id(type)).value;
            if (v instanceof Number && v >= 0) { return Time.today().add(new Time.Duration(v % 86400)); }
        } catch (e) { }                         // not available on this watch
        return null;
    }
}
