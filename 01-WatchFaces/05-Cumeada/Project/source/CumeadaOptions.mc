// Cumeada - customisation options (colours and data)
// Author: Ivo Barbosa
import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

module CumeadaOptions {

    // Colours (all from the 64-colour palette of the MIP screen)
    const COLOR_NAMES  = ["Branco", "Laranja", "Verde-água", "Azul", "Vermelho", "Amarelo", "Verde", "Rosa", "Cinzento"];
    const COLOR_VALUES = [0xFFFFFF, 0xFFAA00, 0x00FFAA, 0x00AAFF, 0xFF0000, 0xFFFF00, 0x00FF00, 0xFF55AA, 0xAAAAAA];

    // Data available in the 4 grid fields (the index is the "type" used in code)
    const DATA_NAMES = ["Passos", "Frequência cardíaca", "Body Battery", "Calorias", "Stress", "Altitude", "Bateria",
                        "Andares", "Minutos de intensidade", "Distância", "Notificações", "Intensidade solar", "Nenhum"];
    const DATA_NONE = 12;

    // Data available on the arcs and the matching data type
    const ARC_NAMES = ["Bateria", "Objetivo de passos", "Body Battery", "Stress", "Andares", "Minutos de intensidade",
                       "Intensidade solar", "Nenhum"];
    const ARC_TO_DATA = [6, 0, 2, 4, 7, 8, 11, 12];

    // Fonts for the time digits
    const FONT_NAMES = ["Segmentos (LCD)", "Sistema", "Condensada", "Itálico"];

    // Settings: key (properties.xml), menu title, list type (0 colours, 1 data, 2 arcs, 3 font), default value
    const KEYS     = ["LetraHora", "CorHoras", "CorMinutos", "CorDestaque", "Dado1", "Dado2", "Dado3", "Dado4", "ArcoEsq", "ArcoDir"];
    const TITLES   = ["Letra da hora", "Cor das horas", "Cor dos minutos", "Cor de destaque", "Posição 1", "Posição 2",
                      "Posição 3", "Posição 4", "Arco esquerdo", "Arco direito"];
    const KINDS    = [3, 0, 0, 0, 1, 1, 1, 1, 2, 2];
    const DEFAULTS = [0, 0, 1, 2, 0, 1, 2, 3, 0, 1];

    // setting indices
    const LETRA_HORA = 0;
    const COR_HORAS = 1;
    const COR_MINUTOS = 2;
    const COR_DESTAQUE = 3;
    const DADO1 = 4;
    const ARCO_ESQ = 8;
    const ARCO_DIR = 9;

    // 1-bit black and white screen with a round window (Instinct)
    function mono() as Boolean { return System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_SEMI_OCTAGON; }

    // there the left arc is the round window and the right one is drawn at the left edge (see CumeadaMono.mc)
    function title(i as Number) as String {
        if (mono() && i == ARCO_ESQ) { return "Janela redonda"; }
        if (mono() && i == ARCO_DIR) { return "Arco esquerdo"; }
        return TITLES[i] as String;
    }

    function names(kind as Number) as Array<String> {
        if (kind == 0) { return COLOR_NAMES; }
        if (kind == 1) { return DATA_NAMES; }
        if (kind == 3) { return FONT_NAMES; }
        return ARC_NAMES;
    }

    // stored value (or the default if missing / invalid)
    function get(i) {
        var v = null;
        try {
            v = Application.Properties.getValue(KEYS[i]);
        } catch (e) {
            v = null;
        }
        if (v == null || !(v instanceof Lang.Number) || v < 0 || v >= names(KINDS[i]).size()) {
            v = DEFAULTS[i];
        }
        return v;
    }

    function set(i, v) {
        Application.Properties.setValue(KEYS[i], v);
    }

    function color(i) {
        return COLOR_VALUES[get(i)];
    }
}
