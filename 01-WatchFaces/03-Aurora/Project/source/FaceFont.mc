// Text sizes of the watch face - same in every watch face
// Author: Ivo Barbosa
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// the fonts of the watch
(:sysfont)
module FaceFont {
    function xt() as Graphics.FontType { return Graphics.FONT_XTINY; }
    function tiny() as Graphics.FontType { return Graphics.FONT_TINY; }
    function small() as Graphics.FontType { return Graphics.FONT_SMALL; }
    function hot() as Graphics.FontType { return Graphics.FONT_NUMBER_HOT; }
    function xtFor(txt as String) as Graphics.FontType { return Graphics.FONT_XTINY; }
    function tinyFor(txt as String) as Graphics.FontType { return Graphics.FONT_TINY; }
}

// Forerunner 165: its font is wider than the one of the fenix and epix, so the same letters come with the watch face
// (Roboto Condensed, SIL OFL)
(:ownfont)
module FaceFont {
    var fX as Graphics.FontType? = null;
    var fT as Graphics.FontType? = null;
    var fS as Graphics.FontType? = null;
    var fH as Graphics.FontType? = null;

    function xt() as Graphics.FontType {
        if (fX == null) { fX = WatchUi.loadResource(Rez.Fonts.TextoXt) as WatchUi.FontResource; }
        return fX as Graphics.FontType;
    }
    function tiny() as Graphics.FontType {
        if (fT == null) { fT = WatchUi.loadResource(Rez.Fonts.TextoT) as WatchUi.FontResource; }
        return fT as Graphics.FontType;
    }
    function small() as Graphics.FontType {
        if (fS == null) { fS = WatchUi.loadResource(Rez.Fonts.TextoT) as WatchUi.FontResource; }
        return fS as Graphics.FontType;
    }
    function hot() as Graphics.FontType {
        if (fH == null) { fH = WatchUi.loadResource(Rez.Fonts.HoraSis) as WatchUi.FontResource; }
        return fH as Graphics.FontType;
    }

    // dates written by the watch in its own language: the watch font for the alphabets that ours does not have
    function xtFor(txt as String) as Graphics.FontType { return known(txt) ? xt() : Graphics.FONT_XTINY; }
    function tinyFor(txt as String) as Graphics.FontType { return known(txt) ? tiny() : Graphics.FONT_TINY; }
    function known(txt as String) as Boolean {
        var c = txt.toCharArray();
        for (var i = 0; i < c.size(); i++) {
            var n = c[i].toNumber();
            if (n > 0x42F || (n > 0x17F && n < 0x386)) { return false; }
        }
        return true;
    }
}
