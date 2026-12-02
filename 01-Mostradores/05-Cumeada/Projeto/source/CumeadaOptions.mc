// Cumeada – opções de personalização (cores e dados)
// Autor: Ivo Barbosa
import Toybox.Application;
import Toybox.Lang;

module CumeadaOptions {

    // Cores (todas da paleta de 64 cores do ecrã MIP)
    const COLOR_NAMES  = ["Branco", "Laranja", "Verde-água", "Azul", "Vermelho", "Amarelo", "Verde", "Rosa", "Cinzento"];
    const COLOR_VALUES = [0xFFFFFF, 0xFFAA00, 0x00FFAA, 0x00AAFF, 0xFF0000, 0xFFFF00, 0x00FF00, 0xFF55AA, 0xAAAAAA];

    // Dados possíveis nas 4 posições da grelha (o índice é o "tipo" usado no código)
    const DATA_NAMES = ["Passos", "Frequência cardíaca", "Body Battery", "Calorias", "Stress", "Altitude", "Bateria",
                        "Andares", "Minutos de intensidade", "Distância", "Notificações", "Intensidade solar", "Nenhum"];
    const DATA_NONE = 12;

    // Dados possíveis nos arcos e o tipo de dado correspondente
    const ARC_NAMES = ["Bateria", "Objetivo de passos", "Body Battery", "Stress", "Andares", "Minutos de intensidade",
                       "Intensidade solar", "Nenhum"];
    const ARC_TO_DATA = [6, 0, 2, 4, 7, 8, 11, 12];

    // Tipos de letra para os números da hora
    const FONT_NAMES = ["Segmentos (LCD)", "Garmin", "Condensada", "Itálico"];

    // Definições: chave (properties.xml), título no menu, tipo de lista (0 cores, 1 dados, 2 arcos, 3 letra), valor por omissão
    const KEYS     = ["LetraHora", "CorHoras", "CorMinutos", "CorDestaque", "Dado1", "Dado2", "Dado3", "Dado4", "ArcoEsq", "ArcoDir"];
    const TITLES   = ["Letra da hora", "Cor das horas", "Cor dos minutos", "Cor de destaque", "Posição 1", "Posição 2",
                      "Posição 3", "Posição 4", "Arco esquerdo", "Arco direito"];
    const KINDS    = [3, 0, 0, 0, 1, 1, 1, 1, 2, 2];
    const DEFAULTS = [0, 0, 1, 2, 0, 1, 2, 3, 0, 1];

    // índices das definições
    const LETRA_HORA = 0;
    const COR_HORAS = 1;
    const COR_MINUTOS = 2;
    const COR_DESTAQUE = 3;
    const DADO1 = 4;
    const ARCO_ESQ = 8;
    const ARCO_DIR = 9;

    function names(kind as Number) as Array<String> {
        if (kind == 0) { return COLOR_NAMES; }
        if (kind == 1) { return DATA_NAMES; }
        if (kind == 3) { return FONT_NAMES; }
        return ARC_NAMES;
    }

    // valor guardado (ou o valor por omissão se não existir / for inválido)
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
