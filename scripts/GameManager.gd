extends Node

# ─────────────────────────────────────────
#  MONEDAS
# ─────────────────────────────────────────
var fichas: float = 0.0
var tokens: int   = 0
var offline_fichas_pendientes: float = 0.0
var offline_segundos_pendientes: int = 0

# ─────────────────────────────────────────
#  IDIOMA
# ─────────────────────────────────────────
# "" = el jugador nunca ha elegido idioma a mano todavía -> se detecta
# el del dispositivo cada vez. En cuanto elige uno en Ajustes, se guarda
# aquí y ya no se vuelve a detectar solo, aunque cambie el idioma del
# dispositivo más adelante.
var idioma_guardado: String = ""

const IDIOMAS_SOPORTADOS: Array[String] = ["es", "en", "pt_BR"]

# Traduce el idioma real del dispositivo a uno de nuestros 3 soportados.
# Cualquier variante de portugués (Portugal, Brasil...) cae en "pt_BR"
# porque es la única que tenemos; cualquier idioma que no sea es/pt cae
# en inglés como idioma puente por defecto.
func _detectar_idioma_dispositivo() -> String:
	match OS.get_locale_language():
		"es": return "es"
		"pt": return "pt_BR"
		_:    return "en"

func idioma_actual() -> String:
	if idioma_guardado != "":
		return idioma_guardado
	return _detectar_idioma_dispositivo()

# Se llama una vez al arrancar (ver _ready()), antes de que ninguna
# pestaña construya su UI, para que todo nazca ya en el idioma correcto.
func aplicar_idioma() -> void:
	TranslationServer.set_locale(idioma_actual())

# La llama AjustesTab.gd cuando el jugador elige un idioma a mano.
func cambiar_idioma(nuevo: String) -> void:
	if not IDIOMAS_SOPORTADOS.has(nuevo) or nuevo == idioma_guardado:
		return
	idioma_guardado = nuevo
	TranslationServer.set_locale(nuevo)
	emit_signal("idioma_cambiado", nuevo)
	guardar()

# ─────────────────────────────────────────
#  TUTORIAL — progreso de mensajes mostrados (Bloque Tutorial, parte 1)
# ─────────────────────────────────────────
# Diccionario simple clave -> bool: cada clave es un mensaje del tutorial
# (una pantalla, un hito) y el valor indica si ya se le ha mostrado al
# jugador. Empieza vacío; get() con default false trata cualquier clave
# no presente como "todavía no visto" (compatible con saves antiguos sin
# necesidad de migración, igual que el resto de flags nuevos del juego).
var tutorial_visto: Dictionary = {}

# Lo consulta Tutorial.gd antes de mostrar un mensaje, para no repetirlo.
func tutorial_ya_visto(clave: String) -> bool:
	return tutorial_visto.get(clave, false)

# Lo llama Tutorial.gd justo después de mostrar un mensaje por primera vez.
# Guarda inmediatamente para no perder el progreso si el jugador cierra
# la partida justo después de ver el mensaje.
func marcar_tutorial_visto(clave: String) -> void:
	if tutorial_visto.get(clave, false):
		return
	tutorial_visto[clave] = true
	guardar()

# ─────────────────────────────────────────
#  CLUB — IDENTIDAD (nombre)
# ─────────────────────────────────────────
var club_nombre: String        = "Tu Club"
var nombre_cambiado_gratis: bool = false

const COSTE_TOKEN_CAMBIO_NOMBRE: int = 1

# ─────────────────────────────────────────
#  PRODUCCIÓN IDLE
# ─────────────────────────────────────────
var fichas_por_segundo: float = 0.0

const PRODUCCION_BASE: float    = 0.2
const BONUS_GRADAS: float       = 0.5
const BONUS_TIENDA: float       = 0.8
const BONUS_CAFETERIA: float    = 1.3
const BONUS_SALA_PRENSA: float  = 2.0
const BONUS_PALCO_VIP: float    = 3.5
const BONUS_ACADEMIA: float     = 5.0

# ─────────────────────────────────────────
#  ESTADIO — niveles y costes base
# ─────────────────────────────────────────
# Gradas — divididas en 4 tribunas independientes (Bloque 4.75/5). Norte
# y Sur son los fondos (detrás de las porterías, más pequeños en la
# realidad); Este y Oeste son las tribunas laterales (más grandes). Por
# eso Norte/Sur topan antes (nivel 30) que Este/Oeste (nivel 50) — mismo
# coste y mismo bonus por nivel, pero Este/Oeste pueden crecer más.
var gradas_norte_nivel: int = 1
var gradas_sur_nivel: int   = 1
var gradas_este_nivel: int  = 1
var gradas_oeste_nivel: int = 1

const NIVEL_MAXIMO_GRADAS_FONDO: int    = 30  # Norte y Sur
const NIVEL_MAXIMO_GRADAS_LATERAL: int  = 50  # Este y Oeste

var tienda_nivel: int      = 1
var cafeteria_nivel: int   = 1
var sala_prensa_nivel: int = 1
var palco_vip_nivel: int   = 1
var academia_nivel: int    = 1

var palco_vip_desbloqueado: bool = false
var academia_desbloqueada: bool  = false

const COSTE_BASE_GRADAS: int      = 50
const COSTE_BASE_TIENDA: int      = 150
const COSTE_BASE_CAFETERIA: int   = 350
const COSTE_BASE_SALA_PRENSA: int = 800
const COSTE_BASE_PALCO_VIP: int   = 1800
const COSTE_BASE_ACADEMIA: int    = 3500

const COSTE_TOKEN_PALCO_VIP: int  = 5
const COSTE_TOKEN_ACADEMIA: int   = 10

const NIVEL_MAXIMO_EDIFICIO: int        = 50
# Curva de costes en dos tramos (ver _coste_exponencial): ×1.8 por nivel hasta
# NIVEL_TRAMO_COSTE y ×1.14 por nivel a partir de ahí. Ajustada tras simular
# la fórmula real de producción (15 oct 2026): objetivo ~6 semanas para
# completar el Estadio con 3 aperturas al día. Valores iniciales: recalibrar
# con un registro CSV en guardado limpio.
# Nov 2026: tramo 2 de ×1.14 a ×1.13 para compensar las obras con tiempo (ver
# OBRAS Y ENTRENAMIENTOS CON TIEMPO): con curva intermedia y 3 huecos el
# simulador da ~47 días, como antes de las esperas (48).
# OJO: el entrenamiento de jugadores (tope 10) no sale nunca del tramo 1.
const NIVEL_TRAMO_COSTE: int            = 10
const MULTIPLICADOR_COSTE_TRAMO1: float = 1.8
const MULTIPLICADOR_COSTE_TRAMO2: float = 1.13

const PALCO_VIP_TOKENS_BASE: int   = 2
const PALCO_VIP_TOKENS_MULT: float = 1.6
const ACADEMIA_TOKENS_BASE: int    = 3
const ACADEMIA_TOKENS_MULT: float  = 1.7
const INTERVALO_HITO_TOKENS: int   = 10

# ─────────────────────────────────────────
#  ENTRENADOR (Bloque 4.75) — nivel 1-50
# ─────────────────────────────────────────
# El Entrenador es distinto a los demás edificios: no se desbloquea con
# tokens al momento (como Palco VIP/Academia), sino al ALCANZAR una
# división concreta, y luego se paga con fichas + tokens a la vez (ver
# desbloquear_entrenador()). Antes de llegar a esa división, ni siquiera
# se puede pagar aunque tengas de sobra — está bloqueado por progreso,
# no solo por precio.
var entrenador_nivel: int          = 1
var entrenador_desbloqueado: bool  = false

# Se pone a true la primera vez que se paga el desbloqueo (fichas + token) y
# NO se toca al prestigiar. Con él a true, en los ciclos siguientes el
# Entrenador se desbloquea GRATIS en cuanto vuelves a llegar a su división
# (la condición de progreso sigue igual en cada ciclo).
var entrenador_comprado_alguna_vez: bool = false

const COSTE_BASE_ENTRENADOR: int   = 5000
const DIVISION_DESBLOQUEO_ENTRENADOR: int   = 4   # Regional III — fin de Provincial
const COSTE_FICHAS_DESBLOQUEO_ENTRENADOR: float = 2500.0
const COSTE_TOKEN_DESBLOQUEO_ENTRENADOR: int    = 1

const ENTRENADOR_BONUS_OVR_POR_NIVEL: float  = 0.5   # máx +25 en nivel 50
const ENTRENADOR_BONUS_PRODUCCION_POR_NIVEL: float = 0.01  # +1%/nivel, máx +50%

# ─────────────────────────────────────────
#  EQUIPO Y LIGA
# ─────────────────────────────────────────
var overall_equipo: int = 45
var nivel_division: int = 1
var temporada: int      = 1
var jornada_actual: int = 0
var puntos: int         = 0
var partidos_ganados: int   = 0
var partidos_empatados: int = 0
var partidos_perdidos: int  = 0
var goles_favor: int  = 0
var goles_contra: int = 0

# OJO: racha_actual/racha_maxima cuentan partidos SIN PERDER (el empate no
# corta la racha; ver simular_partido) y de ellas cuelgan los logros de racha.
# La racha de victorias "pura" es la de abajo (solo para Historial).
var racha_actual: int             = 0
var racha_maxima: int             = 0
var racha_victorias_actual: int   = 0
var racha_victorias_maxima: int   = 0
# Mayor victoria de por vida (Liga y Copa, solo si se gana en el marcador):
# {"rival": String, "gf": int, "gc": int}. Vacío si aún no hay ninguna.
var mayor_victoria: Dictionary    = {}
# Resumen de la última temporada terminada, para la pestaña Historial. Se
# rellena en _calcular_fin_temporada() (antes de que nueva_temporada() ponga
# los contadores a 0). Vacío en partidas antiguas hasta que acabe una.
var ultima_temporada: Dictionary  = {}
var ascensos_totales: int         = 0
var descensos_totales: int        = 0
var trofeos: int                  = 0
var mejor_division_alcanzada: int = 1
var partidos_totales: int         = 0

# Fix yo-yo (post-v0.8.0): a diferencia de mejor_division_alcanzada (récord
# histórico de por vida, nunca se resetea), este es el techo alcanzado
# SOLO dentro del ciclo de Prestigio actual — se resetea a 1 en
# prestigiar(). Se usa para que ascensos/trofeos/tokens de cruce de tier
# solo se den la primera vez que se llega a una división en este ciclo,
# no cada vez que se asciende (lo que permitía farmear infinito subiendo
# y bajando entre las mismas 2-3 divisiones). Ver _calcular_fin_temporada().
var mejor_division_ciclo: int = 1

# Bloque post-v0.7.1 — contadores de por vida de Liga (NUNCA se resetean,
# ni en nueva_temporada() ni en prestigiar()), para el desglose real de
# Historial Total. Antes de esto solo existía partidos_totales (el
# recuento de partidos), no el desglose de victorias/empates/derrotas ni
# los goles acumulados de toda la carrera.
var partidos_ganados_totales: int   = 0
var partidos_empatados_totales: int = 0
var partidos_perdidos_totales: int  = 0
var goles_favor_totales: int        = 0
var goles_contra_totales: int       = 0

# ─────────────────────────────────────────
#  CONFIGURACIÓN DE DIVISIONES
# ─────────────────────────────────────────
# Bloque 4.75/5 — 21 divisiones (7 tiers × 3 sub-niveles: III/II/I).
# "equipos" es el TOTAL de equipos en la división (incluido tú); los
# rivales generados son equipos-1. Bandas de OVR consecutivas y SIN
# solape (a petición expresa: el tope de una es el suelo-1 de la
# siguiente).
# Bloque post-v0.7.0 (rebalance NG+): bandas de 8 puntos, uniformes en
# las 21 divisiones (antes 5, luego 7 — subido a 8 para que el techo de
# división 21 se acerque más a 200). Rango: 45 (división 1) a 212
# (división 21), acorde al nuevo tope de overall_total() de 220 + escalado
# por Prestigio (ver OVERALL_MAXIMO_ABSOLUTO).
const CONFIG_DIVISIONES: Array = [
	{"equipos":  6, "ovr_min":  45, "ovr_max":  52},  # Provincial III
	{"equipos":  6, "ovr_min":  53, "ovr_max":  60},  # Provincial II
	{"equipos":  6, "ovr_min":  61, "ovr_max":  68},  # Provincial I
	{"equipos":  6, "ovr_min":  69, "ovr_max":  76},  # Regional III
	{"equipos":  6, "ovr_min":  77, "ovr_max":  84},  # Regional II
	{"equipos":  6, "ovr_min":  85, "ovr_max":  92},  # Regional I
	{"equipos":  8, "ovr_min":  93, "ovr_max": 100},  # 3ª Federación III
	{"equipos":  8, "ovr_min": 101, "ovr_max": 108},  # 3ª Federación II
	{"equipos":  8, "ovr_min": 109, "ovr_max": 116},  # 3ª Federación I
	{"equipos": 10, "ovr_min": 117, "ovr_max": 124},  # 2ª Federación III
	{"equipos": 10, "ovr_min": 125, "ovr_max": 132},  # 2ª Federación II
	{"equipos": 10, "ovr_min": 133, "ovr_max": 140},  # 2ª Federación I
	{"equipos": 12, "ovr_min": 141, "ovr_max": 148},  # 1ª Federación III
	{"equipos": 12, "ovr_min": 149, "ovr_max": 156},  # 1ª Federación II
	{"equipos": 12, "ovr_min": 157, "ovr_max": 164},  # 1ª Federación I
	{"equipos": 18, "ovr_min": 165, "ovr_max": 172},  # 2ª División III
	{"equipos": 18, "ovr_min": 173, "ovr_max": 180},  # 2ª División II
	{"equipos": 18, "ovr_min": 181, "ovr_max": 188},  # 2ª División I
	{"equipos": 20, "ovr_min": 189, "ovr_max": 196},  # 1ª División III
	{"equipos": 20, "ovr_min": 197, "ovr_max": 204},  # 1ª División II
	{"equipos": 20, "ovr_min": 205, "ovr_max": 212},  # 1ª División I
]

const NOMBRES_TIERS_DIVISION: Array = [
	"Provincial", "Regional", "Tercera Federación", "Segunda Federación",
	"Primera Federación", "Segunda División", "Primera División"
]

# Tokens al cruzar de un TIER al siguiente (ascenso de sub-nivel "I" al
# "III" del tier de arriba). Índice = tier de origen (0 = Provincial→
# Regional, 5 = Segunda División→Primera División). El salto final,
# ganar estando ya en Primera División I, se trata aparte como "campeón
# absoluto" (ver _calcular_fin_temporada).
const TABLA_TOKENS_ASCENSO_TIER: Array = [1, 1, 2, 2, 3, 5]
const TOKENS_CAMPEON_ABSOLUTO: int = 10
const NIVEL_DIVISION_MAXIMO: int = 21

# Premio de fin de temporada: todas las posiciones dan fichas.
const FICHAS_BASE_TEMPORADA: float = 150.0
const CRECIMIENTO_FICHAS_TEMPORADA: float = 1.35
const FRACCION_PREMIO_SEGUNDO: float = 0.5   # 2º puesto
const FRACCION_PREMIO_ULTIMO: float = 0.1    # último puesto


# Recompensas por partido — 21 entradas (7 tiers × 3 sub-niveles del
# Bloque 5). Las 21 divisiones están confirmadas jugables de extremo a
# extremo (Provincial III → Primera División I), así que las 21 filas
# están activas — no queda ninguna "dormida".
const CONFIG_RECOMPENSAS_PARTIDO: Array = [
	{"victoria": 10.0, "empate": 5.0,  "derrota": 1.0},   # Provincial III
	{"victoria": 11.0, "empate": 5.5,  "derrota": 1.1},   # Provincial II
	{"victoria": 12.0, "empate": 6.0,  "derrota": 1.2},   # Provincial I
	{"victoria": 13.0, "empate": 6.5,  "derrota": 1.3},   # Regional III
	{"victoria": 14.0, "empate": 7.0,  "derrota": 1.4},   # Regional II
	{"victoria": 15.0, "empate": 7.5,  "derrota": 1.5},   # Regional I
	{"victoria": 16.0, "empate": 8.0,  "derrota": 1.6},   # 3ª Fed III
	{"victoria": 17.0, "empate": 8.5,  "derrota": 1.7},   # 3ª Fed II
	{"victoria": 18.0, "empate": 9.0,  "derrota": 1.8},   # 3ª Fed I
	{"victoria": 19.0, "empate": 9.5,  "derrota": 1.9},   # 2ª Fed III
	{"victoria": 20.0, "empate": 10.0, "derrota": 2.0},   # 2ª Fed II
	{"victoria": 21.0, "empate": 10.5, "derrota": 2.1},   # 2ª Fed I
	{"victoria": 22.0, "empate": 11.0, "derrota": 2.2},   # 1ª Fed III
	{"victoria": 23.0, "empate": 11.5, "derrota": 2.3},   # 1ª Fed II
	{"victoria": 24.0, "empate": 12.0, "derrota": 2.4},   # 1ª Fed I
	{"victoria": 25.0, "empate": 12.5, "derrota": 2.5},   # 2ª Div III
	{"victoria": 26.0, "empate": 13.0, "derrota": 2.6},   # 2ª Div II
	{"victoria": 27.0, "empate": 13.5, "derrota": 2.7},   # 2ª Div I
	{"victoria": 28.0, "empate": 14.0, "derrota": 2.8},   # 1ª Div III
	{"victoria": 30.0, "empate": 15.0, "derrota": 3.0},   # 1ª Div II
	{"victoria": 32.0, "empate": 16.0, "derrota": 3.2},   # 1ª Div I
]

const POOL_NOMBRES_CLUBES: Array = [
	"FC Vecindario",    "Atlético Barrio",   "Deportivo Local",  "UD Periferia",
	"Racing Suburbio",  "Real Alameda",      "CF Montaña",       "Sporting Ribera",
	"CD Vallejo",       "FC Estrella",       "Atlético Norte",   "Deportivo Sur",
	"UD Poniente",      "Racing Levante",    "CF Tramontana",    "Real Fortuna",
	"Sporting Colinas", "CD Esperanza",      "FC Progreso",      "UD Victoria",
	"Atlético Cumbre",  "Deportivo Roca",    "Racing Praderas",  "CF Torrente",
	"Real Campiña",     "Sporting Nobleza",  "CD Horizonte",     "FC Vanguardia",
	"UD Cenit",         "Racing Altamira",   "CF Primavera",     "Real Veredas",
	"Deportivo Cisne",  "FC Hidalgo",        "UD Serrano"
]

# ─────────────────────────────────────────
#  RIVALES IA
# ─────────────────────────────────────────
var rivales: Array = []

# ─────────────────────────────────────────
#  MERCADO DE JUGADORES
# ─────────────────────────────────────────
var mercado_jugadores: Array      = []
var tiempo_ultima_rotacion: float = 0.0

const JUGADORES_EN_MERCADO: int      = 3
const ROTACION_MERCADO_SEGUNDOS: int = 8 * 3600

const NOMBRES_JUGADORES: Array = [
	"Ramos", "García", "López", "Martínez", "Fernández",
	"González", "Sánchez", "Pérez", "Díaz", "Torres",
	"Jiménez", "Moreno", "Muñoz", "Álvarez", "Romero",
	"Alonso", "Gutiérrez", "Navarro", "Serrano", "Molina",
	"Castro", "Ortega", "Delgado", "Vega", "Rubio",
	"Iglesias", "Herrera", "Medina", "Guerrero", "Cabrera",
	"Reyes", "Soto", "Campos", "Vidal", "Aguilar",
	"Cortés", "Peña", "Flores", "Rojas", "Cano",
	"Blanco", "Santos", "Marín", "Prieto", "Calvo",
	"Cruz", "Gil", "Núñez", "Ibáñez", "Vargas",
	"Montes", "Carmona", "Salas", "Lozano", "Fuentes",
	"Pascual", "Domínguez", "Bravo", "Mendoza", "Rivas",
	"Andrade", "Esteban", "Ferrer", "Duarte", "Bustos",
	"Contreras", "Silva", "Rosales", "Escobar", "Cordero",
	"Vicente", "Bernal", "Arroyo", "Paredes", "Villalba",
	"Zamora", "Aranda", "Espinosa", "Cabello", "Ojeda"
]

var mercado_premium: Array               = []
const JUGADORES_EN_MERCADO_PREMIUM: int  = 2

# Hueco extra (Fase 5): compra única con tokens que sube el Premium de 2 a 3
# jugadores por rotación. Sobrevive al Prestigio: prestigiar() no la toca.
const COSTE_TOKEN_HUECO_PREMIUM: int  = 3
var hueco_extra_premium_comprado: bool = false

# Rareza del Mercado Premium (Bloque 4.75). Cada rareza da un bono de
# overall FIJO que se suma al overall ya sorteado del jugador, ANTES de
# calcular el precio — así el precio ya sale más caro solo por ser más
# fuerte, sin necesitar un multiplicador de precio aparte. La rareza se
# guarda para siempre en el jugador (para logros futuros de plantilla).
const CONFIG_RAREZA: Array = [
	{"nombre": "Normal",    "probabilidad": 0.70, "bono_overall": 0},
	{"nombre": "Destacado", "probabilidad": 0.25, "bono_overall": 3},
	{"nombre": "Estrella",  "probabilidad": 0.05, "bono_overall": 7},
]

# Sortea una rareza según CONFIG_RAREZA y devuelve su índice.
func _sortear_rareza() -> int:
	var tirada: float    = randf()
	var acumulado: float = 0.0
	for i in CONFIG_RAREZA.size():
		acumulado += CONFIG_RAREZA[i]["probabilidad"]
		if tirada < acumulado:
			return i
	return CONFIG_RAREZA.size() - 1  # por redondeos, cae aquí como último recurso

# Garantía de Destacado en el Mercado Premium. Si una generación completa
# del Premium (todos sus huecos, incluido el extra) sale sin ningún Destacado
# ni Estrella, el contador sube 1. Cuando ya van ROTACIONES_PARA_GARANTIA
# seguidas así y la siguiente vuelve a salir sin ninguno, se fuerza un
# Destacado. NO toca CONFIG_RAREZA, así que la probabilidad de Estrella
# (5%) y los hitos de Ojeador de Estrellas quedan igual.
const ROTACIONES_PARA_GARANTIA: int = 2
const INDICE_RAREZA_DESTACADO: int  = 1  # posición de "Destacado" en CONFIG_RAREZA
var rotaciones_premium_sin_destacado: int = 0

# Claves de traducción de cada rareza. Los identificadores ("Normal",
# "Destacado", "Estrella") son lo que se guarda en el save y lo que
# comparan los match, así que NO se traducen: solo se traduce al pintar.
const CLAVES_RAREZA: Dictionary = {
	"Normal":    "COMUN_RAREZA_NORMAL",
	"Destacado": "COMUN_RAREZA_DESTACADO",
	"Estrella":  "COMUN_RAREZA_ESTRELLA",
}

func nombre_rareza(rareza: String) -> String:
	return tr(CLAVES_RAREZA.get(rareza, "COMUN_RAREZA_NORMAL"))

var tiempo_ultima_rotacion_premium: float          = 0.0
const ROTACION_MERCADO_PREMIUM_SEGUNDOS: int       = 12 * 3600

const COSTE_ROTACION_TRAMO_1: int = 4
const COSTE_ROTACION_TRAMO_2: int = 3
const COSTE_ROTACION_TRAMO_3: int = 2
const COSTE_ROTACION_TRAMO_4: int = 1

# Bloque 4.75/5 — Overall ampliado y Entrenador.
# overall_equipo (lo que compras en el mercado) tiene su propio tope,
# separado del bono del Entrenador: así cada fuente de progreso tiene
# su propio límite y no se pisan entre sí.
const OVERALL_MAXIMO_EQUIPO: int = 120   # tope de overall_equipo (solo fichajes)
const OVERALL_MAXIMO_ABSOLUTO: int = 220 # tope final entre Mercado + Entrenador + Entrenamiento de Plantilla — 8 puntos por encima del rival más duro de división 21 (212), para que con todo invertido tengas ventaja real, no solo empate

# ─────────────────────────────────────────
#  PRESTIGIO — "Legado del Club" (Bloque post-v0.6	.0, Bloque 2)
# ─────────────────────────────────────────
# Se desbloquea al haber sido CAMPEÓN de Primera División I (nivel 21)
# al menos una vez — no solo llegar, ganarla. Ver rama "campeon_tope" de
# _calcular_fin_temporada(). El jugador decide cuándo prestigiar, nunca
# es automático (botón manual en ClubTab.gd con ConfirmationDialog).
var nivel_prestigio: int      = 0
var ha_sido_campeon_max: bool = false

const PRESTIGIO_BONUS_PRODUCCION_POR_NIVEL: float = 0.10  # +10% permanente/nivel, acumulable
const TOKENS_POR_PRESTIGIO: int                   = 5

# Escalado NG+: un ÚNICO número compartido entre rivales y tu propio tope,
# para que la brecha entre ambos no se dispare en prestigios altos (a
# petición expresa — antes se planteó 8 para rivales y 10 para el
# jugador, pero eso ampliaría la ventaja del jugador con cada ciclo).
const BONUS_OVR_POR_PRESTIGIO: int = 8

# Fix post-v0.7.1 (parte 3): sin esto, overall_equipo siempre volvía a un
# 45 fijo tras prestigiar, mientras los rivales de división 1 sí escalaban
# con BONUS_OVR_POR_PRESTIGIO — la diferencia se disparaba cada ciclo hasta
# hacer casi imposible ganar la primera división (probabilidad mínima del
# 10%). Mitad de bono que los rivales, a petición expresa: sigue costando
# subir divisiones tras cada prestigio, pero deja de ser un muro.
const BONUS_OVR_INICIAL_POR_PRESTIGIO: int = 4

# Los costes de Estadio y Entrenamiento de Plantilla son fijos por
# diseño — sin este multiplicador, con la producción +10%/nivel pero los
# costes siempre iguales, cada ciclo de Prestigio se completaría más y
# más rápido hasta sentirse "gratis". Este freno es deliberadamente más
# suave que el +10% de producción, para que cada ciclo siga siendo algo
# más rápido que el anterior (recompensa real por prestigiar), sin
# volverse trivial de golpe.
const BONUS_COSTE_PORCENTAJE_POR_PRESTIGIO: float = 0.05

func _multiplicador_coste_prestigio() -> float:
	return 1.0 + nivel_prestigio * BONUS_COSTE_PORCENTAJE_POR_PRESTIGIO

# ─────────────────────────────────────────
#  COPA/CHAMPIONS — Bloque post-v0.7.1
# ─────────────────────────────────────────
# Se desbloquea al llegar a nivel_prestigio >= 1. Rivales generados
# APARTE de los de Liga (no dependen del tamaño de tu división actual),
# así el número de rondas es fijo por grupo de divisiones sin importar
# cuántos equipos tenga tu Liga en ese momento — evita el problema real
# de que Provincial (6 equipos) no tiene sitio para un bracket grande.
const CLAVES_RONDAS_COPA_MAX: Array = [
	"COMUN_RONDA_DIECISEISAVOS", "COMUN_RONDA_OCTAVOS", "COMUN_RONDA_CUARTOS",
	"COMUN_RONDA_SEMIFINAL", "COMUN_RONDA_FINAL"
]

# Rondas según el tamaño de tu liga (= equipos - 1 de tu división actual; NO
# cuenta la vuelta, así que la Copa sigue teniendo las mismas rondas). Provincial/Regional (5) -> 3 rondas; 3ª/2ª
# Federación (7-9) -> 4; 1ª Federación/2ª/1ª División (11+) -> 5.
func _rondas_copa_para_division() -> int:
	var n: int = rivales.size()
	if n <= 5:
		return 3
	elif n <= 9:
		return 4
	else:
		return 5

# "indice_ronda" es 0-based dentro de las rondas_totales de ESTA
# temporada (no siempre empieza en Dieciseisavos/Round of 32). Ej: con 3
# rondas totales, indice_ronda 0 = Cuartos, 1 = Semifinal, 2 = Final.
func nombre_ronda_copa(indice_ronda: int, rondas_totales: int) -> String:
	var offset: int = CLAVES_RONDAS_COPA_MAX.size() - rondas_totales
	return tr(CLAVES_RONDAS_COPA_MAX[offset + indice_ronda])

# Rivales de Copa: banda de tu división + un plus fijo (una Copa cruza
# categorías, se supone algo más dura que tu Liga habitual), + el mismo
# bonus de Prestigio que ya usan los rivales de Liga (ver _generar_rivales).
const COPA_BONUS_OVR_DIFICULTAD: int = 5

func _generar_rival_copa() -> Dictionary:
	var config: Dictionary   = CONFIG_DIVISIONES[nivel_division - 1]
	var bonus_prestigio: int = nivel_prestigio * BONUS_OVR_POR_PRESTIGIO
	var ovr_min: int = config["ovr_min"] + bonus_prestigio + COPA_BONUS_OVR_DIFICULTAD
	var ovr_max: int = config["ovr_max"] + bonus_prestigio + COPA_BONUS_OVR_DIFICULTAD
	var nombres: Array = POOL_NOMBRES_CLUBES.duplicate()
	nombres.shuffle()
	return {"nombre": nombres[0], "overall": randi_range(ovr_min, ovr_max)}

# Recompensa por ronda ganada: más que un partido normal de Liga (para
# que se note "especial"), creciendo un poco más cuanto más alta la
# ronda, con el mismo techo de sobre-inversión que usa la Liga
# (ver _produccion_efectiva_partido).
const COPA_RECOMPENSA_BASE_MULTIPLICADOR: float = 1.5
const COPA_RECOMPENSA_INCREMENTO_RONDA: float   = 0.3
const COPA_TOKENS_POR_TAMANO: Dictionary        = {3: 1, 4: 2, 5: 3}

func _calcular_recompensa_copa(indice_ronda: int, gano: bool) -> float:
	var resultado_texto: String     = "victoria" if gano else "derrota"
	var base: float                 = _obtener_recompensa_partido(resultado_texto)
	var multiplicador_ronda: float  = COPA_RECOMPENSA_BASE_MULTIPLICADOR + indice_ronda * COPA_RECOMPENSA_INCREMENTO_RONDA
	return base * multiplicador_ronda + _produccion_efectiva_partido() * PESO_PRODUCCION_PARTIDO

# Estado de la Copa de la temporada en curso.
var copa_rondas_totales: int      = 0
var copa_ronda_actual: int        = 0
var copa_decidida: bool           = false   # ya ganada o eliminada esta temporada
var copa_rival_actual: Dictionary = {}
var copa_trofeos_totales: int     = 0       # de por vida, para Historial
var copa_racha_finales_actual: int = 0      # ediciones de Copa ganadas SEGUIDAS
var copa_racha_finales_maxima: int = 0      # mejor racha conseguida, de por vida

# Bloque post-v0.7.1 (parte 2) — estadísticas de la edición EN CURSO
# (se resetean en _generar_calendario_temporada(), igual que el resto del
# estado de la Copa de esta temporada).
var copa_rondas_ganadas_temporada: int = 0
var copa_goles_favor_temporada: int    = 0
var copa_goles_contra_temporada: int   = 0

# Bloque post-v0.7.1 (parte 4) — historial ronda a ronda de la edición EN
# CURSO (para las "llaves visuales" en CopaTab). Cada entrada: {ronda,
# rival, gano, goles_favor, goles_contra, fue_penaltis}. Se resetea junto
# al resto del estado de temporada de Copa, en _generar_calendario_temporada().
var copa_historial_temporada: Array = []

# Estadísticas de Copa DE POR VIDA (nunca se resetean), para el desglose
# de Historial Total — misma idea que los contadores de Liga de arriba.
var copa_partidos_totales: int        = 0
var copa_rondas_ganadas_totales: int  = 0
var copa_rondas_perdidas_totales: int = 0
var copa_goles_favor_totales: int     = 0
var copa_goles_contra_totales: int    = 0

# Calendario de la temporada: qué turnos son Liga ("L") y cuáles son
# Copa ("C"). Se recalcula al empezar cada temporada (nueva_temporada())
# y al prestigiar por primera vez. El ÚLTIMO turno SIEMPRE es Liga; la
# Final de Copa (si se llega a jugar) cae siempre en el penúltimo.
var calendario_temporada: Array = []
var indice_calendario: int      = 0
# Cómo salió cada turno ya jugado: "G" (ganado), "E" (empatado) o "P" (perdido).
# Solo crece al jugar, así que resultados_calendario[i] es el turno i (i < indice_calendario).
var resultados_calendario: Array = []

# ── LIGA A UNA O DOS VUELTAS ──
# VUELTAS_LIGA = 2: ida y vuelta (juegas dos veces contra cada rival, así que una
# liga de N equipos tiene 2×(N-1) jornadas). VUELTAS_LIGA = 1: solo ida, como
# antes (interruptor para apagarlo).
# Balance (medido, ver notas del cambio): NO se tocan los premios por partido ni
# el ancla de precios del Mercado (_fichas_por_temporada_division usa equipos-1
# a propósito). Resultado: los ingresos POR DÍA no cambian (los partidos que se
# tocan al día son los mismos, y cada uno paga lo de siempre); lo que cambia es
# que la temporada dura el doble y el campeón es más fiable (menos azar).
# FACTOR_PREMIO_PARTIDO_LIGA = 0.5 haría que cada temporada pague lo mismo que
# antes (a costa de bajar el ingreso por partido).
const VUELTAS_LIGA: int = 2
const FACTOR_PREMIO_PARTIDO_LIGA: float = 1.0
# Cuánto pesa cada punto de overall de diferencia en un partido de LIGA: la
# probabilidad de ganar es 0.45 + diferencia × PENDIENTE (entre 0.1 y 0.9). Con
# ida y vuelta el más fuerte gana la liga más veces (hay menos azar); bajar la
# pendiente devuelve parte de ese azar. Afecta a TODOS los partidos de Liga
# (los tuyos y los de los rivales entre sí), no a la Copa.
const PENDIENTE_VICTORIA_LIGA: float = 0.01

# Jornadas que tiene la temporada de Liga (ida y vuelta incluidas).
func jornadas_totales() -> int:
	return rivales.size() * VUELTAS_LIGA

# Posición en `rivales` del rival de una jornada: en la vuelta se repite el
# mismo orden de la ida, así un rival nunca juega dos veces seguidas contra ti.
func indice_rival_de_jornada(jornada: int) -> int:
	return jornada % maxi(1, rivales.size())

# ¿Esa jornada es de la vuelta? (siempre false con VUELTAS_LIGA = 1)
func es_jornada_de_vuelta(jornada: int) -> bool:
	return jornada >= rivales.size()

func _generar_calendario_temporada() -> void:
	var n_liga: int = jornadas_totales()
	copa_rondas_totales = _rondas_copa_para_division() if nivel_prestigio >= 1 else 0
	var total: int = n_liga + copa_rondas_totales

	calendario_temporada = []
	calendario_temporada.resize(total)
	for i in total:
		calendario_temporada[i] = "L"

	if copa_rondas_totales > 0:
		calendario_temporada[total - 2] = "C"  # Final: penúltimo turno, fijo
		var huecos: int    = total - 2         # turnos 0..total-3 disponibles para el resto
		var restantes: int = copa_rondas_totales - 1
		for i in restantes:
			var pos: int = int(round(float(i + 1) * huecos / float(restantes + 1))) - 1
			calendario_temporada[clamp(pos, 0, huecos - 1)] = "C"

	indice_calendario  = 0
	resultados_calendario = []
	copa_ronda_actual   = 0
	copa_decidida       = false
	copa_rival_actual   = {}
	copa_rondas_ganadas_temporada = 0
	copa_goles_favor_temporada    = 0
	copa_goles_contra_temporada   = 0
	copa_historial_temporada      = []

func turno_actual() -> String:
	if indice_calendario >= calendario_temporada.size():
		return "ninguno"
	return "liga" if calendario_temporada[indice_calendario] == "L" else "copa"

func _avanzar_calendario(resultado: String) -> void:
	resultados_calendario.append(resultado)
	indice_calendario += 1

# Una vez decidida (ganada o perdida), los turnos de Copa que quedasen
# esta temporada pasan a ser de Liga — no se puede reabrir el bracket
# hasta nueva_temporada().
func _cerrar_copa_temporada() -> void:
	copa_decidida = true
	# Empieza en el turno SIGUIENTE: el de Copa que se está cerrando se queda como "C".
	for i in range(indice_calendario + 1, calendario_temporada.size()):
		calendario_temporada[i] = "L"
	# Los turnos de Copa que sobran NO se quedan como partidos de Liga de más:
	# se recorta el calendario a los partidos de Liga que de verdad quedan (más el
	# turno de Copa que se está cerrando, que _avanzar_calendario() deja atrás).
	# Así el calendario no enseña casillas que nunca se jugarán, y al acabar la
	# Liga el turno pasa a "ninguno".
	var liga_restante: int = maxi(0, jornadas_totales() - jornada_actual)
	calendario_temporada.resize(mini(calendario_temporada.size(), indice_calendario + 1 + liga_restante))

signal copa_partido_jugado(resultado: Dictionary)
signal copa_desbloqueada

# Simula un partido de Copa (eliminación directa: no hay empate posible
# a la larga, si sale empate en la tirada se resuelve con un desempate
# 50/50, tipo tanda de penaltis, sin mirar overall).
func jugar_partido_copa() -> Dictionary:
	if turno_actual() != "copa":
		return {"error": "no_toca_copa"}

	if copa_rival_actual.is_empty():
		copa_rival_actual = _generar_rival_copa()

	var diferencia: int      = overall_total() - copa_rival_actual["overall"]
	var prob_victoria: float = clamp(0.45 + diferencia * 0.01, 0.1, 0.9)
	var tirada: float        = randf()
	var gano: bool
	var fue_penaltis: bool      = false
	var goles_favor_partido: int
	var goles_contra_partido: int

	if tirada < prob_victoria:
		goles_favor_partido  = randi_range(1, 4)
		goles_contra_partido = randi_range(0, goles_favor_partido - 1)
		gano = true
	elif tirada < prob_victoria + 0.2:
		goles_favor_partido  = randi_range(0, 3)
		goles_contra_partido = goles_favor_partido
		fue_penaltis = true
		gano = randf() < 0.5  # empate -> desempate 50/50, tipo penaltis
	else:
		goles_contra_partido = randi_range(1, 4)
		goles_favor_partido  = randi_range(0, goles_contra_partido - 1)
		gano = false

	# Estadísticas de Copa (temporada actual + de por vida). Los goles de
	# la tanda de penaltis no se cuentan como goles marcados/encajados,
	# igual que en el fútbol real solo cuentan los del tiempo reglamentario.
	copa_goles_favor_temporada  += goles_favor_partido
	copa_goles_contra_temporada += goles_contra_partido
	copa_goles_favor_totales    += goles_favor_partido
	copa_goles_contra_totales   += goles_contra_partido
	copa_partidos_totales       += 1

	var es_final: bool      = copa_ronda_actual == copa_rondas_totales - 1
	var recompensa: float   = 0.0
	var tokens_ganados: int = 0

	# "ronda_indice" y "rondas_totales" van en bruto (números), no el nombre
	# ya traducido: así quien reciba la señal puede llamar a
	# nombre_ronda_copa() cuando le toque PINTAR el resultado, no cuando se
	# jugó el partido, y el texto sale bien aunque el jugador cambie de
	# idioma después de jugar (ver CopaTab.gd / _actualizar_resultado_label()).
	var resultado: Dictionary = {
		"rival":          copa_rival_actual["nombre"],
		"ronda_indice":   copa_ronda_actual,
		"rondas_totales": copa_rondas_totales,
		"gano":           gano,
		"es_final":       es_final,
		"goles_favor":    goles_favor_partido,
		"goles_contra":   goles_contra_partido,
		"fue_penaltis":   fue_penaltis,
	}

	# Mayor victoria: solo cuenta ganar en el marcador (no por penaltis).
	if gano and goles_favor_partido > goles_contra_partido:
		_registrar_mayor_victoria(str(copa_rival_actual["nombre"]), goles_favor_partido, goles_contra_partido)

	# Bloque post-v0.7.1 (parte 4) — guarda esta ronda en el historial de la
	# edición EN CURSO, para que CopaTab pueda pintar las llaves visuales.
	copa_historial_temporada.append({
		"ronda_indice":  copa_ronda_actual,
		"rival":         copa_rival_actual["nombre"],
		"gano":          gano,
		"goles_favor":   goles_favor_partido,
		"goles_contra":  goles_contra_partido,
		"fue_penaltis":  fue_penaltis,
	})

	# Recompensa en fichas SIEMPRE, gane o pierda (igual que Liga: la tabla
	# fija ya da mucho menos en derrota que en victoria, y ambas comparten
	# el mismo techo por sobre-inversión que el resto de partidos).
	recompensa = _calcular_recompensa_copa(copa_ronda_actual, gano)
	añadir_fichas(recompensa)
	resultado["recompensa"] = recompensa

	if gano:
		copa_rondas_ganadas_temporada += 1
		copa_rondas_ganadas_totales   += 1

		if es_final:
			tokens_ganados        = COPA_TOKENS_POR_TAMANO.get(copa_rondas_totales, 1)
			tokens               += tokens_ganados
			copa_trofeos_totales += 1
			copa_racha_finales_actual += 1
			copa_racha_finales_maxima  = max(copa_racha_finales_maxima, copa_racha_finales_actual)
			emit_signal("tokens_actualizados", tokens)
			resultado["tokens_ganados"] = tokens_ganados
			_comprobar_logros_copa()
			_comprobar_logros_racha_copa()
			_cerrar_copa_temporada()
		else:
			copa_ronda_actual += 1
			copa_rival_actual  = {}
	else:
		copa_rondas_perdidas_totales += 1
		copa_racha_finales_actual     = 0
		_cerrar_copa_temporada()

	_avanzar_calendario("G" if gano else "P")
	emit_signal("copa_partido_jugado", resultado)
	guardar()
	return resultado

# ─────────────────────────────────────────
#  PLANTILLA-LITE (Bloque post-v0.6.0, Bloque 3)
# ─────────────────────────────────────────
# Array persistente de jugadores fichados. simular_partido() NO lo toca
# — sigue comparando overall_total() contra el rival como siempre; la
# Plantilla es una capa de gestión encima, no un rediseño del simulador.
# "precio_pagado" no estaba en el diseño original: hace falta guardarlo
# para poder calcular el reembolso del 50% al vender (ver vender_jugador()).
var plantilla: Array = []

const NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR: int = 10
const DECIMAS_OVR_POR_NIVEL_ENTRENAMIENTO: Dictionary = {"Normal": 2, "Destacado": 3, "Estrella": 4}
const PORCENTAJE_REEMBOLSO_VENTA: float = 0.5

const COSTE_BASE_ENTRENAMIENTO_NORMAL: int    = 300
const COSTE_BASE_ENTRENAMIENTO_DESTACADO: int = 600
const COSTE_BASE_ENTRENAMIENTO_ESTRELLA: int  = 1200

# Fix farmeo de Fichajes (post-v0.8.0): sin esto, fichar-vender-repetir con
# el jugador más barato disponible era un grind pasivo sin ninguna decisión
# real. 12h porque ya es la cifra que el jugador conoce del ciclo del
# Mercado Premium (ROTACION_MERCADO_PREMIUM_SEGUNDOS) — no una cifra nueva
# que aprenderse.
const COOLDOWN_VENTA_JUGADOR_SEGUNDOS: int = 12 * 3600

# Nombres de pila para combinar con NOMBRES_JUGADORES (apellidos) y evitar
# que la Plantilla acabe con nombres repetidos (40 pila × 80 apellidos =
# 3.200 combinaciones, suficiente margen).
const NOMBRES_PILA: Array = [
	"Alejandro", "Daniel", "Javier", "Carlos", "David",
	"Adrián", "Pablo", "Sergio", "Álvaro", "Diego",
	"Iván", "Marcos", "Rubén", "Hugo", "Mario",
	"Raúl", "Jorge", "Óscar", "Fernando", "Miguel",
	"Antonio", "Manuel", "José", "Francisco", "Juan",
	"Luis", "Pedro", "Ángel", "Gonzalo", "Emilio",
	"Rafael", "Ignacio", "Vicente", "Enrique", "Alberto",
	"Gabriel", "Nicolás", "Samuel", "Andrés", "Roberto"
]

# Genera "Nombre Apellido" combinando NOMBRES_PILA + NOMBRES_JUGADORES.
# Sustituye a los sitios que antes sacaban solo un apellido suelto
# (generar_mercado() y generar_mercado_premium()).
func _nombre_aleatorio() -> String:
	var pila: String     = NOMBRES_PILA[randi_range(0, NOMBRES_PILA.size() - 1)]
	var apellido: String = NOMBRES_JUGADORES[randi_range(0, NOMBRES_JUGADORES.size() - 1)]
	return "%s %s" % [pila, apellido]

# ─────────────────────────────────────────
#  REBALANCE ECONÓMICO — penalización por infrainversión en Estadio
#  (Bloque post-v0.6.0, Bloque 1)
# ─────────────────────────────────────────
# Curva de referencia: producción "esperada" si se invierte en Estadio a
# un ritmo razonable según la división actual. Punto de partida a
# calibrar jugando, no es un número cerrado.
const REFERENCIA_PRODUCCION_BASE: float      = 5.0
const REFERENCIA_PRODUCCION_EXPONENTE: float = 1.20
const TOPE_PENALIZACION_MERCADO: float       = 3.0

# Peso de la producción actual en la recompensa de partido (Opción B).
const PESO_PRODUCCION_PARTIDO: float = 5.0

# Techo de sobre-inversión (rebalance post-v0.7.1): limita la producción
# usada para calcular la recompensa de partido a un múltiplo de la
# referencia esperada para tu división actual, para que invertir muy por
# encima de lo razonable en Estadio no dispare las recompensas de
# partido sin límite. Mismo múltiplo (3x) que el tope de penalización
# del Mercado, por simetría. NO afecta a fichas_por_segundo real ni a la
# producción idle pasiva — solo al bonus que se suma al jugar un partido
# (Liga y Copa).
const TECHO_MULTIPLICADOR_PRODUCCION_PARTIDO: float = 3.0

func _produccion_efectiva_partido() -> float:
	var techo: float = _produccion_referencia(nivel_division) * TECHO_MULTIPLICADOR_PRODUCCION_PARTIDO
	return min(fichas_por_segundo, techo)

func _produccion_referencia(nivel_div: int) -> float:
	return REFERENCIA_PRODUCCION_BASE * pow(REFERENCIA_PRODUCCION_EXPONENTE, nivel_div - 1)

# Cuanto más floja sea tu fichas_por_segundo respecto a la referencia de
# tu división actual, más caro sale el Mercado (hasta 3x). Si igualas o
# superas la referencia, no hay penalización (multiplicador = 1.0) ni
# tampoco descuento por invertir de más.
func _calcular_multiplicador_infrainversion() -> float:
	var referencia: float = _produccion_referencia(nivel_division)
	var ratio: float       = clamp(fichas_por_segundo / referencia, 0.0, 1.0)
	return lerp(TOPE_PENALIZACION_MERCADO, 1.0, ratio)

# ─────────────────────────────────────────
#  VÍDEOS RECOMPENSADOS (Bloque 3 — backend)
# ─────────────────────────────────────────
# Sistema A: cooldown + máximo diario (controla CUÁNDO se puede pulsar el botón)
var ultimo_video_timestamp: float  = 0.0
var videos_vistos_hoy: int         = 0
var fecha_ultimo_video_dia: String = ""

const VIDEO_COOLDOWN_SEGUNDOS: int = 2 * 60   # 2 minutos entre vídeo y vídeo (valor de trabajo: revisar con las pruebas cerradas)
const VIDEOS_MAXIMOS_DIA: int      = 15       # tope diario de seguridad (AdMob + economía; valor de trabajo: revisar con las pruebas cerradas)
const VIDEO_RECOMPENSA_MINUTOS: float = 15.0  # cada vídeo da 15 min de producción actual

# Vídeo ESPECIAL: dentro de cada ciclo de VIDEOS_POR_CICLO_ESPECIAL vídeos,
# el último da más. Usa el mismo botón, el mismo cooldown y cuenta para el
# tope diario. El contador NO se reinicia con el día ni con el Prestigio:
# solo vuelve a 0 al ver el especial.
const VIDEOS_POR_CICLO_ESPECIAL: int          = 5
const VIDEO_ESPECIAL_RECOMPENSA_MINUTOS: float = 45.0
var videos_ciclo_especial: int = 0   # vídeos vistos en el ciclo actual (0 a 4)

# Doblar las ganancias offline (popup de bienvenida). Solo se ofrece si lo
# ganado fuera equivale a, al menos, estos minutos de producción. No cuenta
# para el tope diario ni para el cooldown: ya tiene su límite natural (una
# vez por apertura, con el tope offline de 8 h).
const OFFLINE_DOBLE_MINUTOS_MINIMOS: float = 15.0

# ─────────────────────────────────────────
#  BOOST ×2 DE PRODUCCIÓN (Fase 5)
# ─────────────────────────────────────────
# Solo duplica la producción PASIVA (se aplica en _on_idle_tick), no
# fichas_por_segundo: así vídeos, partidos, logros, offline y precios del
# Mercado no cambian. El boost corre en TIEMPO REAL: con el juego abierto
# se descuenta en cada tick y, al volver tras cerrarlo, se resta el tiempo
# que estuvo cerrado y las ganancias offline reciben el extra ×2 durante los
# segundos de boost que quedaban (ver cargar()). Adelantar la hora del móvil
# solo gasta el boost antes; atrasarla no lo alarga (se ignora el tiempo
# negativo).
const BOOST_COSTE_TOKENS: int      = 2
const BOOST_DURACION_SEGUNDOS: int = 3600
const BOOST_MULTIPLICADOR: float   = 2.0
var boost_segundos_restantes: int  = 0

# ─────────────────────────────────────────
#  RELLENO DE FICHAS CON TOKENS (Bloque 1, tarea 3)
# ─────────────────────────────────────────
# Si te faltan fichas para mejorar un edificio, los tokens completan lo que
# falta. Precio proporcional a lo que produces: cada token "vale" estos
# minutos de producción BASE (sin el boost, para que el boost no abarate el
# relleno). 30 min por token = el mismo ritmo que el Boost ×2 (2 tokens por 1 h
# de producción extra). Calibrado con el registro CSV el 25 oct 2026
# (Bloque 1, tarea A): se queda en 30.
const MINUTOS_POR_TOKEN: float = 30.0

# ─────────────────────────────────────────
#  LOTES DE LA TIENDA — diseño cerrado en el Bloque 1, tarea B
# ─────────────────────────────────────────
# De momento solo los lee el Manual (Main.gd). La tienda y la capa de compras
# llegan en la Fase 5 y tendrán que leer ESTAS mismas constantes.
# Lote gratis de bienvenida y pack de inicio: cifra fija, una sola vez por partida.
const LOTE_GRATIS_FICHAS: float     = 5000.0
const PACK_INICIO_FICHAS: float     = 1000000.0
const PACK_INICIO_TOKENS: int       = 3
const PACK_INICIO_DURACION_DIAS: int = 4   # el pack está disponible desde la primera apertura y desaparece pasados estos días
# Lotes normales: se miden en horas de producción BASE (sin boost). La tienda
# NO enseña horas: calcula las fichas al entrar y las muestra redondeadas.
# El lote pequeño no lleva tokens (los tokens son solo un extra).
const LOTE_PEQUENO_HORAS: int  = 5
const LOTE_MEDIANO_HORAS: int  = 15
const LOTE_MEDIANO_TOKENS: int = 2
const LOTE_GRANDE_HORAS: int   = 40
const LOTE_GRANDE_TOKENS: int  = 6

# ─────────────────────────────────────────
#  TIENDA — estado, productos y ofertas (Fase 5, tarea B)
# ─────────────────────────────────────────
# Ids de producto: son los MISMOS que usa Compras.gd (capa de compras) y los
# que se darán de alta en Google Play Console.
#   lote_pequeno · lote_mediano · lote_grande · pack_inicio
#   oferta_presentacion · oferta_ascenso · oferta_prestigio · oferta_hito
# El lote gratis de bienvenida NO es un producto (no se paga), se reclama
# con reclamar_lote_gratis().

# Estado que se guarda (ver guardar() y cargar()).
# fecha_primera_apertura: -1.0 = "todavía no se ha fijado". Se fija en
# _ready() si la partida es nueva (o si el save no trae este campo).
var fecha_primera_apertura: float = -1.0
var lote_gratis_reclamado: bool   = false
var pack_inicio_comprado: bool    = false
var oferta_id: String             = ""    # "" = no hay oferta activa
var oferta_fin_timestamp: float   = 0.0
var oferta_compras_restantes: int = 0
var oferta_ultima_fin: float      = 0.0   # cuándo terminó la última (para el descanso)
var ofertas_usadas: Dictionary    = {}    # claves ya disparadas (cada una solo una vez)
var oferta_ascenso_max_division: int = 0  # división más alta que ya disparó oferta de ascenso
# Patrocinadores (ver más abajo): solo hay UNO activo a la vez. Se guarda cuál
# fue el último cobrado y cuándo; "tiempo_max_visto" es el momento más tardío
# visto en el reloj del móvil (para que atrasar la hora no permita cobrar dos
# veces).
var patrocinio_activo_id: String       = ""    # "" = ninguno
var patrocinio_activo_inicio: float    = 0.0   # momento (unix) en que se cobró
var patrocinio_tiempo_max_visto: float = 0.0

# La oferta de presentación sale pasado este tiempo desde la primera apertura,
# para que al empezar el jugador vea primero el regalo y el pack, sin agobios.
const OFERTA_PRESENTACION_ESPERA_HORAS: int = 12

# Ofertas: tamaño en horas de producción BASE (igual que los lotes) con un
# extra sobre el lote de referencia. Valores de trabajo, fáciles de tocar.
const OFERTA_BONUS_PRESENTACION: float = 0.5    # +50 % sobre el lote mediano
const OFERTA_BONUS_EVENTO: float       = 0.25   # +25 % sobre su lote de referencia
const OFERTA_DESCANSO_DIAS: int        = 3      # entre el fin de una oferta y la siguiente
const OFERTAS: Dictionary = {
	# presentación: 48 h o 3 compras · las de evento: 24 h y 1 compra
	"oferta_presentacion": {"horas": LOTE_MEDIANO_HORAS * (1.0 + OFERTA_BONUS_PRESENTACION), "tokens": LOTE_MEDIANO_TOKENS, "duracion_horas": 48, "compras": 3},
	"oferta_ascenso":      {"horas": LOTE_MEDIANO_HORAS * (1.0 + OFERTA_BONUS_EVENTO),       "tokens": LOTE_MEDIANO_TOKENS, "duracion_horas": 24, "compras": 1},
	"oferta_prestigio":    {"horas": LOTE_GRANDE_HORAS  * (1.0 + OFERTA_BONUS_EVENTO),       "tokens": LOTE_GRANDE_TOKENS,  "duracion_horas": 24, "compras": 1},
	"oferta_hito":         {"horas": LOTE_PEQUENO_HORAS * (1.0 + OFERTA_BONUS_EVENTO),       "tokens": 0,                   "duracion_horas": 24, "compras": 1},
}

# Redondea al más cercano dejando 3 cifras significativas: 3612 -> 3610,
# 1428300 -> 1430000. La tienda enseña esta cifra y se ingresa esta misma.
static func redondear_3_cifras(valor: float) -> float:
	if valor <= 0.0:
		return 0.0
	var exponente: float = floor(log(valor) / log(10.0))
	var factor: float = pow(10.0, exponente - 2.0)
	return roundf(valor / factor) * factor

# Fichas de un lote de "horas" horas de producción base (sin boost), con tu
# producción de AHORA. La pestaña lo llama al entrar.
func fichas_de_lote(horas: float) -> float:
	return redondear_3_cifras(fichas_por_segundo * 3600.0 * horas)

# Qué da un producto ahora mismo: {"fichas": float, "tokens": int}.
# Vacío si el id no existe.
func datos_producto(id: String) -> Dictionary:
	match id:
		"lote_pequeno":
			return {"fichas": fichas_de_lote(LOTE_PEQUENO_HORAS), "tokens": 0}
		"lote_mediano":
			return {"fichas": fichas_de_lote(LOTE_MEDIANO_HORAS), "tokens": LOTE_MEDIANO_TOKENS}
		"lote_grande":
			return {"fichas": fichas_de_lote(LOTE_GRANDE_HORAS), "tokens": LOTE_GRANDE_TOKENS}
		"pack_inicio":
			return {"fichas": PACK_INICIO_FICHAS, "tokens": PACK_INICIO_TOKENS}
	if OFERTAS.has(id):
		var o: Dictionary = OFERTAS[id]
		return {"fichas": fichas_de_lote(o["horas"]), "tokens": o["tokens"]}
	return {}

# ── Lote gratis de bienvenida y pack de inicio ──
func lote_gratis_disponible() -> bool:
	return not lote_gratis_reclamado

func reclamar_lote_gratis() -> Dictionary:
	if lote_gratis_reclamado:
		return {"exito": false}
	lote_gratis_reclamado = true
	añadir_fichas(LOTE_GRATIS_FICHAS)
	emit_signal("tienda_actualizada")
	guardar()
	return {"exito": true, "fichas": LOTE_GRATIS_FICHAS, "tokens": 0}


# ─────────────────────────────────────────
#  PATROCINADORES (Fase 5, punto 4)
# ─────────────────────────────────────────
# Cuatro patrocinadores gratis, pero SOLO UNO ACTIVO a la vez: al cobrar uno
# se recibe su pago en ese momento y los otros tres quedan bloqueados hasta
# que termina el plazo del que cobraste. Cuando termina se puede cobrar
# cualquiera (también otro distinto). Pagan en horas de producción como los
# lotes (fichas_de_lote), así escalan con tu progreso. Las horas son un
# punto de partida pendiente de medir: cobrando siempre el mismo salen entre
# 6 y 7,5 h de producción al mes (el lote pequeño de pago son 5 h). Los
# tokens son la moneda de pago: solo el mensual da 1.
const PATROCINADORES: Array = [
	{"id": "diario",    "dias": 1,  "horas": 0.25, "tokens": 0},
	{"id": "semanal",   "dias": 7,  "horas": 1.5,  "tokens": 0},
	{"id": "quincenal", "dias": 14, "horas": 3.0,  "tokens": 0},
	{"id": "mensual",   "dias": 30, "horas": 6.0,  "tokens": 1},
]

# Datos de un patrocinador (Dictionary vacío si el id no existe).
func _datos_patrocinador(id: String) -> Dictionary:
	for p in PATROCINADORES:
		if p["id"] == id:
			return p
	return {}

# Qué da ahora mismo: {"fichas": float, "tokens": int}. Vacío si el id no existe.
func datos_patrocinio(id: String) -> Dictionary:
	var p: Dictionary = _datos_patrocinador(id)
	if p.is_empty():
		return {}
	return {"fichas": fichas_de_lote(float(p["horas"])), "tokens": int(p["tokens"])}

# Duración de su plazo en segundos (0 si el id no existe).
func plazo_patrocinio_segundos(id: String) -> int:
	var p: Dictionary = _datos_patrocinador(id)
	return 0 if p.is_empty() else int(p["dias"]) * 86400

# "Ahora" para los patrocinadores: nunca va hacia atrás. Si alguien atrasa el
# reloj del móvil, aquí sigue valiendo el momento más tardío que se vio, y los
# plazos no se reinician. (Adelantar el reloj no se puede impedir sin
# servidor; si se vuelve a poner bien, el plazo queda congelado hasta que la
# hora real alcance ese momento, así que no sale a cuenta.)
func _ahora_patrocinio() -> float:
	var ahora: float = Time.get_unix_time_from_system()
	if ahora > patrocinio_tiempo_max_visto:
		patrocinio_tiempo_max_visto = ahora
	return patrocinio_tiempo_max_visto

# Segundos que le quedan al patrocinador activo (0 = no hay ninguno activo).
func segundos_restantes_patrocinio() -> int:
	if patrocinio_activo_id == "":
		return 0
	var plazo: float = float(plazo_patrocinio_segundos(patrocinio_activo_id))
	return maxi(0, int(ceil(plazo - (_ahora_patrocinio() - patrocinio_activo_inicio))))

# Id del patrocinador activo ("" si no hay ninguno o ya terminó su plazo).
func patrocinio_activo() -> String:
	return patrocinio_activo_id if segundos_restantes_patrocinio() > 0 else ""

# Se puede cobrar si el id existe y no hay ningún patrocinador activo.
func patrocinio_disponible(id: String) -> bool:
	return not _datos_patrocinador(id).is_empty() and patrocinio_activo() == ""

# Cobra (y activa) un patrocinador. Mismo formato de respuesta que
# reclamar_lote_gratis(), para que la tienda use el mismo popup de "¡Recibido!".
func reclamar_patrocinio(id: String) -> Dictionary:
	if not patrocinio_disponible(id):
		return {"exito": false}
	var datos: Dictionary = datos_patrocinio(id)
	patrocinio_activo_id = id
	patrocinio_activo_inicio = _ahora_patrocinio()
	añadir_fichas(float(datos["fichas"]))
	var tokens_dados: int = int(datos["tokens"])
	if tokens_dados > 0:
		tokens += tokens_dados
		emit_signal("tokens_actualizados", tokens)
	emit_signal("tienda_actualizada")
	guardar()
	return {"exito": true, "fichas": float(datos["fichas"]), "tokens": tokens_dados}

# El pack de inicio se puede comprar desde la primera apertura y desaparece
# pasados PACK_INICIO_DURACION_DIAS días (o al comprarlo).
# Segundos que le quedan antes de desaparecer (0 = ya desapareció).
func segundos_restantes_pack() -> int:
	var duracion: float = PACK_INICIO_DURACION_DIAS * 86400.0
	var transcurrido: float = Time.get_unix_time_from_system() - fecha_primera_apertura
	return maxi(0, int(ceil(duracion - transcurrido)))

# Se ve (y se puede comprar) mientras no se haya comprado y no haya caducado.
func pack_inicio_disponible() -> bool:
	return not pack_inicio_comprado and segundos_restantes_pack() > 0

# ¿Ha pasado ya la espera de la oferta de presentación?
func _presentacion_lista() -> bool:
	var espera: float = OFERTA_PRESENTACION_ESPERA_HORAS * 3600.0
	return Time.get_unix_time_from_system() - fecha_primera_apertura >= espera

# ── Ofertas ──
# Datos de la oferta activa para pintarla: {} si no hay ninguna, o
# {"id", "segundos_restantes", "compras_restantes"}.
func oferta_activa() -> Dictionary:
	actualizar_ofertas()
	if oferta_id == "":
		return {}
	var restantes: int = maxi(0, int(ceil(oferta_fin_timestamp - Time.get_unix_time_from_system())))
	return {"id": oferta_id, "segundos_restantes": restantes, "compras_restantes": oferta_compras_restantes}

# Caduca la oferta si ya pasó su hora y, si toca, lanza la de presentación
# (pasadas OFERTA_PRESENTACION_ESPERA_HORAS desde la primera apertura). Se
# llama al arrancar y cada vez que se entra en la Tienda.
func actualizar_ofertas() -> void:
	if oferta_id != "" and Time.get_unix_time_from_system() >= oferta_fin_timestamp:
		_cerrar_oferta(oferta_fin_timestamp)
	if oferta_id == "" and not ofertas_usadas.has("oferta_presentacion") and _presentacion_lista():
		_activar_oferta("oferta_presentacion", "oferta_presentacion")

# Cierra la oferta actual; "momento" es cuándo terminó (empieza el descanso).
func _cerrar_oferta(momento: float) -> void:
	oferta_id                = ""
	oferta_compras_restantes = 0
	oferta_ultima_fin        = momento
	emit_signal("tienda_actualizada")

func _activar_oferta(id: String, clave_usada: String) -> void:
	var o: Dictionary = OFERTAS[id]
	oferta_id                = id
	oferta_fin_timestamp     = Time.get_unix_time_from_system() + o["duracion_horas"] * 3600.0
	oferta_compras_restantes = o["compras"]
	ofertas_usadas[clave_usada] = true
	emit_signal("tienda_actualizada")

# Oferta por evento: solo sale si no hay otra activa, ha pasado el descanso,
# la de presentación ya salió y esta clave no se había usado. Si no se cumple
# algo, el evento se pierde (no se guarda en cola).
func _intentar_oferta_evento(id: String, clave_usada: String) -> bool:
	actualizar_ofertas()
	if oferta_id != "" or ofertas_usadas.has(clave_usada):
		return false
	if not ofertas_usadas.has("oferta_presentacion"):
		return false
	if Time.get_unix_time_from_system() < oferta_ultima_fin + OFERTA_DESCANSO_DIAS * 86400.0:
		return false
	_activar_oferta(id, clave_usada)
	return true

func _on_temporada_para_ofertas(_posicion: int, _total: int, _fichas_bonus: float, _tokens_ganados: int, resultado: String) -> void:
	# "campeon" = has ascendido. Solo cuenta si llegas a una división más alta
	# que cualquiera que ya haya dado oferta (así no sale por subir y bajar).
	if resultado == "campeon" and nivel_division > oferta_ascenso_max_division:
		if _intentar_oferta_evento("oferta_ascenso", "oferta_ascenso:%d" % nivel_division):
			oferta_ascenso_max_division = nivel_division

func _on_prestigio_para_ofertas(nuevo_nivel: int) -> void:
	if nuevo_nivel == 1:
		_intentar_oferta_evento("oferta_prestigio", "oferta_prestigio")

# Una oferta de hito por edificio como máximo (la primera vez que alcanza hito).
func _on_hito_para_ofertas(edificio: String, _nivel: int, _tokens: int) -> void:
	_intentar_oferta_evento("oferta_hito", "oferta_hito:%s" % edificio)

# ── Compra y entrega ──
# ¿Se puede comprar este producto ahora mismo? (Compras.gd lo comprueba
# antes de cobrar nada.)
func producto_disponible(id: String) -> bool:
	match id:
		"lote_pequeno", "lote_mediano", "lote_grande":
			return true
		"pack_inicio":
			return pack_inicio_disponible()
	if OFERTAS.has(id):
		actualizar_ofertas()
		return oferta_id == id and oferta_compras_restantes > 0
	return false

# Entrega un producto YA PAGADO. Devuelve {"exito": bool, "fichas": float,
# "tokens": int}. Solo la llama Compras.gd.
func conceder_producto(id: String) -> Dictionary:
	if not producto_disponible(id):
		return {"exito": false}
	var datos: Dictionary = datos_producto(id)
	var fichas_dadas: float = datos["fichas"]
	var tokens_dados: int   = datos["tokens"]

	añadir_fichas(fichas_dadas)
	if tokens_dados > 0:
		tokens += tokens_dados
		emit_signal("tokens_actualizados", tokens)

	if id == "pack_inicio":
		pack_inicio_comprado = true
	elif OFERTAS.has(id):
		oferta_compras_restantes -= 1
		if oferta_compras_restantes <= 0:
			_cerrar_oferta(Time.get_unix_time_from_system())

	emit_signal("tienda_actualizada")
	guardar()
	return {"exito": true, "fichas": fichas_dadas, "tokens": tokens_dados}

# ─────────────────────────────────────────
#  LOGROS (Bloque 4) — contadores y tablas
# ─────────────────────────────────────────
# Contador de fichajes de por vida. No existía antes: fichar_jugador() y
# fichar_jugador_premium() no llevaban la cuenta de cuántos jugadores se
# habían comprado en total, así que lo añadimos aquí.
var jugadores_fichados_total: int = 0

# Contadores de por vida por rareza (Bloque 4.75) — ver nota de diseño
# junto a fichar_jugador_premium() sobre por qué son contadores y no un
# roster completo.
var jugadores_normal_fichados_total: int    = 0
var jugadores_destacado_fichados_total: int = 0
var jugadores_estrella_fichados_total: int  = 0

# Login diario
var fecha_ultimo_login: String = ""
var racha_login_actual: int    = 0
var racha_login_maxima: int    = 0

# Todas las tablas de logros usan el mismo formato: "cantidad" = objetivo,
# "fichas" = premio fijo, "horas" = premio escalado a horas de producción
# actual (solo Estadio lo usa), "tokens" = premio en tokens.
#
# Criterio de diseño (Bloque Logros revisado): una tabla puede dar fichas
# O tokens en la mayoría de sus hitos, pero solo UN hito "de celebración"
# por tabla puede dar los dos a la vez — así el doble premio se siente
# especial en vez de la norma. Se marca con un comentario "celebración"
# en el hito que lo lleva.
const HITOS_ASCENSOS: Array = [
	{"cantidad": 1,   "fichas": 200.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 5,   "fichas": 500.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 10,  "fichas": 0.0,   "horas": 0.0, "tokens": 1},
	{"cantidad": 15,  "fichas": 0.0,   "horas": 0.0, "tokens": 2},
	{"cantidad": 20,  "fichas": 0.0,   "horas": 0.0, "tokens": 3},   # pirámide completa (Provincial III -> Primera I)
	{"cantidad": 40,  "fichas": 0.0,   "horas": 0.0, "tokens": 5},   # 2 ciclos completos de prestigio
	{"cantidad": 75,  "fichas": 0.0,   "horas": 0.0, "tokens": 8},
	{"cantidad": 150, "fichas": 0.0,   "horas": 0.0, "tokens": 14},
	{"cantidad": 300, "fichas": 15000.0, "horas": 0.0, "tokens": 22},  # celebración: 15 ciclos completos de prestigio; tope anclado al techo de Academia (25)
]
# Bloque Logros revisado — categoría "secundaria" (rutina de juego, no
# requiere skill especial): da fichas en casi todos los hitos, y tokens
# solo en los últimos dos, en cantidades modestas. Distinto del criterio
# de las categorías "importantes" (Ascensos, Trofeos, Rachas), que sí
# escalan en tokens desde antes por representar progreso más difícil.
const HITOS_FICHAJES: Array = [
	{"cantidad": 5,   "fichas": 200.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 20,  "fichas": 800.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 50,  "fichas": 2700.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 100, "fichas": 4800.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 250, "fichas": 0.0,    "horas": 0.0, "tokens": 3},
	{"cantidad": 500, "fichas": 0.0,    "horas": 0.0, "tokens": 6},
]
# Ojeador de Estrellas (Bloque Logros revisado) — cuántos jugadores de
# rareza "Estrella" (5% de probabilidad en el Mercado Premium) se han
# fichado en total. Usa jugadores_estrella_fichados_total, que ya existía
# y ya se actualizaba en fichar_jugador_premium(); solo faltaba un logro
# que lo consultara. Categoría "secundaria" (ver criterio arriba).
const HITOS_OJEADOR_ESTRELLAS: Array = [
	{"cantidad": 1,  "fichas": 200.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 3,  "fichas": 600.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 5,  "fichas": 1800.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 10, "fichas": 0.0,   "horas": 0.0, "tokens": 1},
	{"cantidad": 20, "fichas": 0.0,   "horas": 0.0, "tokens": 3},
]
# Categoría "secundaria" (ver criterio arriba).
const HITOS_PARTIDOS: Array = [
	{"cantidad": 10,   "fichas": 100.0,   "horas": 0.0, "tokens": 0},
	{"cantidad": 50,   "fichas": 600.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 200,  "fichas": 2100.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 500,  "fichas": 4500.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 1000, "fichas": 0.0,    "horas": 0.0, "tokens": 3},
	{"cantidad": 2500, "fichas": 0.0,    "horas": 0.0, "tokens": 8},
]
# Racha sin perder (victorias y empates seguidos) — tabla ampliada del
# Bloque 4.5 (antes era 3/5/10). Desde el 21-oct-2026 el empate NO corta la
# racha (solo la derrota), y la racha no se reinicia ni al cambiar de
# temporada ni al prestigiar: antes se reiniciaba cada temporada (5-19
# partidos de liga), así que los hitos de 20, 50 y 100 eran imposibles.
# Con empates, la probabilidad de no perder por partido va del 65% (mismo
# overall que el rival) al 100% (35 puntos o más de ventaja), así que el 50
# y el 100 exigen un equipo claramente dominante. El hito de celebración
# (doble premio) sigue en el 50. Categoría "importante": escala en tokens
# desde antes que las secundarias.
const HITOS_RACHA_VICTORIAS: Array = [
	{"cantidad": 5,   "fichas": 200.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 10,  "fichas": 400.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 20,  "fichas": 0.0,   "horas": 0.0, "tokens": 3},
	{"cantidad": 50,  "fichas": 1500.0, "horas": 0.0, "tokens": 10},  # celebración: racha realmente improbable
	{"cantidad": 100, "fichas": 0.0,   "horas": 0.0, "tokens": 15},
]
# Categoría "secundaria" (ver criterio junto a HITOS_FICHAJES).
const HITOS_LOGIN: Array = [
	{"cantidad": 3,   "fichas": 100.0,   "horas": 0.0, "tokens": 0},
	{"cantidad": 7,   "fichas": 300.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 14,  "fichas": 600.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 30,  "fichas": 1800.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 60,  "fichas": 3000.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 100, "fichas": 0.0,    "horas": 0.0, "tokens": 3},
	{"cantidad": 365, "fichas": 0.0,    "horas": 0.0, "tokens": 10},
]
# Progreso de Estadio (Bloque Logros revisado) — fusión de las antiguas
# "Estadio" (nivel más alto de un edificio) y "Edificios al tope a la
# vez" en una sola métrica: la SUMA de los niveles de los 10 edificios
# (ver _suma_niveles_estadio()). Máximo posible: 30+30 (Gradas Norte/Sur)
# + 50×8 (el resto) = 460. Da sensación de progreso desde el primer
# nivel subido, no solo al llegar a un edificio concreto al tope.
# Categoría "secundaria" (ver criterio junto a HITOS_FICHAJES).
const HITOS_ESTADIO_PROGRESO: Array = [
	{"cantidad": 50,  "fichas": 200.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 150, "fichas": 1000.0,  "horas": 0.0, "tokens": 0},
	{"cantidad": 300, "fichas": 3000.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 420, "fichas": 0.0,    "horas": 0.0, "tokens": 1},
	{"cantidad": 460, "fichas": 9000.0, "horas": 0.0, "tokens": 6},  # celebración: 100% del Estadio al tope
]
# Trofeos (Bloque 4.5) — cada campeonato (ascenso o campeón al tope de
# división) suma un trofeo. Con las 21 divisiones del Bloque 5, subir
# de Provincial III a Primera División I son 20 campeonatos. Con Prestigio
# repitiendo ciclos, trofeos sigue subiendo de por vida más allá de 20,
# de ahí los hitos nuevos de 30/50/100. Categoría "importante": escala
# en tokens desde antes que las secundarias, tope anclado al techo de
# Academia (25 tokens, ver ACADEMIA_TOKENS_BASE/MULT).
const HITOS_TROFEOS: Array = [
	{"cantidad": 1,   "fichas": 300.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 3,   "fichas": 500.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 5,   "fichas": 1050.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 10,  "fichas": 1500.0, "horas": 0.0, "tokens": 3},   # celebración: única recompensa doble de la tabla
	{"cantidad": 20,  "fichas": 0.0,   "horas": 0.0, "tokens": 5},
	{"cantidad": 30,  "fichas": 0.0,   "horas": 0.0, "tokens": 8},
	{"cantidad": 50,  "fichas": 0.0,   "horas": 0.0, "tokens": 13},
	{"cantidad": 100, "fichas": 0.0,   "horas": 0.0, "tokens": 21},
]
# Copa (Bloque post-v0.7.1, parte 5) — copas ganadas de por vida
# (copa_trofeos_totales). Categoría nueva, separada de los trofeos de Liga.
const HITOS_COPA_TROFEOS: Array = [
	{"cantidad": 1,  "fichas": 400.0, "horas": 0.0, "tokens": 0},
	{"cantidad": 3,  "fichas": 0.0,   "horas": 0.0, "tokens": 2},
	{"cantidad": 5,  "fichas": 0.0,   "horas": 0.0, "tokens": 4},
	{"cantidad": 10, "fichas": 0.0,   "horas": 0.0, "tokens": 8},
	{"cantidad": 20, "fichas": 0.0,   "horas": 0.0, "tokens": 15},
]
# Prestigio (Bloque post-v0.7.1, parte 5) — veces prestigiado
# (nivel_prestigio). El primer prestigio ya da 5 tokens por sí solo
# (TOKENS_POR_PRESTIGIO); este hito de "cantidad: 1" es un extra aparte,
# no un duplicado de esa recompensa.
const HITOS_PRESTIGIO: Array = [
	{"cantidad": 1,  "fichas": 0.0, "horas": 0.0, "tokens": 3},
	{"cantidad": 3,  "fichas": 0.0, "horas": 0.0, "tokens": 5},
	{"cantidad": 5,  "fichas": 0.0, "horas": 0.0, "tokens": 8},
	{"cantidad": 10, "fichas": 0.0, "horas": 0.0, "tokens": 15},
	{"cantidad": 20, "fichas": 0.0, "horas": 0.0, "tokens": 30},
]
# Ediciones de Copa ganadas SEGUIDAS (copa_racha_finales_maxima). Se
# rompe en cuanto se pierde una ronda cualquiera, no hace falta perder
# la final para que se resetee.
const HITOS_RACHA_COPA: Array = [
	{"cantidad": 2, "fichas": 0.0, "horas": 0.0, "tokens": 3},
	{"cantidad": 3, "fichas": 0.0, "horas": 0.0, "tokens": 6},
	{"cantidad": 5, "fichas": 0.0, "horas": 0.0, "tokens": 12},
	{"cantidad": 8, "fichas": 0.0, "horas": 0.0, "tokens": 24},
]

# Cada categoría lleva DOS arrays de booleanos en vez de uno:
# "disponibles"  -> ya se ha llegado al hito, pero el jugador aún no ha
#                   pulsado "Reclamar". Todavía no se le ha dado nada.
# "reclamados"   -> ya ha pulsado "Reclamar" y ya se le ha pagado.
# Antes del Bloque 4 (parte 2) solo existía "reclamados" y el premio se
# daba solo; ahora hace falta la acción del jugador.
var hitos_ascensos_disponibles: Array = [false, false, false, false, false, false, false, false, false]
var hitos_ascensos_reclamados: Array  = [false, false, false, false, false, false, false, false, false]

var hitos_fichajes_disponibles: Array = [false, false, false, false, false, false]
var hitos_fichajes_reclamados: Array  = [false, false, false, false, false, false]

var hitos_ojeador_estrellas_disponibles: Array = [false, false, false, false, false]
var hitos_ojeador_estrellas_reclamados: Array  = [false, false, false, false, false]

var hitos_partidos_disponibles: Array = [false, false, false, false, false, false]
var hitos_partidos_reclamados: Array  = [false, false, false, false, false, false]

var hitos_racha_disponibles: Array = [false, false, false, false, false]
var hitos_racha_reclamados: Array  = [false, false, false, false, false]

var hitos_login_disponibles: Array = [false, false, false, false, false, false, false]
var hitos_login_reclamados: Array  = [false, false, false, false, false, false, false]

var hitos_estadio_progreso_disponibles: Array = [false, false, false, false, false]
var hitos_estadio_progreso_reclamados: Array  = [false, false, false, false, false]

var hitos_trofeos_disponibles: Array = [false, false, false, false, false, false, false, false]
var hitos_trofeos_reclamados: Array  = [false, false, false, false, false, false, false, false]

# Bloque post-v0.7.1 (parte 5) — categorías nuevas: Copa y Prestigio
var hitos_copa_trofeos_disponibles: Array = [false, false, false, false, false]
var hitos_copa_trofeos_reclamados: Array  = [false, false, false, false, false]

var hitos_prestigio_disponibles: Array = [false, false, false, false, false]
var hitos_prestigio_reclamados: Array  = [false, false, false, false, false]

var hitos_racha_copa_disponibles: Array = [false, false, false, false]
var hitos_racha_copa_reclamados: Array  = [false, false, false, false]

# ─────────────────────────────────────────
#  SEÑALES
# ─────────────────────────────────────────
signal partido_jugado(resultado: Dictionary)
signal fichas_actualizadas(cantidad: float)
signal produccion_actualizada(fps: float)
signal estadio_mejorado(edificio: String, nivel: int)
signal offline_earnings_recibidas(fichas_ganadas: float, segundos: int)
signal mercado_actualizado
signal overall_actualizado(nuevo_overall: int)
signal tokens_actualizados(cantidad: int)
signal mercado_premium_actualizado
signal plantilla_actualizada
signal hito_edificio_alcanzado(edificio: String, nivel: int, tokens: int)
signal video_visto(fichas_ganadas: float)
signal boost_actualizado
signal idioma_cambiado(nuevo_idioma: String)

signal temporada_finalizada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int, resultado: String)
# Se dispara al pulsar "Nueva Temporada" (ver nueva_temporada()), aparte de
# temporada_finalizada (que se dispara justo ANTES, al terminar la jornada
# final de la temporada anterior). Permite que pestañas como Copa se
# refresquen solas en cuanto arranca la nueva temporada, sin tener que
# esperar a que se juegue el primer partido de Liga.
signal temporada_iniciada
signal prestigio_realizado(nuevo_nivel_prestigio: int)
# Fase 5 — Tienda: cambió algo que la pestaña Tienda tiene que repintar
# (oferta nueva o caducada, lote gratis reclamado, pack comprado...).
signal tienda_actualizada

# Señales del sistema de Club / Logros
signal club_nombre_actualizado(nuevo_nombre: String)
signal racha_login_actualizada(racha_actual: int, racha_maxima: int)
# Se dispara cuando un hito LLEGA a su objetivo pero todavía no se ha
# reclamado (la UI la usa para el aviso de "tienes recompensas esperando").
signal logro_disponible(categoria: String, indice: int, cantidad: int)
# Se dispara cuando el jugador PULSA "Reclamar" y se le paga el premio.
signal logro_alcanzado(categoria: String, cantidad: int, fichas_ganadas: float, tokens_ganados: int)

# ─────────────────────────────────────────
#  ARRANQUE
# ─────────────────────────────────────────
func _ready() -> void:
	cargar()
	# Partida nueva (no había save): la primera apertura es ahora.
	if fecha_primera_apertura < 0.0:
		fecha_primera_apertura = Time.get_unix_time_from_system()
	aplicar_idioma()
	if rivales.is_empty():
		_generar_rivales()
	if calendario_temporada.is_empty():
		_generar_calendario_temporada()
	recalcular_produccion()
	_iniciar_idle_timer()
	_verificar_rotacion_mercado()
	_verificar_rotacion_mercado_premium()
	_verificar_reset_diario_videos()
	registrar_login_diario()
	# Fase 5 — Tienda: disparadores de ofertas por evento y arranque de ofertas.
	temporada_finalizada.connect(_on_temporada_para_ofertas)
	prestigio_realizado.connect(_on_prestigio_para_ofertas)
	hito_edificio_alcanzado.connect(_on_hito_para_ofertas)
	actualizar_ofertas()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()
	# Android: al pasar a segundo plano se guarda YA. WM_CLOSE_REQUEST no está
	# garantizado cuando el sistema cierra la app (o la quitas de recientes), y
	# sin esto solo te salvaba el autosave de 30 s. Además deja tiempo_cierre
	# justo en el momento de irte, que es de donde parte el cálculo offline si
	# Android acaba matando el proceso.
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		guardar()
	# Racha de login: _ready() solo corre al ARRANCAR el proceso. Si el juego
	# se queda abierto o en segundo plano de un día a otro, ese día no se
	# contaba y la racha se rompía al siguiente arranque. Al volver a la app
	# (móvil) o recuperar el foco (PC) se vuelve a comprobar; si ya se contó
	# hoy, registrar_login_diario() sale sin hacer nada.
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		registrar_login_diario()
		acreditar_ausencia()


func recalcular_produccion() -> void:
	fichas_por_segundo = PRODUCCION_BASE
	# Gradas: ahora son 4 edificios independientes (Norte/Sur/Este/Oeste),
	# cada uno suma su nivel al mismo bonus por nivel que tenía la Gradas
	# única de antes. Este/Oeste llegan más alto (tope 50) que Norte/Sur
	# (tope 30), así que a la larga aportan más — el matiz "realista" que
	# queríamos sin tocar la fórmula de bonus.
	var nivel_gradas_total: int = gradas_norte_nivel + gradas_sur_nivel + gradas_este_nivel + gradas_oeste_nivel
	fichas_por_segundo += nivel_gradas_total * BONUS_GRADAS
	fichas_por_segundo += tienda_nivel      * BONUS_TIENDA
	fichas_por_segundo += cafeteria_nivel   * BONUS_CAFETERIA
	fichas_por_segundo += sala_prensa_nivel * BONUS_SALA_PRENSA
	if palco_vip_desbloqueado:
		fichas_por_segundo += palco_vip_nivel * BONUS_PALCO_VIP
	if academia_desbloqueada:
		fichas_por_segundo += academia_nivel  * BONUS_ACADEMIA

	# Entrenador: multiplicador aplicado AL FINAL, sobre el total ya
	# calculado con todos los edificios de arriba (no es un sumando más).
	if entrenador_desbloqueado:
		fichas_por_segundo *= (1.0 + entrenador_nivel * ENTRENADOR_BONUS_PRODUCCION_POR_NIVEL)

	# Prestigio: multiplicador permanente, se acumula con cada nivel de
	# prestigio y sobrevive al reset (por eso no se toca en prestigiar()).
	if nivel_prestigio > 0:
		fichas_por_segundo *= (1.0 + nivel_prestigio * PRESTIGIO_BONUS_PRODUCCION_POR_NIVEL)

	emit_signal("produccion_actualizada", fichas_por_segundo)


# ─────────────────────────────────────────
#  IDLE TIMER
# ─────────────────────────────────────────
func _iniciar_idle_timer() -> void:
	var timer := Timer.new()
	timer.name      = "IdleTimer"
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_idle_tick)
	add_child(timer)

	var autosave_timer := Timer.new()
	autosave_timer.name      = "AutosaveTimer"
	autosave_timer.wait_time = 30.0
	autosave_timer.autostart = true
	autosave_timer.timeout.connect(guardar)
	add_child(autosave_timer)


# Momento (unix) del último tick de producción. Sirve para detectar que el
# juego ha estado congelado en segundo plano (ver acreditar_ausencia()).
var _ultimo_tick_unix: float = 0.0

# Una ausencia menor que esto se considera normal (mismo umbral que cargar()).
const UMBRAL_AUSENCIA_SEGUNDOS: int = 60


# Si el móvil deja la app en segundo plano SIN matarla, el Timer de 1 s se
# detiene y, al volver, esas horas se perdían: cargar() solo se ejecuta al
# arrancar el proceso. Aquí se acreditan con la MISMA regla que cargar()
# (producción actual, tope de 8 h, boost solo durante los segundos que le
# quedaban). Si el proceso hubiera seguido corriendo, el último tick sería
# reciente, la diferencia pequeña y no se acredita nada (no hay doble cobro).
func acreditar_ausencia() -> void:
	if _ultimo_tick_unix <= 0.0:
		return
	var ahora: float = Time.get_unix_time_from_system()
	var segundos_reales: int = maxi(0, int(ahora - _ultimo_tick_unix))
	if segundos_reales <= UMBRAL_AUSENCIA_SEGUNDOS:
		return
	const MAX_OFFLINE_SEGUNDOS: int = 8 * 3600  # igual que en cargar()
	var segundos_offline: int = mini(segundos_reales, MAX_OFFLINE_SEGUNDOS)
	recalcular_produccion()
	var fichas_offline: float = fichas_por_segundo * segundos_offline
	if boost_segundos_restantes > 0:
		var segundos_con_boost: int = mini(boost_segundos_restantes, segundos_offline)
		fichas_offline += fichas_por_segundo * segundos_con_boost * (BOOST_MULTIPLICADOR - 1.0)
	_ultimo_tick_unix = ahora
	añadir_fichas(fichas_offline)
	offline_fichas_pendientes   = fichas_offline
	offline_segundos_pendientes = segundos_offline
	# El boost gasta el tiempo real que el juego estuvo parado.
	if boost_segundos_restantes > 0:
		boost_segundos_restantes = maxi(0, boost_segundos_restantes - segundos_reales)
		emit_signal("boost_actualizado")
	_procesar_tiempos()
	guardar()
	emit_signal("offline_earnings_recibidas", fichas_offline, segundos_offline)


func _on_idle_tick() -> void:
	_ultimo_tick_unix = Time.get_unix_time_from_system()
	var multiplicador: float = 1.0
	if boost_segundos_restantes > 0:
		multiplicador = BOOST_MULTIPLICADOR
		boost_segundos_restantes -= 1
		if boost_segundos_restantes == 0:
			emit_signal("boost_actualizado")
	añadir_fichas(fichas_por_segundo * multiplicador)
	_procesar_tiempos()


# ─────────────────────────────────────────
#  ECONOMÍA
# ─────────────────────────────────────────
func añadir_fichas(cantidad: float) -> void:
	fichas += cantidad
	emit_signal("fichas_actualizadas", fichas)


func gastar_fichas(cantidad: float) -> bool:
	if fichas >= cantidad:
		fichas -= cantidad
		emit_signal("fichas_actualizadas", fichas)
		return true
	return false


# ─────────────────────────────────────────
#  CLUB — IDENTIDAD (nombre)
# ─────────────────────────────────────────
# El primer cambio de nombre es gratis (nombre_cambiado_gratis empieza en
# false). A partir del segundo, cuesta 1 token.
func cambiar_nombre_club(nuevo_nombre: String) -> bool:
	nuevo_nombre = nuevo_nombre.strip_edges()
	if nuevo_nombre == "":
		return false

	if not nombre_cambiado_gratis:
		nombre_cambiado_gratis = true
	else:
		if tokens < COSTE_TOKEN_CAMBIO_NOMBRE:
			return false
		tokens -= COSTE_TOKEN_CAMBIO_NOMBRE
		emit_signal("tokens_actualizados", tokens)

	club_nombre = nuevo_nombre
	emit_signal("club_nombre_actualizado", club_nombre)
	guardar()
	return true


# Nombre del club tal y como se debe MOSTRAR. Si el jugador nunca lo ha
# renombrado (nombre_cambiado_gratis sigue en false), se muestra el "Tu Club"
# traducido al idioma actual; el valor guardado ("Tu Club") no se toca, así
# que los saves existentes siguen valiendo. En cuanto cambia el nombre una
# vez, ese flag pasa a true y se muestra el nombre que puso.
func nombre_club_mostrado() -> String:
	if nombre_cambiado_gratis:
		return club_nombre
	return tr("CLUB_NOMBRE_POR_DEFECTO")

# ─────────────────────────────────────────
#  LOGIN DIARIO
# ─────────────────────────────────────────
# Se llama una vez al arrancar el juego. Si es el primer login del día,
# actualiza la racha (sube si ayer también entró, se resetea a 1 si no).
func registrar_login_diario() -> void:
	var hoy: String = _obtener_fecha_hoy()
	if fecha_ultimo_login == hoy:
		return  # ya se ha contado hoy, no hacer nada más

	if fecha_ultimo_login == _obtener_fecha_ayer():
		racha_login_actual += 1
	else:
		racha_login_actual = 1

	fecha_ultimo_login = hoy
	racha_login_maxima  = max(racha_login_maxima, racha_login_actual)
	emit_signal("racha_login_actualizada", racha_login_actual, racha_login_maxima)
	_comprobar_logros_login()
	guardar()


# "Ayer" se calcula a partir de la fecha LOCAL de hoy (la misma que usa
# _obtener_fecha_hoy()), no del reloj UTC: si no, entre las 00:00 y las
# 01:00/02:00 (hora de España) "hoy" y "ayer" salían de husos distintos y la
# racha se reiniciaba a 1. Se parte del mediodía para que un cambio de hora
# (día de 23 o 25 horas) no pueda saltarse ni repetir un día.
func _obtener_fecha_ayer() -> String:
	var h: Dictionary = Time.get_datetime_dict_from_system()
	var mediodia: int = Time.get_unix_time_from_datetime_dict({
		"year": h.year, "month": h.month, "day": h.day,
		"hour": 12, "minute": 0, "second": 0
	})
	var dt: Dictionary = Time.get_datetime_dict_from_unix_time(mediodia - 86400)
	return "%04d-%02d-%02d" % [dt.year, dt.month, dt.day]


# ─────────────────────────────────────────
#  ESTADIO — costes y mejoras
# ─────────────────────────────────────────
func _coste_exponencial(base: int, nivel: int) -> int:
	if nivel <= NIVEL_TRAMO_COSTE:
		return int(base * pow(MULTIPLICADOR_COSTE_TRAMO1, nivel - 1))
	var coste_fin_tramo1: float = base * pow(MULTIPLICADOR_COSTE_TRAMO1, NIVEL_TRAMO_COSTE - 1)
	var niveles_en_tramo2: int  = nivel - NIVEL_TRAMO_COSTE
	return int(coste_fin_tramo1 * pow(MULTIPLICADOR_COSTE_TRAMO2, niveles_en_tramo2))

func esta_nivel_maximo(nivel: int, tope: int = NIVEL_MAXIMO_EDIFICIO) -> bool:
	return nivel >= tope

func _calcular_tokens_hito(base: int, multiplicador: float, nivel: int) -> int:
	var tier: int = (nivel / INTERVALO_HITO_TOKENS) - 1
	return int(round(base * pow(multiplicador, tier)))

# "nombre_edificio" es una CLAVE de traducción (ej. "ESTADIO_NOMBRE_PALCO_VIP"),
# no el nombre ya traducido — quien reciba la señal hito_edificio_alcanzado
# es responsable de traducirla al pintarla (ver EstadioTab.gd), igual que
# nombre_ronda_copa() en el bloque de Copa, para que no se quede congelada
# en el idioma de cuando se alcanzó el hito si el jugador cambia después.
func _comprobar_hito_tokens(nivel: int, base: int, multiplicador: float, nombre_edificio: String) -> void:
	if nivel % INTERVALO_HITO_TOKENS != 0:
		return
	var tokens_ganados: int = _calcular_tokens_hito(base, multiplicador, nivel)
	tokens += tokens_ganados
	emit_signal("tokens_actualizados", tokens)
	emit_signal("hito_edificio_alcanzado", nombre_edificio, nivel, tokens_ganados)

func coste_gradas_norte() -> int: return int(round(_coste_exponencial(COSTE_BASE_GRADAS, gradas_norte_nivel) * _multiplicador_coste_prestigio()))
func coste_gradas_sur() -> int:   return int(round(_coste_exponencial(COSTE_BASE_GRADAS, gradas_sur_nivel) * _multiplicador_coste_prestigio()))
func coste_gradas_este() -> int:  return int(round(_coste_exponencial(COSTE_BASE_GRADAS, gradas_este_nivel) * _multiplicador_coste_prestigio()))
func coste_gradas_oeste() -> int: return int(round(_coste_exponencial(COSTE_BASE_GRADAS, gradas_oeste_nivel) * _multiplicador_coste_prestigio()))
func coste_tienda() -> int:      return int(round(_coste_exponencial(COSTE_BASE_TIENDA,      tienda_nivel) * _multiplicador_coste_prestigio()))
func coste_cafeteria() -> int:   return int(round(_coste_exponencial(COSTE_BASE_CAFETERIA,   cafeteria_nivel) * _multiplicador_coste_prestigio()))
func coste_sala_prensa() -> int: return int(round(_coste_exponencial(COSTE_BASE_SALA_PRENSA, sala_prensa_nivel) * _multiplicador_coste_prestigio()))
func coste_palco_vip() -> int:   return int(round(_coste_exponencial(COSTE_BASE_PALCO_VIP,   palco_vip_nivel) * _multiplicador_coste_prestigio()))
func coste_academia() -> int:    return int(round(_coste_exponencial(COSTE_BASE_ACADEMIA,    academia_nivel) * _multiplicador_coste_prestigio()))
func coste_entrenador() -> int:  return int(round(_coste_exponencial(COSTE_BASE_ENTRENADOR,  entrenador_nivel) * _multiplicador_coste_prestigio()))

# Cada mejorar_*() es "cobrar + aplicar el nivel". Aplicar el nivel (subir el
# nivel, recalcular producción, señales, hitos y logros) vive en
# _aplicar_nivel_edificio(), porque con las obras con tiempo se COBRA al empezar
# y se APLICA al terminar (ver OBRAS Y ENTRENAMIENTOS CON TIEMPO).
func _mejorar_con_cobro(id: String) -> bool:
	if not _edificio_desbloqueado(id):
		return false
	if esta_nivel_maximo(_nivel_edificio(id), _tope_edificio(id)):
		return false
	if not gastar_fichas(_coste_edificio(id)):
		return false
	_aplicar_nivel_edificio(id)
	return true

func mejorar_gradas_norte() -> bool: return _mejorar_con_cobro("gradas_norte")
func mejorar_gradas_sur() -> bool:   return _mejorar_con_cobro("gradas_sur")
func mejorar_gradas_este() -> bool:  return _mejorar_con_cobro("gradas_este")
func mejorar_gradas_oeste() -> bool: return _mejorar_con_cobro("gradas_oeste")
func mejorar_tienda() -> bool:       return _mejorar_con_cobro("tienda")
func mejorar_cafeteria() -> bool:    return _mejorar_con_cobro("cafeteria")
func mejorar_sala_prensa() -> bool:  return _mejorar_con_cobro("sala_prensa")

func desbloquear_palco_vip() -> bool:
	if palco_vip_desbloqueado or tokens < COSTE_TOKEN_PALCO_VIP:
		return false
	tokens -= COSTE_TOKEN_PALCO_VIP
	palco_vip_desbloqueado = true
	recalcular_produccion()
	emit_signal("tokens_actualizados", tokens)
	emit_signal("estadio_mejorado", "Palco VIP", palco_vip_nivel)
	_comprobar_logros_estadio()
	return true

func mejorar_palco_vip() -> bool: return _mejorar_con_cobro("palco_vip")

func desbloquear_academia() -> bool:
	if academia_desbloqueada or tokens < COSTE_TOKEN_ACADEMIA:
		return false
	tokens -= COSTE_TOKEN_ACADEMIA
	academia_desbloqueada = true
	recalcular_produccion()
	emit_signal("tokens_actualizados", tokens)
	emit_signal("estadio_mejorado", "Academia", academia_nivel)
	_comprobar_logros_estadio()
	return true

func mejorar_academia() -> bool: return _mejorar_con_cobro("academia")


# ─────────────────────────────────────────
#  ENTRENADOR
# ─────────────────────────────────────────
# A diferencia de Palco VIP/Academia, aquí hay DOS condiciones antes de
# poder desbloquear: haber llegado a la división de desbloqueo (progreso)
# Y tener fichas+tokens suficientes (precio). La UI usa esta función para
# saber si debe mostrar "aún bloqueado por división" o ya el botón de pago.
func entrenador_desbloqueable_por_division() -> bool:
	return nivel_division >= DIVISION_DESBLOQUEO_ENTRENADOR

# True si el desbloqueo no cuesta nada (ya se pagó en un ciclo anterior).
# La UI la usa para mostrar "gratis" en vez del precio.
func entrenador_desbloqueo_es_gratis() -> bool:
	return entrenador_comprado_alguna_vez

func desbloquear_entrenador() -> bool:
	if entrenador_desbloqueado:
		return false
	if not entrenador_desbloqueable_por_division():
		return false

	# Primera vez en toda la partida: se pagan fichas + token. Si ya se pagó
	# en un ciclo anterior (entrenador_comprado_alguna_vez), es gratis.
	if not entrenador_desbloqueo_es_gratis():
		if tokens < COSTE_TOKEN_DESBLOQUEO_ENTRENADOR:
			return false
		if fichas < COSTE_FICHAS_DESBLOQUEO_ENTRENADOR:
			return false

		tokens -= COSTE_TOKEN_DESBLOQUEO_ENTRENADOR
		emit_signal("tokens_actualizados", tokens)
		if not gastar_fichas(COSTE_FICHAS_DESBLOQUEO_ENTRENADOR):
			# Rollback de seguridad, igual que en fichar_jugador_premium().
			tokens += COSTE_TOKEN_DESBLOQUEO_ENTRENADOR
			emit_signal("tokens_actualizados", tokens)
			return false

	entrenador_desbloqueado = true
	entrenador_comprado_alguna_vez = true
	recalcular_produccion()
	emit_signal("overall_actualizado", overall_total())
	emit_signal("estadio_mejorado", "Entrenador", entrenador_nivel)
	_comprobar_logros_estadio()

	# Bloque Tutorial, parte 3 (hitos reactivos): este es el único aviso
	# reactivo de Estadio. Se dispara justo aquí, en el momento exacto en
	# que el desbloqueo tiene éxito — Tutorial.gd decide si ya se había
	# visto o no (ver tutorial_ya_visto()).
	if not tutorial_ya_visto("hito_entrenador"):
		Tutorial.mostrar_hito("hito_entrenador")

	return true

func mejorar_entrenador() -> bool: return _mejorar_con_cobro("entrenador")

# ─────────────────────────────────────────
#  RELLENO DE FICHAS CON TOKENS — lógica
# ─────────────────────────────────────────
# Tokens necesarios para cubrir "faltan" fichas: faltan / fichas que produces
# en MINUTOS_POR_TOKEN minutos, redondeado al token más cercano, mínimo 1.
# 0 si no falta nada.
func tokens_para_completar(faltan: float) -> int:
	if faltan <= 0.0:
		return 0
	var por_token: float = fichas_por_segundo * 60.0 * MINUTOS_POR_TOKEN
	if por_token <= 0.0:
		return 1
	return maxi(1, roundi(faltan / por_token))

func fichas_que_faltan(coste: float) -> float:
	return maxf(0.0, coste - fichas)

# Tokens que costaría completar las fichas de "coste" ahora mismo (0 si ya
# las tienes).
func tokens_relleno(coste: float) -> int:
	return tokens_para_completar(fichas_que_faltan(coste))

# ¿Se puede pagar "coste" con tus fichas + relleno de tokens? "tokens_extra" son
# tokens que la acción cobra aparte (ej. el desbloqueo del Entrenador).
func puede_pagar_con_relleno(coste: float, tokens_extra: int = 0) -> bool:
	return tokens >= tokens_relleno(coste) + tokens_extra

# Id de edificio (los mismos que usa EstadioTab) -> coste de su siguiente nivel.
func _coste_edificio(id: String) -> int:
	match id:
		"gradas_norte": return coste_gradas_norte()
		"gradas_sur":   return coste_gradas_sur()
		"gradas_este":  return coste_gradas_este()
		"gradas_oeste": return coste_gradas_oeste()
		"tienda":       return coste_tienda()
		"cafeteria":    return coste_cafeteria()
		"sala_prensa":  return coste_sala_prensa()
		"palco_vip":    return coste_palco_vip()
		"academia":     return coste_academia()
		"entrenador":   return coste_entrenador()
	return -1

func _mejorar_edificio(id: String) -> bool:
	match id:
		"gradas_norte": return mejorar_gradas_norte()
		"gradas_sur":   return mejorar_gradas_sur()
		"gradas_este":  return mejorar_gradas_este()
		"gradas_oeste": return mejorar_gradas_oeste()
		"tienda":       return mejorar_tienda()
		"cafeteria":    return mejorar_cafeteria()
		"sala_prensa":  return mejorar_sala_prensa()
		"palco_vip":    return mejorar_palco_vip()
		"academia":     return mejorar_academia()
		"entrenador":   return mejorar_entrenador()
	return false

# Núcleo del relleno: cobra los tokens que faltan, deja las fichas justo en
# "coste" y ejecuta la acción normal (que gasta las fichas como siempre, así los
# hitos, logros y señales no se duplican). Si la acción falla (nivel máximo...),
# devuelve los tokens y las fichas como estaban.
func _con_relleno(coste: float, tokens_extra: int, accion: Callable, id: String = "") -> bool:
	var n: int = tokens_relleno(coste)
	if tokens < n + tokens_extra:
		return false
	var fichas_antes: float = fichas
	if n > 0:
		tokens -= n
		fichas   = maxf(fichas, coste)
		emit_signal("tokens_actualizados", tokens)
		emit_signal("fichas_actualizadas", fichas)
	if accion.call():
		return true
	if n > 0:
		tokens += n
		fichas  = fichas_antes
		emit_signal("tokens_actualizados", tokens)
		emit_signal("fichas_actualizadas", fichas)
	return false

# Mejora un edificio completando con tokens las fichas que falten. Lo llama
# EstadioTab tras el aviso de confirmación.
func mejorar_edificio_con_relleno(id: String) -> bool:
	var coste: int = _coste_edificio(id)
	if coste < 0:
		return false
	return _con_relleno(float(coste), 0, func(): return _empezar_mejora(id), id)

# Desbloqueo del Entrenador (fichas + 1 token): el relleno cubre solo las
# fichas; el token del desbloqueo se cobra aparte, como siempre. Si ya se
# pagó en un ciclo anterior es gratis y no hay nada que rellenar.
func desbloquear_entrenador_con_relleno() -> bool:
	if entrenador_desbloqueado or not entrenador_desbloqueable_por_division():
		return false
	if entrenador_desbloqueo_es_gratis():
		return desbloquear_entrenador()
	return _con_relleno(COSTE_FICHAS_DESBLOQUEO_ENTRENADOR, COSTE_TOKEN_DESBLOQUEO_ENTRENADOR, desbloquear_entrenador, "entrenador")

# Overall real del equipo en el terreno de juego: fichajes + bono del
# Entrenador. Se usa en simulación de partidos e IA de rivales; NO se usa
# para el precio del Mercado Normal ni el umbral del Mercado Premium (esos
# siguen mirando solo overall_equipo, ver diseño del bloque).
func overall_total() -> int:
	return clamp(overall_bruto(), 45, _tope_overall_actual())

# Overall SIN recortar por el tope: Mercado + Entrenador + Entrenamiento.
# overall_total() lo recorta al tope; esta versión existe para poder saber
# cuándo se ha llegado (o pasado) del tope sin perder esa información.
func overall_bruto() -> int:
	var bono_entrenador: int      = int(entrenador_nivel * ENTRENADOR_BONUS_OVR_POR_NIVEL) if entrenador_desbloqueado else 0
	var bono_entrenamiento: float = _bono_entrenamiento_total()
	return overall_equipo + bono_entrenador + int(bono_entrenamiento)

# Igual que los rivales (ver _generar_rivales()), el tope absoluto sube
# BONUS_OVR_POR_PRESTIGIO por cada nivel de Prestigio — mismo número para
# los dos, así el margen entre "lo más fuerte que puedes llegar a ser" y
# "lo más fuerte que puede llegar a ser el rival" no se dispara ni se
# cierra con el tiempo, se mantiene constante ciclo tras ciclo.
func _tope_overall_actual() -> int:
	return OVERALL_MAXIMO_ABSOLUTO + nivel_prestigio * BONUS_OVR_POR_PRESTIGIO

# Tope de overall_equipo (Mercado) en el ciclo actual: 120 + 8 por Prestigio.
# Mercado + Entrenador + Entrenamiento suman SIEMPRE el tope total.
func _tope_overall_equipo_actual() -> int:
	return OVERALL_MAXIMO_EQUIPO + nivel_prestigio * BONUS_OVR_POR_PRESTIGIO

# Máximo que puede dar el Entrenador (nivel 50 × 0,5 = 25).
func entrenador_bono_maximo() -> int:
	return int(NIVEL_MAXIMO_EDIFICIO * ENTRENADOR_BONUS_OVR_POR_NIVEL)

# Tope de la fuente Entrenamiento (75): lo que queda para llegar al tope total
# una vez cubiertos el Mercado y el Entrenador. Es un límite REAL: el bono de
# entrenamiento que cuenta nunca lo supera (ver _bono_entrenamiento_total()).
# Como el +8 por Prestigio sube solo el tope del Mercado, este valor es
# siempre 75.
func entrenamiento_bono_maximo() -> int:
	return _tope_overall_actual() - _tope_overall_equipo_actual() - entrenador_bono_maximo()
	
# ── Avisos de tope (informativos, NO bloquean fichar ni entrenar) ─────────
# El jugador decide si sigue fichando/entrenando o guarda las fichas para
# otra cosa; estos avisos solo le explican en qué punto está. El texto vive
# aquí (y no en cada pestaña) para que Plantilla y Mercado no se desincronicen.
func mercado_al_maximo() -> bool:
	return overall_equipo >= _tope_overall_equipo_actual()

func overall_al_tope() -> bool:
	return overall_bruto() >= _tope_overall_actual()

# Devuelve el aviso que toca mostrar, o "" si no hay ninguno. El del tope
# de overall tiene prioridad sobre el del Mercado al máximo.
func aviso_tope_overall() -> String:
	if overall_al_tope():
		if ha_sido_campeon_max:
			return tr("COMUN_AVISO_TOPE_PRESTIGIAR")
		return tr("COMUN_AVISO_TOPE_FALTA_CAMPEON").format({"division": nombre_division_por_nivel(NIVEL_DIVISION_MAXIMO)})
	if mercado_al_maximo():
		return tr("COMUN_AVISO_MERCADO_MAXIMO").format({"max": _tope_overall_equipo_actual()})
	return ""

# ─────────────────────────────────────────
#  PRESTIGIO — "Legado del Club"
# ─────────────────────────────────────────
func puede_prestigiar() -> bool:
	return ha_sido_campeon_max

# Resetea overall/división/Estadio/fichas/Plantilla, conserva tokens,
# logros reclamados y estadísticas de por vida (trofeos, ascensos,
# temporada, mejor_division_alcanzada, contadores de rareza...), y
# reinicia la temporada EN CURSO (puntos/racha/jornada/rivales) ya que
# vuelves a jugar en división 1. Se llama desde el botón manual en
# ClubTab.gd, después del ConfirmationDialog.
func prestigiar() -> bool:
	if not puede_prestigiar():
		return false

	# Reset de división y economía. overall_equipo NO se fija aquí — se
	# calcula más abajo, después de subir nivel_prestigio (ver fix debajo).
	nivel_division       = 1
	fichas               = 0.0
	mejor_division_ciclo = 1  # nuevo ciclo: vuelve a dar recompensas completas al re-escalar

	# Fix: sin esto, ha_sido_campeon_max se queda en true para siempre tras
	# el primer prestigio, y puede_prestigiar() (que solo mira ese flag)
	# permite prestigiar sin límite sin volver a ganar Primera División I.
	ha_sido_campeon_max = false

	# Reset de los NIVELES del Estadio. Palco VIP y Academia conservan su
	# desbloqueo (se paga una sola vez en toda la partida). El Entrenador
	# vuelve a quedar bloqueado porque depende de la división, pero
	# entrenador_comprado_alguna_vez se conserva: al volver a llegar a su
	# división se desbloquea gratis.
	gradas_norte_nivel      = 1
	gradas_sur_nivel        = 1
	gradas_este_nivel       = 1
	gradas_oeste_nivel      = 1
	tienda_nivel            = 1
	cafeteria_nivel         = 1
	sala_prensa_nivel       = 1
	palco_vip_nivel         = 1
	academia_nivel          = 1
	entrenador_nivel        = 1
	entrenador_desbloqueado = false

	# Reset de Plantilla-lite completa (Bloque 3) — así no se arranca
	# con overall gratis de la plantilla vieja
	plantilla.clear()
	_cancelar_tiempos_por_prestigio()

	# Reset de la temporada EN CURSO (vuelves a división 1 con marcador
	# limpio); NO se toca "temporada" (contador de por vida, sigue
	# subiendo) ni "mejor_division_alcanzada" (récord histórico)
	jornada_actual     = 0
	puntos             = 0
	partidos_ganados   = 0
	partidos_empatados = 0
	partidos_perdidos  = 0
	goles_favor        = 0
	goles_contra       = 0
	# racha_actual NO se reinicia aquí: la racha sin perder sigue entre
	# prestigios y solo la corta una derrota (racha_maxima es de por vida).

	var era_primer_prestigio: bool = nivel_prestigio == 0

	# Ganancias de prestigio — nivel_prestigio sube AQUÍ, antes de calcular
	# overall_equipo, generar rivales, el Mercado y el calendario de la
	# temporada. Todo lo que dependa del nivel de prestigio tiene que
	# calcularse DESPUÉS de este punto, o usará el nivel viejo (el bug que
	# arreglamos: rivales generados con el prestigio de antes de subir).
	nivel_prestigio += 1
	tokens          += TOKENS_POR_PRESTIGIO
	_comprobar_logros_prestigio()

	# Fix post-v0.7.1 (parte 3): overall_equipo ya no vuelve a un 45 fijo,
	# sube un poco con cada ciclo de prestigio (mitad que los rivales) para
	# que la primera división no se vuelva progresivamente imposible.
	overall_equipo = 45 + nivel_prestigio * BONUS_OVR_INICIAL_POR_PRESTIGIO

	_generar_rivales()

	# Fix post-v0.7.1: sin esto, Mercado y Estadio se quedaban en la UI
	# con los datos calculados sobre el overall/nivel ANTERIOR al reset,
	# hasta que les tocara su rotación/mejora por separado. Van DESPUÉS de
	# fijar overall_equipo, para que los precios generados ya sean los
	# correctos del nuevo ciclo.
	generar_mercado()
	generar_mercado_premium()
	emit_signal("estadio_mejorado", "Estadio", 1)  # fuerza repintado completo del Estadio en la UI

	_generar_calendario_temporada()

	if era_primer_prestigio:
		emit_signal("copa_desbloqueada")
		# Bloque Tutorial, parte 3: aviso reactivo de "primer Prestigio /
		# desbloqueo de Copa", justo cuando de verdad se acaba de desbloquear.
		if not tutorial_ya_visto("hito_primer_prestigio"):
			Tutorial.mostrar_hito("hito_primer_prestigio")

	recalcular_produccion()
	emit_signal("fichas_actualizadas", fichas)
	emit_signal("tokens_actualizados", tokens)
	emit_signal("overall_actualizado", overall_total())
	emit_signal("plantilla_actualizada")
	emit_signal("prestigio_realizado", nivel_prestigio)

	guardar()
	return true


# ─────────────────────────────────────────
#  DIVISIONES
# ─────────────────────────────────────────
func get_nombre_division() -> String:
	return nombre_division_por_nivel(nivel_division)

# Pública para que otras pestañas (ej. Historial, al mostrar
# "mejor_division_alcanzada") puedan formatear CUALQUIER nivel guardado,
# no solo la división actual — sin tener que duplicar esta fórmula (y
# sin arriesgarse a que se quede desactualizada como pasó con la fórmula
# vieja de 15 divisiones que tenía HistorialTab.gd).
# En español se mantienen los nombres reales de tier ("Regional · II",
# etc.). En inglés y portugués, para no traducir 7 nombres reales de
# categorías de fútbol que no existen fuera de España, se usa "Tier N"
# genérico con el nivel invertido (nivel 1 -> Tier 21, nivel 21 -> Tier 1).
func nombre_division_por_nivel(nivel: int) -> String:
	if idioma_actual() == "es":
		var idx: int      = nivel - 1
		var tier_idx: int = idx / 3
		var sub_idx: int  = idx % 3
		var sub_nombres   = ["III", "II", "I"]
		return "%s · %s" % [NOMBRES_TIERS_DIVISION[tier_idx], sub_nombres[sub_idx]]
	else:
		var tier_num: int = NIVEL_DIVISION_MAXIMO - nivel + 1  # nivel 1 -> Tier 21, nivel 21 -> Tier 1
		return tr("COMUN_TIER_GENERICO").format({"n": tier_num})

# Recompensa de fichas por partido, según la división actual (ver
# CONFIG_RECOMPENSAS_PARTIDO más arriba). clamp() evita salirse del
# array mientras el juego no tenga las 21 divisiones del Bloque 5.
func _obtener_recompensa_partido(resultado: String) -> float:
	var indice: int = clamp(nivel_division - 1, 0, CONFIG_RECOMPENSAS_PARTIDO.size() - 1)
	var tabla: Dictionary = CONFIG_RECOMPENSAS_PARTIDO[indice]
	match resultado:
		"victoria": return tabla["victoria"]
		"empate":   return tabla["empate"]
		_:          return tabla["derrota"]

func _generar_rivales() -> void:
	var config      = CONFIG_DIVISIONES[nivel_division - 1]
	var num_rivales = config["equipos"] - 1
	# NG+ de Prestigio: cada nivel suma BONUS_OVR_POR_PRESTIGIO a TODAS
	# las bandas (no solo a las divisiones altas), para que la liga entera
	# se sienta un poco más dura en cada ciclo, no solo el tramo final.
	var bonus_prestigio: int = nivel_prestigio * BONUS_OVR_POR_PRESTIGIO
	var ovr_min     = config["ovr_min"] + bonus_prestigio
	var ovr_max     = config["ovr_max"] + bonus_prestigio

	var nombres: Array = POOL_NOMBRES_CLUBES.duplicate()
	nombres.shuffle()

	rivales.clear()
	for i in num_rivales:
		rivales.append({
			"nombre":  nombres[i],
			"overall": randi_range(ovr_min, ovr_max),
			"puntos":  0, "pg": 0, "pe": 0, "pp": 0, "gf": 0, "gc": 0
		})

# Fichas de fin de temporada según posición. El 1º cobra el bonus base de
# la división; del 2º al último baja linealmente de SEGUNDO a ULTIMO.
func _fichas_participacion(posicion: int, total: int, nivel: int) -> float:
	var base: float = FICHAS_BASE_TEMPORADA * pow(CRECIMIENTO_FICHAS_TEMPORADA, nivel - 1)
	if posicion <= 1:
		return base
	var t: float = float(total - posicion) / float(maxi(total - 2, 1))
	return base * lerpf(FRACCION_PREMIO_ULTIMO, FRACCION_PREMIO_SEGUNDO, t)
	

func _calcular_fin_temporada() -> void:
	var clasificacion = get_clasificacion()
	var posicion: int = 1
	for i in clasificacion.size():
		if clasificacion[i].get("es_jugador", false):
			posicion = i + 1
			break

	var total: int           = clasificacion.size()
	var fichas_bonus: float  = 0.0
	var tokens_ganados: int  = 0
	var resultado_temporada: String = "permanencia"
	var nivel_jugado: int = nivel_division

	if posicion == 1 and nivel_division < NIVEL_DIVISION_MAXIMO:
		resultado_temporada = "campeon"

		# Antes de subir, miramos si estabas en el "I" de tu tier: si es
		# así, este ascenso cruza de tier (da tokens); si no, es un
		# ascenso de sub-nivel dentro del mismo tier (solo fichas).
		var idx_antes: int      = nivel_division - 1
		var tier_antes: int     = idx_antes / 3
		var sub_antes: int      = idx_antes % 3
		var era_tope_de_tier: bool = (sub_antes == 2)

		nivel_division += 1
		# Recalibrado para 21 niveles (antes 1.6^14 con 15 niveles ya era
		# grande; con 21 niveles 1.6^20 se dispara demasiado).
		fichas_bonus = _fichas_participacion(1, total, nivel_division)
		añadir_fichas(fichas_bonus)

		# Fix yo-yo (post-v0.8.0): ascensos/trofeos/tokens de cruce de tier
		# SOLO cuentan si esto es un techo NUEVO dentro de este ciclo de
		# Prestigio. Subir-bajar-subir entre las mismas divisiones ya no
		# repite la recompensa — las fichas de arriba sí se dan siempre,
		# sin condición, igual que en Partidos jugados.
		var es_techo_nuevo_del_ciclo: bool = nivel_division > mejor_division_ciclo
		if es_techo_nuevo_del_ciclo:
			if era_tope_de_tier and tier_antes < TABLA_TOKENS_ASCENSO_TIER.size():
				tokens_ganados = TABLA_TOKENS_ASCENSO_TIER[tier_antes]
				tokens        += tokens_ganados
				emit_signal("tokens_actualizados", tokens)

			ascensos_totales     += 1
			trofeos              += 1
			mejor_division_ciclo  = nivel_division
			_comprobar_logros_ascensos()
			_comprobar_logros_trofeos()

		mejor_division_alcanzada = max(mejor_division_alcanzada, nivel_division)
	elif posicion == 1 and nivel_division == NIVEL_DIVISION_MAXIMO:
		resultado_temporada = "campeon_tope"
		ha_sido_campeon_max  = true  # desbloquea el Prestigio, ver puede_prestigiar()

		# Mismo fix: quedarse parado en división 21 ganando temporada tras
		# temporada sin prestigiar solo paga trofeo + tokens la primera vez
		# que se llega ahí en este ciclo, no en cada temporada repetida.
		if mejor_division_ciclo < NIVEL_DIVISION_MAXIMO:
			tokens_ganados       = TOKENS_CAMPEON_ABSOLUTO
			tokens              += tokens_ganados
			emit_signal("tokens_actualizados", tokens)
			trofeos             += 1
			mejor_division_ciclo = NIVEL_DIVISION_MAXIMO
			_comprobar_logros_trofeos()

		# Bloque Tutorial, parte 3: aviso reactivo de "ya puedes
		# prestigiar", en el momento exacto en que se desbloquea de verdad
		# (ha_sido_campeon_max acaba de pasar a true arriba).
		if not tutorial_ya_visto("hito_puede_prestigiar"):
			Tutorial.mostrar_hito("hito_puede_prestigiar")
	elif posicion == total and nivel_division > 1:
		resultado_temporada  = "descenso"
		nivel_division       -= 1
		descensos_totales    += 1

# Premio para todas las posiciones que no han ascendido.
	if resultado_temporada != "campeon":
		fichas_bonus = _fichas_participacion(posicion, total, nivel_jugado)
		añadir_fichas(fichas_bonus)

	# Resumen para Historial. Se guarda ANTES de emitir la señal: quien la
	# reciba ya lo encuentra hecho. La Copa va en bruto (estado + índices) y
	# el nombre de la ronda se traduce al pintar (ver nombre_ronda_copa).
	var copa_estado: String = "no_jugada"
	if nivel_prestigio >= 1 and copa_rondas_totales > 0:
		if copa_rondas_ganadas_temporada >= copa_rondas_totales:
			copa_estado = "campeon"
		elif copa_decidida:
			copa_estado = "eliminado"
		else:
			copa_estado = "sin_decidir"
	ultima_temporada = {
		"temporada":      temporada,
		"division":       nivel_jugado,
		"posicion":       posicion,
		"total":          total,
		"resultado":      resultado_temporada,
		"puntos":         puntos,
		"ganados":        partidos_ganados,
		"empatados":      partidos_empatados,
		"perdidos":       partidos_perdidos,
		"gf":             goles_favor,
		"gc":             goles_contra,
		"copa_estado":    copa_estado,
		"copa_ronda":     copa_ronda_actual,
		"copa_rondas_totales": copa_rondas_totales,
	}

	emit_signal("temporada_finalizada", posicion, total, fichas_bonus, tokens_ganados, resultado_temporada)

func nueva_temporada() -> void:
	jornada_actual     = 0
	puntos             = 0
	partidos_ganados   = 0
	partidos_empatados = 0
	partidos_perdidos  = 0
	goles_favor        = 0
	goles_contra       = 0
	temporada          += 1
	# racha_actual NO se reinicia al empezar temporada (ver HITOS_RACHA_VICTORIAS).
	_generar_rivales()
	_generar_calendario_temporada()
	guardar()
	emit_signal("temporada_iniciada")

# ─────────────────────────────────────────
#  MERCADO NORMAL
# ─────────────────────────────────────────
func _verificar_rotacion_mercado() -> void:
	if tiempo_ultima_rotacion == 0.0:
		generar_mercado()
		return
	var transcurrido: float = Time.get_unix_time_from_system() - tiempo_ultima_rotacion
	if transcurrido >= ROTACION_MERCADO_SEGUNDOS:
		# El reloj no se reinicia a "ahora": conserva el ciclo, como si el
		# mercado hubiera rotado a su hora aunque el juego estuviera cerrado.
		generar_mercado(_inicio_ciclo_rotacion(transcurrido, ROTACION_MERCADO_SEGUNDOS))

# Devuelve el instante en que empezó el ciclo de rotación actual. Si han
# pasado varios ciclos completos con el juego cerrado, se descartan y solo
# cuenta el tiempo sobrante del último (fmod). Ej.: ciclo de 8 h y 10 h
# transcurridas → el ciclo empezó hace 2 h → quedan 6 h para la siguiente.
func _inicio_ciclo_rotacion(transcurrido: float, duracion: int) -> float:
	return Time.get_unix_time_from_system() - fmod(transcurrido, float(duracion))

# Fichas medias que se ganan en una temporada completa jugando en la
# división indicada: partidos de esa división × ficha media por partido
# (promedio de victoria/empate/derrota, ya que no sabemos de antemano
# qué resultado va a salir en cada partido concreto).
func _fichas_por_temporada_division(nivel_div: int) -> float:
	var indice_recompensa: int = clamp(nivel_div - 1, 0, CONFIG_RECOMPENSAS_PARTIDO.size() - 1)
	var tabla: Dictionary = CONFIG_RECOMPENSAS_PARTIDO[indice_recompensa]
	var ficha_media_partido: float = (tabla["victoria"] + tabla["empate"] + tabla["derrota"]) / 3.0

	var indice_division: int = clamp(nivel_div - 1, 0, CONFIG_DIVISIONES.size() - 1)
	# A propósito NO se multiplica por VUELTAS_LIGA: así el precio del Mercado no
	# cambia con la ida y vuelta (ver el bloque LIGA A UNA O DOS VUELTAS).
	var partidos_temporada: int = CONFIG_DIVISIONES[indice_division]["equipos"] - 1

	return ficha_media_partido * partidos_temporada

# Precio del Mercado Normal, anclado a lo que realmente se gana jugando
# en tu división actual, en vez de un precio fijo desconectado del resto
# de la economía. El multiplicador tiene un suelo de 0.3 para que un
# jugador algo peor que tu overall actual no salga gratis ni a precio
# negativo — sigue costando algo, solo que menos.
# Bloque 1 (rebalance post-v0.6.0): se añade _calcular_multiplicador_
# infrainversion() al final, que encarece el precio en fichas hasta 3x
# si la producción de Estadio va por detrás de la referencia esperada
# para la división actual.
func _calcular_precio_mercado_normal(overall_jugador: int) -> int:
	var fichas_temporada: float = _fichas_por_temporada_division(nivel_division)
	var coste_base: float       = fichas_temporada * 3.0

	var diferencia: int      = overall_jugador - overall_equipo
	var multiplicador: float = 1.0 + diferencia * 0.15
	multiplicador = max(multiplicador, 0.3)

	var precio: float = coste_base * multiplicador
	precio *= _calcular_multiplicador_infrainversion()

	return max(10, int(round(precio)))

# momento_rotacion: -1 → el reloj empieza ahora (rotación forzada, reset,
# primera vez). >= 0 → instante en que empezó el ciclo (rotación automática).
func generar_mercado(momento_rotacion: float = -1.0) -> void:
	mercado_jugadores.clear()
	for i in JUGADORES_EN_MERCADO:
		var overall_jugador: int = randi_range(
			max(30, overall_equipo - 2),
			overall_equipo + 3
		)
		var precio: int = _calcular_precio_mercado_normal(overall_jugador)
		mercado_jugadores.append({
			"nombre":  _nombre_aleatorio(),
			"overall": overall_jugador,
			"precio":  precio
		})
	tiempo_ultima_rotacion = momento_rotacion if momento_rotacion >= 0.0 else Time.get_unix_time_from_system()
	emit_signal("mercado_actualizado")

func fichar_jugador(indice: int) -> bool:
	if indice >= mercado_jugadores.size():
		return false
	var jugador = mercado_jugadores[indice]
	if not gastar_fichas(jugador["precio"]):
		return false
	var mejora: int = max(1, int((jugador["overall"] - overall_equipo) / 5.0))

	# Fix venta: guardamos cuanto sube DE VERDAD overall_equipo, que puede
	# ser menos que "mejora" si ya estamos cerca del tope (_tope_overall_equipo_actual()).
	var overall_antes: int   = overall_equipo
	overall_equipo           = min(_tope_overall_equipo_actual(), overall_equipo + mejora)
	var mejora_efectiva: int = overall_equipo - overall_antes

	# Bloque 3 — Plantilla-lite: el jugador ya no se descarta tras
	# calcular la mejora, se guarda para poder verlo/entrenarlo/venderlo
	# en la pestaña Plantilla. Rareza "Normal" fija: el Mercado normal no
	# sortea rareza, eso es solo del Premium.
	plantilla.append({
		"nombre":               jugador["nombre"],
		"overall":              jugador["overall"],
		"rareza":               "Normal",
		"mejora":               mejora,
		"mejora_efectiva":      mejora_efectiva,
		"nivel_entrenamiento":  0,
		"precio_pagado":        jugador["precio"],
		"fecha_fichaje_timestamp": Time.get_unix_time_from_system(),
		"uid":                  _nuevo_uid_jugador(),
	})

	mercado_jugadores.remove_at(indice)
	jugadores_fichados_total += 1
	_comprobar_logros_fichajes()
	emit_signal("mercado_actualizado")
	emit_signal("plantilla_actualizada")
	emit_signal("overall_actualizado", overall_total())
	return true

func segundos_para_rotacion() -> int:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion
	return max(0, int(ROTACION_MERCADO_SEGUNDOS - transcurrido))


func _calcular_coste_rotacion(segundos_restantes: int, duracion_total: int) -> int:
	if duracion_total <= 0:
		return COSTE_ROTACION_TRAMO_4
	var porcentaje: float = float(segundos_restantes) / float(duracion_total)
	if porcentaje > 0.75:
		return COSTE_ROTACION_TRAMO_1
	elif porcentaje > 0.5:
		return COSTE_ROTACION_TRAMO_2
	elif porcentaje > 0.25:
		return COSTE_ROTACION_TRAMO_3
	else:
		return COSTE_ROTACION_TRAMO_4

func coste_rotacion_mercado() -> int:
	return _calcular_coste_rotacion(segundos_para_rotacion(), ROTACION_MERCADO_SEGUNDOS)

func coste_rotacion_mercado_premium() -> int:
	return _calcular_coste_rotacion(segundos_para_rotacion_premium(), ROTACION_MERCADO_PREMIUM_SEGUNDOS)

func forzar_rotacion_mercado() -> bool:
	var coste: int = coste_rotacion_mercado()
	if tokens < coste:
		return false
	tokens -= coste
	emit_signal("tokens_actualizados", tokens)
	generar_mercado()
	return true

func forzar_rotacion_mercado_premium() -> bool:
	var coste: int = coste_rotacion_mercado_premium()
	if tokens < coste:
		return false
	tokens -= coste
	emit_signal("tokens_actualizados", tokens)
	generar_mercado_premium()
	return true


# ─────────────────────────────────────────
#  MERCADO PREMIUM
# ─────────────────────────────────────────
# Tokens por umbral del overall de TU EQUIPO (no del jugador fichado).
# El jugador que sale en el mercado siempre está +10 a +20 por encima de
# overall_equipo, así que si el umbral mirase el overall del jugador, la
# suerte del sorteo podía dispararte a "caro" desde el primer día. Usando
# tu propio progreso, el precio solo escala cuando de verdad avanzas.
func _calcular_tokens_premium(overall_equipo_actual: int) -> int:
	if overall_equipo_actual < 65:
		return 1
	elif overall_equipo_actual < 95:
		return 2
	else:
		return 3

# Precio en fichas: exponencial según el overall del jugador (crece con
# el rango 45-120 del Bloque 4.75) más un extra cuadrático según la
# mejora concreta que aporta. Constantes tunables para balance.
# Bloque 1 (rebalance post-v0.6.0): mismo multiplicador de infrainversión
# que el Mercado Normal, aplicado solo al precio en fichas — el precio en
# tokens (_calcular_tokens_premium) NO se toca, ya tiene su propio freno
# por umbral de overall.
func _calcular_precio_fichas_premium(overall_jugador: int, mejora: int) -> int:
	var base_exponencial: float = 250.0 * pow(1.05, overall_jugador - 45)
	var extra_por_mejora: float = mejora * mejora * 25.0
	var precio: float           = base_exponencial + extra_por_mejora
	precio *= _calcular_multiplicador_infrainversion()
	return int(round(precio))

func _verificar_rotacion_mercado_premium() -> void:
	if tiempo_ultima_rotacion_premium == 0.0:
		generar_mercado_premium()
		return
	var transcurrido: float = Time.get_unix_time_from_system() - tiempo_ultima_rotacion_premium
	if transcurrido >= ROTACION_MERCADO_PREMIUM_SEGUNDOS:
		generar_mercado_premium(_inicio_ciclo_rotacion(transcurrido, ROTACION_MERCADO_PREMIUM_SEGUNDOS))

# momento_rotacion: igual que en generar_mercado().
func generar_mercado_premium(momento_rotacion: float = -1.0) -> void:
	mercado_premium.clear()
	var total: int = jugadores_en_mercado_premium()
	var hay_destacado_o_mejor: bool = false
	for i in total:
		var jugador: Dictionary = _crear_jugador_premium()
		if jugador["rareza"] != "Normal":
			hay_destacado_o_mejor = true
		mercado_premium.append(jugador)

	# Garantía: contamos el lote entero (los 2-3 huecos), no cada jugador.
	if hay_destacado_o_mejor:
		rotaciones_premium_sin_destacado = 0
	elif total > 0 and rotaciones_premium_sin_destacado >= ROTACIONES_PARA_GARANTIA:
		# Reemplazamos el último jugador por uno Destacado forzado.
		mercado_premium[total - 1] = _crear_jugador_premium(INDICE_RAREZA_DESTACADO)
		rotaciones_premium_sin_destacado = 0
	else:
		rotaciones_premium_sin_destacado += 1

	tiempo_ultima_rotacion_premium = momento_rotacion if momento_rotacion >= 0.0 else Time.get_unix_time_from_system()
	emit_signal("mercado_premium_actualizado")

# Cuántos jugadores genera cada rotación del Premium: 2 de base y 1 más si se
# ha comprado el hueco extra.
func jugadores_en_mercado_premium() -> int:
	return JUGADORES_EN_MERCADO_PREMIUM + (1 if hueco_extra_premium_comprado else 0)

# Compra única. El jugador nuevo aparece al instante, SIN reiniciar el reloj de
# rotación ni quitar a los que ya hubiera en el Mercado Premium.
func comprar_hueco_extra_premium() -> bool:
	if hueco_extra_premium_comprado or tokens < COSTE_TOKEN_HUECO_PREMIUM:
		return false
	tokens -= COSTE_TOKEN_HUECO_PREMIUM
	hueco_extra_premium_comprado = true
	mercado_premium.append(_crear_jugador_premium())
	emit_signal("tokens_actualizados", tokens)
	emit_signal("mercado_premium_actualizado")
	guardar()
	return true

# Crea UN jugador premium (lo que antes hacía el cuerpo del bucle de
# generar_mercado_premium()). No toca la lista ni el reloj de rotación.
func _crear_jugador_premium(rareza_forzada: int = -1) -> Dictionary:
	var tope_equipo: int         = _tope_overall_equipo_actual()
	var diferencia_objetivo: int = randi_range(10, 20)
	var overall_jugador: int     = clamp(overall_equipo + diferencia_objetivo, 0, tope_equipo)
	var diferencia: int          = overall_jugador - overall_equipo

	if diferencia < 1:
		diferencia       = 1
		overall_jugador  = min(tope_equipo, overall_equipo + diferencia)

	# Rareza: se sortea y su bono se suma al overall ANTES de calcular
	# nada más (mejora y precio ya salen calculados sobre el overall
	# final, más alto si ha tocado Destacado/Estrella).
	# rareza_forzada = -1 → sorteo normal; >= 0 → índice de CONFIG_RAREZA
	# (lo usa la garantía de Destacado en generar_mercado_premium()).
	var indice_rareza: int    = rareza_forzada if rareza_forzada >= 0 else _sortear_rareza()
	var config_rareza: Dictionary = CONFIG_RAREZA[indice_rareza]
	overall_jugador += config_rareza["bono_overall"]
	overall_jugador  = min(tope_equipo, overall_jugador)

	var mejora: int         = max(2, int(diferencia / 3.0)) + config_rareza["bono_overall"]
	var precio_tokens: int  = _calcular_tokens_premium(overall_equipo)
	var precio_fichas: int  = _calcular_precio_fichas_premium(overall_jugador, mejora)

	return {
		"nombre":        _nombre_aleatorio(),
		"overall":       overall_jugador,
		"mejora":        mejora,
		"precio_tokens": precio_tokens,
		"precio_fichas": precio_fichas,
		"rareza":        config_rareza["nombre"],
	}

func fichar_jugador_premium(indice: int) -> bool:
	if indice >= mercado_premium.size():
		return false
	var jugador = mercado_premium[indice]
	if tokens < jugador["precio_tokens"] or fichas < jugador["precio_fichas"]:
		return false

	tokens -= jugador["precio_tokens"]
	emit_signal("tokens_actualizados", tokens)

	if not gastar_fichas(jugador["precio_fichas"]):
		# No debería ocurrir nunca (ya comprobado arriba), pero por
		# seguridad devolvemos los tokens si algo falla al gastar fichas.
		tokens += jugador["precio_tokens"]
		emit_signal("tokens_actualizados", tokens)
		return false

	# Fix venta: igual que en fichar_jugador(), guardamos lo que sube de verdad.
	var overall_antes: int   = overall_equipo
	overall_equipo           = min(_tope_overall_equipo_actual(), overall_equipo + jugador["mejora"])
	var mejora_efectiva: int = overall_equipo - overall_antes

	# NOTA DE DISEÑO: el juego no guarda una plantilla real de jugadores
	# fichados (solo el agregado overall_equipo), así que "guardar la
	# rareza por jugador" se traduce en contadores de por vida por rareza,
	# no en una lista de jugadores — no hay dónde más guardarla sin crear
	# un sistema de roster completo, que no estaba en el diseño de este
	# bloque. Esto ya es suficiente para futuros logros tipo "ficha 5
	# jugadores Estrella".
	match jugador.get("rareza", "Normal"):
		"Estrella":  jugadores_estrella_fichados_total  += 1
		"Destacado": jugadores_destacado_fichados_total += 1
		_:           jugadores_normal_fichados_total    += 1
	# Bloque Logros revisado — categoría "Ojeador de Estrellas": se
	# comprueba justo después de actualizar el contador de por vida.
	_comprobar_logros_ojeador_estrellas()

	# Bloque 3 — Plantilla-lite: aquí sí se guarda la rareza real del
	# jugador (a diferencia del Mercado normal, que siempre es "Normal").
	plantilla.append({
		"nombre":               jugador["nombre"],
		"overall":              jugador["overall"],
		"rareza":               jugador.get("rareza", "Normal"),
		"mejora":               jugador["mejora"],
		"mejora_efectiva":      mejora_efectiva,
		"nivel_entrenamiento":  0,
		"precio_pagado":        jugador["precio_fichas"],
		"fecha_fichaje_timestamp": Time.get_unix_time_from_system(),
		"uid":                  _nuevo_uid_jugador(),
	})

	mercado_premium.remove_at(indice)
	jugadores_fichados_total += 1
	_comprobar_logros_fichajes()
	emit_signal("mercado_premium_actualizado")
	emit_signal("plantilla_actualizada")
	emit_signal("overall_actualizado", overall_total())
	return true

func segundos_para_rotacion_premium() -> int:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion_premium
	return max(0, int(ROTACION_MERCADO_PREMIUM_SEGUNDOS - transcurrido))


# ─────────────────────────────────────────
#  PLANTILLA-LITE — entrenamiento y venta
# ─────────────────────────────────────────
# Coste base de entrenar 1 nivel según la rareza del jugador (más cara
# cuanto más rara). El bono de overall (+0.2/nivel) es el mismo para
# las 3 rarezas — solo el precio cambia.
func _coste_base_entrenamiento(rareza: String) -> int:
	match rareza:
		"Estrella":  return COSTE_BASE_ENTRENAMIENTO_ESTRELLA
		"Destacado": return COSTE_BASE_ENTRENAMIENTO_DESTACADO
		_:           return COSTE_BASE_ENTRENAMIENTO_NORMAL

# Reutiliza la misma curva exponencial de Estadio (_coste_exponencial),
# con tope 10 nunca sale del primer tramo (×1.8).
func coste_entrenamiento_jugador(indice: int) -> int:
	if indice < 0 or indice >= plantilla.size():
		return -1
	var jugador: Dictionary = plantilla[indice]
	if jugador["nivel_entrenamiento"] >= NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		return -1
	var base: int = _coste_base_entrenamiento(jugador.get("rareza", "Normal"))
	return int(round(_coste_exponencial(base, jugador["nivel_entrenamiento"] + 1) * _multiplicador_coste_prestigio()))

func entrenar_jugador(indice: int) -> bool:
	if indice < 0 or indice >= plantilla.size():
		return false
	var jugador: Dictionary = plantilla[indice]
	if jugador["nivel_entrenamiento"] >= NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		return false
	# Con tiempo: se cobra ahora y el nivel llega al terminar (ver OBRAS Y
	# ENTRENAMIENTOS CON TIEMPO). Apagado, vuelve a ser instantáneo.
	if ENTRENAMIENTOS_ACTIVOS:
		return iniciar_entrenamiento(indice)
	var coste: int = coste_entrenamiento_jugador(indice)
	if not gastar_fichas(coste):
		return false
	_aplicar_entrenamiento(indice)
	return true

# Suma agregada de bono de entrenamiento de TODOS los jugadores de la
# Plantilla — el sumidero de fichas "infinito": cuantos más jugadores
# tengas, más entrenamientos puedes seguir comprando.
func decimas_entrenamiento_por_nivel(rareza: String) -> int:
	return DECIMAS_OVR_POR_NIVEL_ENTRENAMIENTO.get(rareza, 2)

# Bono de overall que aporta UN jugador por su entrenamiento.
func bono_entrenamiento_jugador(jugador: Dictionary) -> float:
	var decimas: int = int(jugador.get("nivel_entrenamiento", 0)) * decimas_entrenamiento_por_nivel(jugador.get("rareza", "Normal"))
	return decimas / 10.0

# Suma agregada del bono de entrenamiento de TODOS los jugadores de la
# Plantilla, SIN tope. Solo sirve para saber cuánto entrenamiento hay
# acumulado de verdad; para el overall se usa _bono_entrenamiento_total().
func _bono_entrenamiento_sin_tope() -> float:
	var decimas: int = 0
	for j in plantilla:
		decimas += int(j.get("nivel_entrenamiento", 0)) * decimas_entrenamiento_por_nivel(j.get("rareza", "Normal"))
	return decimas / 10.0

# Bono de entrenamiento que CUENTA para el overall: la suma de todos los
# jugadores, recortada al tope de la fuente (75). Así Mercado + Entrenador +
# Entrenamiento nunca pasan de sus máximos, ni en el desglose ni en el total.
func _bono_entrenamiento_total() -> float:
	return min(_bono_entrenamiento_sin_tope(), float(entrenamiento_bono_maximo()))
# Overall de partida del equipo en el ciclo actual: 45 más el bono inicial
# por Prestigio (ver prestigiar()). Es el suelo real de overall_equipo.
func _overall_equipo_base() -> int:
	return 45 + nivel_prestigio * BONUS_OVR_INICIAL_POR_PRESTIGIO

# Consultado por la UI para saber si el botón "Vender" debe estar activo
# o mostrar el cooldown restante (ver segundos_para_poder_vender()).
func puede_vender_jugador(indice: int) -> bool:
	if indice < 0 or indice >= plantilla.size():
		return false
	# Mientras entrena no se puede vender (así el entrenamiento no se queda
	# colgado de un jugador que ya no está).
	if jugador_entrenando(indice):
		return false
	var jugador: Dictionary = plantilla[indice]
	var fichado_en: float   = jugador.get("fecha_fichaje_timestamp", 0.0)
	var ahora: float        = Time.get_unix_time_from_system()
	return ahora - fichado_en >= COOLDOWN_VENTA_JUGADOR_SEGUNDOS

# Para mostrar "Vender (11h 32m)" mientras el jugador sigue en cooldown.
func segundos_para_poder_vender(indice: int) -> int:
	if indice < 0 or indice >= plantilla.size():
		return 0
	var jugador: Dictionary = plantilla[indice]
	var fichado_en: float   = jugador.get("fecha_fichaje_timestamp", 0.0)
	var ahora: float        = Time.get_unix_time_from_system()
	return max(0, int(COOLDOWN_VENTA_JUGADOR_SEGUNDOS - (ahora - fichado_en)))

# Vender recupera el 50% de "precio_pagado" y resta a overall_equipo lo
# que ese jugador SUMÓ DE VERDAD ("mejora_efectiva", no la mejora nominal:
# el tope de 120 puede haber recortado lo que aportó). Si no restara nada,
# vender sería dinero gratis sin coste real. El entrenamiento invertido en
# ese jugador se pierde con él, no se reembolsa aparte.
func vender_jugador(indice: int) -> bool:
	if indice < 0 or indice >= plantilla.size():
		return false
	if not puede_vender_jugador(indice):
		return false
	var jugador: Dictionary = plantilla[indice]
	var reembolso: float    = jugador.get("precio_pagado", 0.0) * PORCENTAJE_REEMBOLSO_VENTA

	var a_restar: int = int(jugador.get("mejora_efectiva", jugador.get("mejora", 0)))
	overall_equipo    = max(_overall_equipo_base(), overall_equipo - a_restar)
	plantilla.remove_at(indice)
	añadir_fichas(reembolso)

	emit_signal("plantilla_actualizada")
	emit_signal("overall_actualizado", overall_total())
	guardar()
	return true


# ─────────────────────────────────────────
#  OBRAS Y ENTRENAMIENTOS CON TIEMPO
# ─────────────────────────────────────────
# Mejorar un edificio o entrenar a un jugador ya no es instantáneo: se COBRA al
# empezar y el nivel llega al TERMINAR. Sin penalización mientras tanto (el
# edificio o el jugador siguen con su nivel actual).
#  - Obras: hasta OBRA_HUECOS a la vez, en TODOS los niveles.
#    Espera = OBRA_BASE_SEGUNDOS × OBRA_CRECIMIENTO^nivel_destino (tope 8 h).
#  - Entrenamientos de jugadores: hasta ENTRENAMIENTO_HUECOS a la vez, aparte.
#  - Se aceleran con tokens (terminan del todo) o con vídeo (quitan minutos;
#    cada tipo tiene SU PROPIO contador, tope diario y enfriamiento, aparte de los
#    vídeos de producción del Club).
# Números medidos con un simulador de la economía (nov 2026): curva intermedia +
# 3 huecos + costes del tramo 2 a ×1.13 dejan el Estadio completo en ~47 días
# (antes de las esperas: 48). Los entrenamientos NO se han medido contra el
# balance: si hace falta, subir ENTRENAMIENTO_HUECOS o bajar el crecimiento.
# Reloj: _ahora_patrocinio() (momento más tardío visto), igual que los
# patrocinadores. Interruptores: OBRAS_ACTIVAS / ENTRENAMIENTOS_ACTIVOS.
const OBRAS_ACTIVAS: bool = true
const OBRA_HUECOS: int = 3
const OBRA_BASE_SEGUNDOS: float = 7.0
const OBRA_CRECIMIENTO: float = 1.16
const OBRA_MAX_SEGUNDOS: float = 8.0 * 3600.0

const ENTRENAMIENTOS_ACTIVOS: bool = true
const ENTRENAMIENTO_HUECOS: int = 3
# Cada rareza tiene su propio tramo: segundos del nivel 1 y factor de crecimiento
# por nivel. Duración del nivel n = base × crecimiento^(n−1).
const ENTRENAMIENTO_TRAMOS: Dictionary = {
	"Normal":    {"base": 30.0, "crecimiento": 1.55},
	"Destacado": {"base": 35.0, "crecimiento": 1.65},
	"Estrella":  {"base": 40.0, "crecimiento": 1.75},
}

# Aceleración (las mismas reglas para obras y entrenamientos).
const ACELERAR_GRATIS_SEGUNDOS: int = 60      # si quedan ≤ 60 s, terminar es gratis
const ACELERAR_SEGUNDOS_POR_TOKEN: int = 1800 # 1 token por cada 30 min restantes
const VIDEO_ACELERAR_SEGUNDOS: int = 900      # un vídeo quita 15 min

# Vídeos de aceleración: obras y entrenamientos tienen cada uno SU contador, su
# tope diario y su enfriamiento, independientes entre sí y de los vídeos de
# producción del Club (videos_vistos_hoy, VIDEOS_MAXIMOS_DIA...). Así no se pisan
# ni afectan a la jugabilidad. Valores de trabajo: revisar con las pruebas cerradas
# (OJO: entre los tres tipos pueden sumar hasta 45 anuncios/día).
const VIDEO_OBRAS: String = "obras"
const VIDEO_ENTRENAMIENTOS: String = "entrenamientos"
const VIDEOS_OBRA_MAXIMOS_DIA: int = 15
const VIDEO_OBRA_COOLDOWN_SEGUNDOS: int = 2 * 60
const VIDEOS_ENTRENAMIENTO_MAXIMOS_DIA: int = 15
const VIDEO_ENTRENAMIENTO_COOLDOWN_SEGUNDOS: int = 2 * 60
var videos_obra_vistos_hoy: int = 0
var ultimo_video_obra_timestamp: float = 0.0
var videos_entrenamiento_vistos_hoy: int = 0
var ultimo_video_entrenamiento_timestamp: float = 0.0

# En curso. Cada obra: {"id", "fin", "dur"}; cada entrenamiento: {"uid", "fin",
# "dur"} ("fin" = momento unix, "dur" = duración original, para la barra).
var obras_en_curso: Array = []
var entrenamientos_en_curso: Array = []
# Identificador estable de jugador (la posición en la plantilla cambia al vender).
var siguiente_uid_jugador: int = 1

signal obras_actualizadas
signal obra_terminada(id: String)
signal entrenamientos_actualizados
signal entrenamiento_terminado(uid: int)
signal video_obra_visto

# ── Datos de cada edificio (id = los de EstadioTab/_coste_edificio) ──
func _nivel_edificio(id: String) -> int:
	match id:
		"gradas_norte": return gradas_norte_nivel
		"gradas_sur":   return gradas_sur_nivel
		"gradas_este":  return gradas_este_nivel
		"gradas_oeste": return gradas_oeste_nivel
		"tienda":       return tienda_nivel
		"cafeteria":    return cafeteria_nivel
		"sala_prensa":  return sala_prensa_nivel
		"palco_vip":    return palco_vip_nivel
		"academia":     return academia_nivel
		"entrenador":   return entrenador_nivel
	return 0

func _tope_edificio(id: String) -> int:
	match id:
		"gradas_norte", "gradas_sur":   return NIVEL_MAXIMO_GRADAS_FONDO
		"gradas_este", "gradas_oeste":  return NIVEL_MAXIMO_GRADAS_LATERAL
	return NIVEL_MAXIMO_EDIFICIO

func _edificio_desbloqueado(id: String) -> bool:
	match id:
		"palco_vip":   return palco_vip_desbloqueado
		"academia":    return academia_desbloqueada
		"entrenador":  return entrenador_desbloqueado
	return true

# Sube un nivel al edificio y dispara todo lo que ocurre al mejorarlo (producción,
# señales, hitos de tokens, logros). NO cobra nada: eso lo hace quien llama.
func _aplicar_nivel_edificio(id: String) -> void:
	match id:
		"gradas_norte":
			gradas_norte_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Gradas Norte", gradas_norte_nivel)
		"gradas_sur":
			gradas_sur_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Gradas Sur", gradas_sur_nivel)
		"gradas_este":
			gradas_este_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Gradas Este", gradas_este_nivel)
		"gradas_oeste":
			gradas_oeste_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Gradas Oeste", gradas_oeste_nivel)
		"tienda":
			tienda_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Tienda", tienda_nivel)
		"cafeteria":
			cafeteria_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Cafetería", cafeteria_nivel)
		"sala_prensa":
			sala_prensa_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Sala de Prensa", sala_prensa_nivel)
		"palco_vip":
			palco_vip_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Palco VIP", palco_vip_nivel)
			_comprobar_hito_tokens(palco_vip_nivel, PALCO_VIP_TOKENS_BASE, PALCO_VIP_TOKENS_MULT, "ESTADIO_NOMBRE_PALCO_VIP")
		"academia":
			academia_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Academia", academia_nivel)
			_comprobar_hito_tokens(academia_nivel, ACADEMIA_TOKENS_BASE, ACADEMIA_TOKENS_MULT, "ESTADIO_NOMBRE_ACADEMIA")
		"entrenador":
			entrenador_nivel += 1
			recalcular_produccion()
			emit_signal("estadio_mejorado", "Entrenador", entrenador_nivel)
			emit_signal("overall_actualizado", overall_total())
		_:
			return
	_comprobar_logros_estadio()

# ── Obras ──
# Duración en segundos ENTEROS (redondeada al más cercano): así lo que se muestra
# ("⏱ Obra: 1 min 16 s") es exactamente lo que dura y lo que cuenta la cuenta atrás.
func obra_segundos_para_nivel(nivel_destino: int) -> float:
	return maxf(1.0, roundf(minf(OBRA_BASE_SEGUNDOS * pow(OBRA_CRECIMIENTO, float(nivel_destino)), OBRA_MAX_SEGUNDOS)))

func obra_de(id: String) -> Dictionary:
	for o in obras_en_curso:
		if String(o.get("id", "")) == id:
			return o
	return {}

func obra_en_curso(id: String) -> bool:
	return not obra_de(id).is_empty()

func obra_segundos_restantes(id: String) -> int:
	var o: Dictionary = obra_de(id)
	if o.is_empty():
		return 0
	return maxi(0, int(ceil(float(o["fin"]) - _ahora_patrocinio())))

func obras_huecos_libres() -> int:
	return maxi(0, OBRA_HUECOS - obras_en_curso.size())

func puede_iniciar_obra(id: String) -> bool:
	if not OBRAS_ACTIVAS:
		return false
	if _coste_edificio(id) < 0 or not _edificio_desbloqueado(id):
		return false
	if esta_nivel_maximo(_nivel_edificio(id), _tope_edificio(id)):
		return false
	if obra_en_curso(id):
		return false
	return obras_huecos_libres() > 0

# Cobra las fichas y deja la obra en marcha. El nivel llega al terminar.
func iniciar_obra(id: String) -> bool:
	if not puede_iniciar_obra(id):
		return false
	if not gastar_fichas(_coste_edificio(id)):
		return false
	var espera: float = obra_segundos_para_nivel(_nivel_edificio(id) + 1)
	obras_en_curso.append({"id": id, "fin": _ahora_patrocinio() + espera, "dur": espera})
	emit_signal("obras_actualizadas")
	guardar()
	return true

# Punto de entrada de "mejorar": obra con tiempo, o mejora instantánea de siempre
# si las obras están apagadas.
func _empezar_mejora(id: String) -> bool:
	if OBRAS_ACTIVAS:
		return iniciar_obra(id)
	return _mejorar_edificio(id)

func _completar_obra(id: String) -> void:
	var o: Dictionary = obra_de(id)
	if o.is_empty():
		return
	obras_en_curso.erase(o)
	_aplicar_nivel_edificio(id)
	emit_signal("obras_actualizadas")
	emit_signal("obra_terminada", id)
	guardar()

# Tokens que cuesta terminar ya algo a lo que le quedan "segundos".
func tokens_para_acelerar(segundos: int) -> int:
	if segundos <= ACELERAR_GRATIS_SEGUNDOS:
		return 0
	return maxi(1, int(ceil(float(segundos) / float(ACELERAR_SEGUNDOS_POR_TOKEN))))

func acelerar_obra_con_tokens(id: String) -> bool:
	if not obra_en_curso(id):
		return false
	var coste: int = tokens_para_acelerar(obra_segundos_restantes(id))
	if tokens < coste:
		return false
	if coste > 0:
		tokens -= coste
		emit_signal("tokens_actualizados", tokens)
	_completar_obra(id)
	return true

# ── Vídeos de aceleración: tipo = VIDEO_OBRAS o VIDEO_ENTRENAMIENTOS ──
func videos_acelerar_maximo(tipo: String) -> int:
	return VIDEOS_OBRA_MAXIMOS_DIA if tipo == VIDEO_OBRAS else VIDEOS_ENTRENAMIENTO_MAXIMOS_DIA

func _cooldown_video_acelerar(tipo: String) -> int:
	return VIDEO_OBRA_COOLDOWN_SEGUNDOS if tipo == VIDEO_OBRAS else VIDEO_ENTRENAMIENTO_COOLDOWN_SEGUNDOS

func _ultimo_video_acelerar(tipo: String) -> float:
	return ultimo_video_obra_timestamp if tipo == VIDEO_OBRAS else ultimo_video_entrenamiento_timestamp

func videos_acelerar_vistos_hoy(tipo: String) -> int:
	_verificar_reset_diario_videos()
	return videos_obra_vistos_hoy if tipo == VIDEO_OBRAS else videos_entrenamiento_vistos_hoy

# ¿Se puede ver ahora un vídeo de este tipo? (tope diario Y enfriamiento propios)
func puede_ver_video_acelerar(tipo: String) -> bool:
	if videos_acelerar_vistos_hoy(tipo) >= videos_acelerar_maximo(tipo):
		return false
	var ahora: float = Time.get_unix_time_from_system()
	return ahora - _ultimo_video_acelerar(tipo) >= float(_cooldown_video_acelerar(tipo))

func segundos_para_siguiente_video_acelerar(tipo: String) -> int:
	var ahora: float = Time.get_unix_time_from_system()
	return maxi(0, int(float(_cooldown_video_acelerar(tipo)) - (ahora - _ultimo_video_acelerar(tipo))))

# Un vídeo gasta uno de los vídeos del día DE SU TIPO. No toca los contadores de
# producción ni el ciclo del vídeo "especial": ese es solo de producción.
func _consumir_video_para_acelerar(tipo: String) -> bool:
	if not puede_ver_video_acelerar(tipo):
		return false
	var ahora: float = Time.get_unix_time_from_system()
	if tipo == VIDEO_OBRAS:
		ultimo_video_obra_timestamp = ahora
		videos_obra_vistos_hoy += 1
	else:
		ultimo_video_entrenamiento_timestamp = ahora
		videos_entrenamiento_vistos_hoy += 1
	emit_signal("video_obra_visto")
	return true

func acelerar_obra_con_video(id: String) -> bool:
	var o: Dictionary = obra_de(id)
	if o.is_empty() or not _consumir_video_para_acelerar(VIDEO_OBRAS):
		return false
	o["fin"] = float(o["fin"]) - float(VIDEO_ACELERAR_SEGUNDOS)
	if float(o["fin"]) <= _ahora_patrocinio():
		_completar_obra(id)
	else:
		emit_signal("obras_actualizadas")
		guardar()
	return true

# ── Entrenamientos de jugadores ──
func _nuevo_uid_jugador() -> int:
	var u: int = siguiente_uid_jugador
	siguiente_uid_jugador += 1
	return u

# uid del jugador en esa posición (se le asigna uno si no lo tenía: p. ej. un
# jugador de una partida guardada antes de existir los uid).
func _uid_jugador(indice: int) -> int:
	if indice < 0 or indice >= plantilla.size():
		return -1
	if not plantilla[indice].has("uid"):
		plantilla[indice]["uid"] = _nuevo_uid_jugador()
	return int(plantilla[indice]["uid"])

func indice_jugador_por_uid(uid: int) -> int:
	for i in range(plantilla.size()):
		if int(plantilla[i].get("uid", -1)) == uid:
			return i
	return -1

func entrenamiento_segundos(jugador: Dictionary, nivel_destino: int) -> float:
	var tramo: Dictionary = ENTRENAMIENTO_TRAMOS.get(jugador.get("rareza", "Normal"), ENTRENAMIENTO_TRAMOS["Normal"])
	# Segundos enteros, igual que las obras.
	return maxf(1.0, roundf(float(tramo["base"]) * pow(float(tramo["crecimiento"]), float(nivel_destino - 1))))

func entrenamiento_de(uid: int) -> Dictionary:
	for e in entrenamientos_en_curso:
		if int(e.get("uid", -1)) == uid:
			return e
	return {}

# ¿Este jugador (por posición) está entrenando ahora?
func jugador_entrenando(indice: int) -> bool:
	if indice < 0 or indice >= plantilla.size():
		return false
	return not entrenamiento_de(int(plantilla[indice].get("uid", -1))).is_empty()

func entrenamiento_segundos_restantes(indice: int) -> int:
	if indice < 0 or indice >= plantilla.size():
		return 0
	var e: Dictionary = entrenamiento_de(int(plantilla[indice].get("uid", -1)))
	if e.is_empty():
		return 0
	return maxi(0, int(ceil(float(e["fin"]) - _ahora_patrocinio())))

func entrenamientos_huecos_libres() -> int:
	return maxi(0, ENTRENAMIENTO_HUECOS - entrenamientos_en_curso.size())

func puede_iniciar_entrenamiento(indice: int) -> bool:
	if not ENTRENAMIENTOS_ACTIVOS:
		return false
	if coste_entrenamiento_jugador(indice) < 0 or jugador_entrenando(indice):
		return false
	return entrenamientos_huecos_libres() > 0

func iniciar_entrenamiento(indice: int) -> bool:
	if not puede_iniciar_entrenamiento(indice):
		return false
	if not gastar_fichas(coste_entrenamiento_jugador(indice)):
		return false
	var jugador: Dictionary = plantilla[indice]
	var espera: float = entrenamiento_segundos(jugador, int(jugador["nivel_entrenamiento"]) + 1)
	entrenamientos_en_curso.append({"uid": _uid_jugador(indice), "fin": _ahora_patrocinio() + espera, "dur": espera})
	emit_signal("entrenamientos_actualizados")
	emit_signal("plantilla_actualizada")
	guardar()
	return true

# Sube un nivel de entrenamiento (sin cobrar) y avisa al resto del juego.
func _aplicar_entrenamiento(indice: int) -> void:
	plantilla[indice]["nivel_entrenamiento"] += 1
	emit_signal("plantilla_actualizada")
	emit_signal("overall_actualizado", overall_total())
	guardar()

func _completar_entrenamiento(uid: int) -> void:
	var e: Dictionary = entrenamiento_de(uid)
	if e.is_empty():
		return
	entrenamientos_en_curso.erase(e)
	var indice: int = indice_jugador_por_uid(uid)
	if indice >= 0 and int(plantilla[indice]["nivel_entrenamiento"]) < NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		_aplicar_entrenamiento(indice)
	emit_signal("entrenamientos_actualizados")
	emit_signal("entrenamiento_terminado", uid)
	guardar()

func acelerar_entrenamiento_con_tokens(indice: int) -> bool:
	if not jugador_entrenando(indice):
		return false
	var coste: int = tokens_para_acelerar(entrenamiento_segundos_restantes(indice))
	if tokens < coste:
		return false
	if coste > 0:
		tokens -= coste
		emit_signal("tokens_actualizados", tokens)
	_completar_entrenamiento(int(plantilla[indice]["uid"]))
	return true

func acelerar_entrenamiento_con_video(indice: int) -> bool:
	if not jugador_entrenando(indice):
		return false
	var e: Dictionary = entrenamiento_de(int(plantilla[indice]["uid"]))
	if not _consumir_video_para_acelerar(VIDEO_ENTRENAMIENTOS):
		return false
	e["fin"] = float(e["fin"]) - float(VIDEO_ACELERAR_SEGUNDOS)
	if float(e["fin"]) <= _ahora_patrocinio():
		_completar_entrenamiento(int(e["uid"]))
	else:
		emit_signal("entrenamientos_actualizados")
		guardar()
	return true

# ── Reloj: termina lo que ya toca. Se llama cada segundo, al arrancar y al
# volver de segundo plano. Si el móvil estuvo cerrado, el nivel llega al abrir
# (la producción offline se calcula con los niveles de cuando se cerró). ──
func _procesar_tiempos() -> void:
	if obras_en_curso.is_empty() and entrenamientos_en_curso.is_empty():
		return
	var ahora: float = _ahora_patrocinio()
	for o in obras_en_curso.duplicate():
		if float(o["fin"]) <= ahora:
			_completar_obra(String(o["id"]))
	for e in entrenamientos_en_curso.duplicate():
		if float(e["fin"]) <= ahora:
			_completar_entrenamiento(int(e["uid"]))

# Prestigio: todo vuelve a nivel 1 y la plantilla se vacía, así que lo que
# estuviera en marcha se cancela (sin reembolso).
func _cancelar_tiempos_por_prestigio() -> void:
	obras_en_curso.clear()
	entrenamientos_en_curso.clear()
	emit_signal("obras_actualizadas")
	emit_signal("entrenamientos_actualizados")


# ─────────────────────────────────────────
#  VÍDEOS RECOMPENSADOS — lógica (Bloque 3)
# ─────────────────────────────────────────

# Devuelve la fecha de hoy como texto "AAAA-MM-DD", para comparar días.
func _obtener_fecha_hoy() -> String:
	var dt = Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [dt.year, dt.month, dt.day]

# Si ha cambiado el día desde el último vídeo, resetea el contador diario.
# Se llama SIEMPRE antes de comprobar si se puede ver un vídeo.
func _verificar_reset_diario_videos() -> void:
	var hoy: String = _obtener_fecha_hoy()
	if fecha_ultimo_video_dia != hoy:
		fecha_ultimo_video_dia = hoy
		videos_vistos_hoy      = 0
		videos_obra_vistos_hoy = 0
		videos_entrenamiento_vistos_hoy = 0

# Esto es lo que consulta la UI para saber si el botón "Ver vídeo" debe
# estar activo o desactivado (cooldown Y máximo diario).
func puede_ver_video() -> bool:
	_verificar_reset_diario_videos()
	if videos_vistos_hoy >= VIDEOS_MAXIMOS_DIA:
		return false
	var ahora: float = Time.get_unix_time_from_system()
	if ahora - ultimo_video_timestamp < VIDEO_COOLDOWN_SEGUNDOS:
		return false
	return true

# Para mostrar una cuenta atrás tipo "disponible en 03:24".
func segundos_para_siguiente_video() -> int:
	var ahora: float = Time.get_unix_time_from_system()
	return max(0, int(VIDEO_COOLDOWN_SEGUNDOS - (ahora - ultimo_video_timestamp)))

# Segundos que faltan hasta la medianoche del dispositivo (el momento en
# que _verificar_reset_diario_videos() pone videos_vistos_hoy a 0). Se usa
# para mostrar "vuelve en Xh Xm" cuando se llega a VIDEOS_MAXIMOS_DIA,
# en vez de un bloqueo mudo sin ninguna indicación de cuándo se libera.
func segundos_para_reset_diario() -> int:
	var dt = Time.get_datetime_dict_from_system()
	var segundos_transcurridos_hoy: int = dt.hour * 3600 + dt.minute * 60 + dt.second
	return max(0, 86400 - segundos_transcurridos_hoy)

# Esta es la función que llamarás cuando el vídeo termine de reproducirse.
# En Fase 5 la conectarás al callback "on_reward_earned" de AdMob.
# Por ahora, mientras no hay AdMob integrado, el botón la llama
# directamente y simula que el vídeo se ha visto entero.
func ver_video_recompensado() -> Dictionary:
	if not puede_ver_video():
		return {"exito": false}

	var es_especial: bool = es_siguiente_video_especial()
	var minutos: float = VIDEO_ESPECIAL_RECOMPENSA_MINUTOS if es_especial else VIDEO_RECOMPENSA_MINUTOS
	var fichas_ganadas: float = fichas_por_segundo * minutos * 60.0
	añadir_fichas(fichas_ganadas)

	ultimo_video_timestamp = Time.get_unix_time_from_system()
	videos_vistos_hoy      += 1
	videos_ciclo_especial  = (videos_ciclo_especial + 1) % VIDEOS_POR_CICLO_ESPECIAL

	emit_signal("video_visto", fichas_ganadas)

	return {"exito": true, "fichas_ganadas": fichas_ganadas, "especial": es_especial}


# ¿El próximo vídeo que se vea es el especial del ciclo?
func es_siguiente_video_especial() -> bool:
	return videos_ciclo_especial >= VIDEOS_POR_CICLO_ESPECIAL - 1


# Minutos de producción que dará el próximo vídeo (15 o 45).
func minutos_proximo_video() -> float:
	return VIDEO_ESPECIAL_RECOMPENSA_MINUTOS if es_siguiente_video_especial() else VIDEO_RECOMPENSA_MINUTOS


# ── Doblar ganancias offline ──
# Se llama desde el popup de bienvenida (main.gd). Las fichas offline ya se
# ingresaron en cargar(); doblar = ingresar otra vez la misma cantidad.
# En Fase 5 se conectará al callback "on_reward_earned" de AdMob; por ahora,
# mientras no hay AdMob, simula que el anuncio se ha visto entero.
func puede_doblar_offline(fichas_offline: float) -> bool:
	return fichas_offline > 0.0 and fichas_offline >= fichas_por_segundo * OFFLINE_DOBLE_MINUTOS_MINIMOS * 60.0


func doblar_ganancias_offline(fichas_offline: float) -> bool:
	if not puede_doblar_offline(fichas_offline):
		return false
	añadir_fichas(fichas_offline)
	guardar()
	return true


func boost_activo() -> bool:
	return boost_segundos_restantes > 0


func comprar_boost() -> bool:
	if boost_activo() or tokens < BOOST_COSTE_TOKENS:
		return false
	tokens -= BOOST_COSTE_TOKENS
	boost_segundos_restantes = BOOST_DURACION_SEGUNDOS
	emit_signal("tokens_actualizados", tokens)
	emit_signal("boost_actualizado")
	guardar()
	return true


# ─────────────────────────────────────────
#  LOGROS (Bloque 4) — lógica genérica
# ─────────────────────────────────────────
# Aplica el premio de un hito ya reclamado: añade fichas (fijas o
# escaladas a horas de producción actual) y tokens. Devuelve las fichas
# ganadas, por si la UI quiere mostrarlas en un popup.
func _procesar_hito(hito: Dictionary) -> float:
	var fichas_ganadas: float = 0.0
	if hito.get("fichas", 0.0) > 0.0:
		fichas_ganadas = hito["fichas"]
		añadir_fichas(fichas_ganadas)
	elif hito.get("horas", 0.0) > 0.0:
		fichas_ganadas = fichas_por_segundo * hito["horas"] * 3600.0
		añadir_fichas(fichas_ganadas)
	if hito.get("tokens", 0) > 0:
		tokens += hito["tokens"]
		emit_signal("tokens_actualizados", tokens)
	return fichas_ganadas

# Recorre una tabla de hitos y marca como "disponibles" (listos para
# reclamar) los que se acaban de alcanzar. NO da ningún premio todavía:
# eso solo pasa cuando el jugador pulsa "Reclamar" (ver reclamar_logro).
func _comprobar_hitos(categoria: String, cantidad_actual: int, hitos: Array, disponibles: Array, reclamados: Array) -> void:
	for i in hitos.size():
		if reclamados[i] or disponibles[i]:
			continue
		if cantidad_actual >= hitos[i]["cantidad"]:
			disponibles[i] = true
			emit_signal("logro_disponible", categoria, i, hitos[i]["cantidad"])

func _comprobar_logros_ascensos() -> void:
	_comprobar_hitos("ascensos", ascensos_totales, HITOS_ASCENSOS, hitos_ascensos_disponibles, hitos_ascensos_reclamados)

func _comprobar_logros_trofeos() -> void:
	_comprobar_hitos("trofeos", trofeos, HITOS_TROFEOS, hitos_trofeos_disponibles, hitos_trofeos_reclamados)

# Bloque post-v0.7.1 (parte 5) — Copa y Prestigio
func _comprobar_logros_copa() -> void:
	_comprobar_hitos("copa_trofeos", copa_trofeos_totales, HITOS_COPA_TROFEOS, hitos_copa_trofeos_disponibles, hitos_copa_trofeos_reclamados)

func _comprobar_logros_prestigio() -> void:
	_comprobar_hitos("prestigio", nivel_prestigio, HITOS_PRESTIGIO, hitos_prestigio_disponibles, hitos_prestigio_reclamados)

func _comprobar_logros_fichajes() -> void:
	_comprobar_hitos("fichajes", jugadores_fichados_total, HITOS_FICHAJES, hitos_fichajes_disponibles, hitos_fichajes_reclamados)

# Bloque Logros revisado — Ojeador de Estrellas
func _comprobar_logros_ojeador_estrellas() -> void:
	_comprobar_hitos("ojeador_estrellas", jugadores_estrella_fichados_total, HITOS_OJEADOR_ESTRELLAS, hitos_ojeador_estrellas_disponibles, hitos_ojeador_estrellas_reclamados)

func _comprobar_logros_partidos() -> void:
	_comprobar_hitos("partidos", partidos_totales, HITOS_PARTIDOS, hitos_partidos_disponibles, hitos_partidos_reclamados)

func _comprobar_logros_racha() -> void:
	# Usamos racha_maxima (no racha_actual): un logro de racha no debe
	# perderse solo porque luego el jugador encadene una derrota.
	_comprobar_hitos("racha", racha_maxima, HITOS_RACHA_VICTORIAS, hitos_racha_disponibles, hitos_racha_reclamados)

func _comprobar_logros_login() -> void:
	# Igual que con la racha de victorias: usamos la MEJOR racha de login
	# conseguida, no la actual, para no perder progreso si se rompe la racha.
	_comprobar_hitos("login", racha_login_maxima, HITOS_LOGIN, hitos_login_disponibles, hitos_login_reclamados)

# Bloque Logros revisado — Progreso de Estadio (fusión de las antiguas
# "Estadio" y "Edificios al tope a la vez" en una sola métrica: la suma
# de niveles de los 10 edificios, ver _suma_niveles_estadio()).
func _comprobar_logros_estadio() -> void:
	_comprobar_hitos("estadio_progreso", _suma_niveles_estadio(), HITOS_ESTADIO_PROGRESO, hitos_estadio_progreso_disponibles, hitos_estadio_progreso_reclamados)

# Bloque Logros ampliado (parte 2) — finales de Copa ganadas seguidas
func _comprobar_logros_racha_copa() -> void:
	_comprobar_hitos("racha_copa", copa_racha_finales_maxima, HITOS_RACHA_COPA, hitos_racha_copa_disponibles, hitos_racha_copa_reclamados)

# Suma de los niveles de los 10 edificios de Estadio (0 a 460: 30+30 en
# Gradas Norte/Sur, 50 en cada uno de los otros 8). Usada por el logro
# de "Progreso de Estadio" — reemplaza a la antigua _contar_edificios_max()
# (que contaba cuántos estaban en su tope exacto) porque esta suma da
# feedback de progreso desde el primer nivel subido, no solo al llegar
# al tope de un edificio concreto.
func _suma_niveles_estadio() -> int:
	var suma: int = (gradas_norte_nivel + gradas_sur_nivel + gradas_este_nivel + gradas_oeste_nivel
		+ tienda_nivel + cafeteria_nivel + sala_prensa_nivel)
	if palco_vip_desbloqueado:
		suma += palco_vip_nivel
	if academia_desbloqueada:
		suma += academia_nivel
	if entrenador_desbloqueado:
		suma += entrenador_nivel
	return suma

# Devuelve las 3 listas (tabla de hitos, disponibles, reclamados) de una
# categoría a partir de su nombre. Lo usan reclamar_logro() y la UI para
# no tener que repetir un switch gigante en cada sitio.
func _obtener_tablas_categoria(categoria: String) -> Dictionary:
	match categoria:
		"ascensos":
			return {"hitos": HITOS_ASCENSOS, "disponibles": hitos_ascensos_disponibles, "reclamados": hitos_ascensos_reclamados}
		"trofeos":
			return {"hitos": HITOS_TROFEOS, "disponibles": hitos_trofeos_disponibles, "reclamados": hitos_trofeos_reclamados}
		"fichajes":
			return {"hitos": HITOS_FICHAJES, "disponibles": hitos_fichajes_disponibles, "reclamados": hitos_fichajes_reclamados}
		"ojeador_estrellas":
			return {"hitos": HITOS_OJEADOR_ESTRELLAS, "disponibles": hitos_ojeador_estrellas_disponibles, "reclamados": hitos_ojeador_estrellas_reclamados}
		"partidos":
			return {"hitos": HITOS_PARTIDOS, "disponibles": hitos_partidos_disponibles, "reclamados": hitos_partidos_reclamados}
		"racha":
			return {"hitos": HITOS_RACHA_VICTORIAS, "disponibles": hitos_racha_disponibles, "reclamados": hitos_racha_reclamados}
		"login":
			return {"hitos": HITOS_LOGIN, "disponibles": hitos_login_disponibles, "reclamados": hitos_login_reclamados}
		"estadio_progreso":
			return {"hitos": HITOS_ESTADIO_PROGRESO, "disponibles": hitos_estadio_progreso_disponibles, "reclamados": hitos_estadio_progreso_reclamados}
		"copa_trofeos":
			return {"hitos": HITOS_COPA_TROFEOS, "disponibles": hitos_copa_trofeos_disponibles, "reclamados": hitos_copa_trofeos_reclamados}
		"prestigio":
			return {"hitos": HITOS_PRESTIGIO, "disponibles": hitos_prestigio_disponibles, "reclamados": hitos_prestigio_reclamados}
		"racha_copa":
			return {"hitos": HITOS_RACHA_COPA, "disponibles": hitos_racha_copa_disponibles, "reclamados": hitos_racha_copa_reclamados}
		_:
			return {}

# Esto es lo que llama el botón "¡Reclamar! 🎁" de la UI. Comprueba que el
# hito esté disponible y no reclamado todavía, paga el premio y marca el
# hito como reclamado. Devuelve false si algo no cuadra (por seguridad,
# aunque la UI no debería dejar pulsar el botón si no toca).
func reclamar_logro(categoria: String, indice: int) -> bool:
	var tablas: Dictionary = _obtener_tablas_categoria(categoria)
	if tablas.is_empty():
		return false

	var hitos: Array       = tablas["hitos"]
	var disponibles: Array = tablas["disponibles"]
	var reclamados: Array  = tablas["reclamados"]

	if indice < 0 or indice >= hitos.size():
		return false
	if not disponibles[indice] or reclamados[indice]:
		return false

	disponibles[indice] = false
	reclamados[indice]  = true
	var fichas_ganadas: float = _procesar_hito(hitos[indice])
	emit_signal("logro_alcanzado", categoria, hitos[indice]["cantidad"], fichas_ganadas, hitos[indice].get("tokens", 0))
	guardar()
	return true

# Cuenta cuántos logros están esperando a que el jugador los reclame, en
# TODAS las categorías. Lo usa el banner de aviso en Club.
func contar_logros_disponibles() -> int:
	var total: int = 0
	total += hitos_ascensos_disponibles.count(true)
	total += hitos_trofeos_disponibles.count(true)
	total += hitos_fichajes_disponibles.count(true)
	total += hitos_ojeador_estrellas_disponibles.count(true)
	total += hitos_partidos_disponibles.count(true)
	total += hitos_racha_disponibles.count(true)
	total += hitos_login_disponibles.count(true)
	total += hitos_estadio_progreso_disponibles.count(true)
	total += hitos_copa_trofeos_disponibles.count(true)
	total += hitos_prestigio_disponibles.count(true)
	total += hitos_racha_copa_disponibles.count(true)
	return total


# ─────────────────────────────────────────
#  SIMULACIÓN DE PARTIDOS
# ─────────────────────────────────────────
# Guarda la victoria si supera a la actual: más diferencia de goles y, a
# igualdad, más goles a favor. Si empata en las dos cosas se queda la antigua.
func _registrar_mayor_victoria(rival: String, gf: int, gc: int) -> void:
	if gf <= gc:
		return
	if not mayor_victoria.is_empty():
		var gf_ant: int = int(mayor_victoria.get("gf", 0))
		var gc_ant: int = int(mayor_victoria.get("gc", 0))
		var mejor: bool = (gf - gc) > (gf_ant - gc_ant) or ((gf - gc) == (gf_ant - gc_ant) and gf > gf_ant)
		if not mejor:
			return
	mayor_victoria = {"rival": rival, "gf": gf, "gc": gc}


func simular_partido() -> Dictionary:
	if turno_actual() != "liga":
		return {"error": "no_toca_liga"}
	if jornada_actual >= jornadas_totales():
		return {"error": "temporada_terminada"}

	var indice_rival: int = indice_rival_de_jornada(jornada_actual)
	var rival         = rivales[indice_rival]
	var diferencia    = overall_total() - rival["overall"]
	var prob_victoria = clamp(0.45 + diferencia * PENDIENTE_VICTORIA_LIGA, 0.1, 0.9)
	var tirada        = randf()
	var resultado_texto: String
	var goles_local: int
	var goles_visitante: int

	if tirada < prob_victoria:
		goles_local      = randi_range(1, 4)
		goles_visitante  = randi_range(0, goles_local - 1)
		puntos           += 3
		partidos_ganados += 1
		partidos_ganados_totales += 1
		resultado_texto  = "victoria"
		rival["pp"]      += 1
		racha_actual     += 1
		racha_maxima      = max(racha_maxima, racha_actual)
		racha_victorias_actual += 1
		racha_victorias_maxima  = max(racha_victorias_maxima, racha_victorias_actual)
		_registrar_mayor_victoria(str(rival["nombre"]), goles_local, goles_visitante)
		_comprobar_logros_racha()
	elif tirada < prob_victoria + 0.2:
		goles_local        = randi_range(0, 3)
		goles_visitante    = goles_local
		puntos             += 1
		partidos_empatados += 1
		partidos_empatados_totales += 1
		resultado_texto    = "empate"
		rival["puntos"]    += 1
		rival["pe"]        += 1
		# El empate no corta la racha: cuenta como partido sin perder.
		racha_actual      += 1
		racha_maxima       = max(racha_maxima, racha_actual)
		racha_victorias_actual = 0   # pero sí corta la de victorias
		_comprobar_logros_racha()
	else:
		goles_visitante   = randi_range(1, 4)
		goles_local       = randi_range(0, goles_visitante - 1)
		partidos_perdidos += 1
		partidos_perdidos_totales += 1
		resultado_texto   = "derrota"
		rival["puntos"]   += 3
		rival["pg"]       += 1
		racha_actual       = 0
		racha_victorias_actual = 0

	rival["gf"] += goles_visitante
	rival["gc"] += goles_local
	goles_favor  += goles_local
	goles_contra += goles_visitante
	goles_favor_totales  += goles_local
	goles_contra_totales += goles_visitante
	partidos_totales += 1
	_comprobar_logros_partidos()

	simular_jornada_rivales(indice_rival)
	jornada_actual += 1

	if jornada_actual >= jornadas_totales():
		_calcular_fin_temporada()

	# Bloque 1 (rebalance post-v0.6.0, Opción B): la recompensa fija de
	# tabla ahora suma un extra ligado a la producción actual del Estadio,
	# para que invertir en Estadio también se note en lo que se gana
	# jugando, no solo en el idle pasivo. Rebalance post-v0.7.1: se usa
	# _produccion_efectiva_partido() en vez de fichas_por_segundo directo,
	# para que el bonus no se dispare sin límite si te pasas invirtiendo.
	var recompensa: float = (_obtener_recompensa_partido(resultado_texto) + _produccion_efectiva_partido() * PESO_PRODUCCION_PARTIDO) * FACTOR_PREMIO_PARTIDO_LIGA
	añadir_fichas(recompensa)

	var resultado = {
		"rival":           rival["nombre"],
		"goles_local":     goles_local,
		"goles_visitante": goles_visitante,
		"resultado":       resultado_texto,
		"recompensa":      recompensa,
		"jornada":         jornada_actual
	}
	_avanzar_calendario("G" if resultado_texto == "victoria" else ("E" if resultado_texto == "empate" else "P"))
	emit_signal("partido_jugado", resultado)
	return resultado


func simular_jornada_rivales(indice_rival_jugador: int) -> void:
	var disponibles: Array = []
	for i in range(rivales.size()):
		if i != indice_rival_jugador:
			disponibles.append(i)
	disponibles.shuffle()
	for i in range(0, disponibles.size() - 1, 2):
		_simular_partido_rival(disponibles[i], disponibles[i + 1])


func _simular_partido_rival(idx_local: int, idx_visitante: int) -> void:
	var local     = rivales[idx_local]
	var visitante = rivales[idx_visitante]
	var dif           = local["overall"] - visitante["overall"]
	var prob_victoria = clamp(0.45 + dif * PENDIENTE_VICTORIA_LIGA, 0.1, 0.9)
	var tirada        = randf()
	var goles_local: int
	var goles_visitante: int

	if tirada < prob_victoria:
		goles_local     = randi_range(1, 4)
		goles_visitante = randi_range(0, goles_local - 1)
		local["puntos"] += 3; local["pg"] += 1; visitante["pp"] += 1
	elif tirada < prob_victoria + 0.2:
		goles_local = randi_range(0, 3); goles_visitante = goles_local
		local["puntos"] += 1; visitante["puntos"] += 1
		local["pe"] += 1; visitante["pe"] += 1
	else:
		goles_visitante = randi_range(1, 4)
		goles_local     = randi_range(0, goles_visitante - 1)
		visitante["puntos"] += 3; visitante["pg"] += 1; local["pp"] += 1

	local["gf"] += goles_local;         local["gc"] += goles_visitante
	visitante["gf"] += goles_visitante; visitante["gc"] += goles_local


# Devuelve la clasificación con tu club identificado por "es_jugador":
# true, en vez de tener el texto "Tu Equipo" escrito a fuego. Así el
# nombre puede cambiarse libremente sin romper ninguna comprobación.
func get_clasificacion() -> Array:
	var tabla = []
	tabla.append({
		"nombre": nombre_club_mostrado(), "es_jugador": true, "puntos": puntos,
		"pg": partidos_ganados, "pe": partidos_empatados,
		"pp": partidos_perdidos, "gf": goles_favor, "gc": goles_contra
	})
	for r in rivales:
		tabla.append({
			"nombre": r["nombre"], "es_jugador": false, "puntos": r["puntos"],
			"pg": r["pg"], "pe": r["pe"], "pp": r["pp"],
			"gf": r["gf"], "gc": r["gc"]
		})
	tabla.sort_custom(func(a, b): return a["puntos"] > b["puntos"])
	return tabla


# ─────────────────────────────────────────
#  GUARDADO Y CARGA
# ─────────────────────────────────────────
const RUTA_GUARDADO = "user://savegame.json"

func guardar() -> void:
	var datos = {
		"fichas": fichas, "tokens": tokens,
		"idioma_guardado": idioma_guardado,
		"tutorial_visto": tutorial_visto,
		"gradas_norte_nivel": gradas_norte_nivel, "gradas_sur_nivel": gradas_sur_nivel,
		"gradas_este_nivel": gradas_este_nivel,   "gradas_oeste_nivel": gradas_oeste_nivel,
		"tienda_nivel": tienda_nivel,
		"cafeteria_nivel": cafeteria_nivel, "sala_prensa_nivel": sala_prensa_nivel,
		"palco_vip_nivel": palco_vip_nivel, "academia_nivel": academia_nivel,
		"palco_vip_desbloqueado": palco_vip_desbloqueado,
		"academia_desbloqueada": academia_desbloqueada,
		"entrenador_nivel": entrenador_nivel,
		"entrenador_desbloqueado": entrenador_desbloqueado,
		"entrenador_comprado_alguna_vez": entrenador_comprado_alguna_vez,
		"jugadores_normal_fichados_total":    jugadores_normal_fichados_total,
		"jugadores_destacado_fichados_total": jugadores_destacado_fichados_total,
		"jugadores_estrella_fichados_total":  jugadores_estrella_fichados_total,
		"overall_equipo": overall_equipo, "nivel_division": nivel_division,
		"temporada": temporada, "jornada_actual": jornada_actual,
		"puntos": puntos, "partidos_ganados": partidos_ganados,
		"partidos_empatados": partidos_empatados, "partidos_perdidos": partidos_perdidos,
		"goles_favor": goles_favor, "goles_contra": goles_contra,
		"rivales": rivales, "mercado_jugadores": mercado_jugadores,
		"mercado_premium": mercado_premium,
		"tiempo_ultima_rotacion": tiempo_ultima_rotacion,
		"tiempo_ultima_rotacion_premium": tiempo_ultima_rotacion_premium,
		"hueco_extra_premium_comprado": hueco_extra_premium_comprado,
		"rotaciones_premium_sin_destacado": rotaciones_premium_sin_destacado,
		"tiempo_cierre": Time.get_unix_time_from_system(),
		"racha_actual":             racha_actual,
		"racha_maxima":             racha_maxima,
		"racha_victorias_actual":   racha_victorias_actual,
		"racha_victorias_maxima":   racha_victorias_maxima,
		"mayor_victoria":           mayor_victoria,
		"ultima_temporada":         ultima_temporada,
		"ascensos_totales":         ascensos_totales,
		"descensos_totales":        descensos_totales,
		"trofeos":                  trofeos,
		"mejor_division_alcanzada": mejor_division_alcanzada,
		"mejor_division_ciclo":     mejor_division_ciclo,
		"partidos_totales":         partidos_totales,
		"ultimo_video_timestamp":   ultimo_video_timestamp,
		"videos_vistos_hoy":        videos_vistos_hoy,
		"videos_obra_vistos_hoy":   videos_obra_vistos_hoy,
		"ultimo_video_obra_timestamp": ultimo_video_obra_timestamp,
		"videos_entrenamiento_vistos_hoy": videos_entrenamiento_vistos_hoy,
		"ultimo_video_entrenamiento_timestamp": ultimo_video_entrenamiento_timestamp,
		"fecha_ultimo_video_dia":   fecha_ultimo_video_dia,
		"videos_ciclo_especial":    videos_ciclo_especial,
		"boost_segundos_restantes": boost_segundos_restantes,
		# Bloque 4 — Club
		"club_nombre":               club_nombre,
		"nombre_cambiado_gratis":    nombre_cambiado_gratis,
		"jugadores_fichados_total":  jugadores_fichados_total,
		"fecha_ultimo_login":        fecha_ultimo_login,
		"racha_login_actual":        racha_login_actual,
		"racha_login_maxima":        racha_login_maxima,
		"hitos_ascensos_disponibles": hitos_ascensos_disponibles,
		"hitos_ascensos_reclamados":  hitos_ascensos_reclamados,
		"hitos_fichajes_disponibles": hitos_fichajes_disponibles,
		"hitos_fichajes_reclamados":  hitos_fichajes_reclamados,
		"hitos_ojeador_estrellas_disponibles": hitos_ojeador_estrellas_disponibles,
		"hitos_ojeador_estrellas_reclamados":  hitos_ojeador_estrellas_reclamados,
		"hitos_partidos_disponibles": hitos_partidos_disponibles,
		"hitos_partidos_reclamados":  hitos_partidos_reclamados,
		"hitos_racha_disponibles":    hitos_racha_disponibles,
		"hitos_racha_reclamados":     hitos_racha_reclamados,
		"hitos_login_disponibles":    hitos_login_disponibles,
		"hitos_login_reclamados":     hitos_login_reclamados,
		"hitos_estadio_progreso_disponibles": hitos_estadio_progreso_disponibles,
		"hitos_estadio_progreso_reclamados":  hitos_estadio_progreso_reclamados,
		# Bloque 4.5 — Trofeos
		"hitos_trofeos_disponibles": hitos_trofeos_disponibles,
		"hitos_trofeos_reclamados":  hitos_trofeos_reclamados,
		# Bloque post-v0.7.1 (parte 5) — Copa y Prestigio (logros)
		"hitos_copa_trofeos_disponibles": hitos_copa_trofeos_disponibles,
		"hitos_copa_trofeos_reclamados":  hitos_copa_trofeos_reclamados,
		"hitos_prestigio_disponibles":    hitos_prestigio_disponibles,
		"hitos_prestigio_reclamados":     hitos_prestigio_reclamados,
		# Bloque Logros ampliado (parte 2) — racha de Copa
		"copa_racha_finales_actual":  copa_racha_finales_actual,
		"copa_racha_finales_maxima":  copa_racha_finales_maxima,
		"hitos_racha_copa_disponibles": hitos_racha_copa_disponibles,
		"hitos_racha_copa_reclamados":  hitos_racha_copa_reclamados,
		# Bloque 2 — Prestigio
		"nivel_prestigio":     nivel_prestigio,
		"ha_sido_campeon_max": ha_sido_campeon_max,
		# Bloque 3 — Plantilla-lite
		"plantilla": plantilla,
		# Bloque post-v0.7.1 — Copa/Champions
		"copa_rondas_totales":  copa_rondas_totales,
		"copa_ronda_actual":    copa_ronda_actual,
		"copa_decidida":        copa_decidida,
		"copa_rival_actual":    copa_rival_actual,
		"copa_trofeos_totales": copa_trofeos_totales,
		"calendario_temporada": calendario_temporada,
		"indice_calendario":    indice_calendario,
		"resultados_calendario": resultados_calendario,
		# Bloque post-v0.7.1 (parte 2) — estadísticas detalladas Liga/Copa
		"partidos_ganados_totales":   partidos_ganados_totales,
		"partidos_empatados_totales": partidos_empatados_totales,
		"partidos_perdidos_totales":  partidos_perdidos_totales,
		"goles_favor_totales":        goles_favor_totales,
		"goles_contra_totales":       goles_contra_totales,
		"copa_rondas_ganadas_temporada": copa_rondas_ganadas_temporada,
		"copa_goles_favor_temporada":    copa_goles_favor_temporada,
		"copa_goles_contra_temporada":   copa_goles_contra_temporada,
		"copa_partidos_totales":        copa_partidos_totales,
		"copa_rondas_ganadas_totales":  copa_rondas_ganadas_totales,
		"copa_rondas_perdidas_totales": copa_rondas_perdidas_totales,
		"copa_goles_favor_totales":     copa_goles_favor_totales,
		"copa_goles_contra_totales":    copa_goles_contra_totales,
		"copa_historial_temporada":     copa_historial_temporada,
		# Fase 5 — Tienda
		"fecha_primera_apertura":     fecha_primera_apertura,
		"lote_gratis_reclamado":      lote_gratis_reclamado,
		"patrocinio_activo_id":       patrocinio_activo_id,
		"patrocinio_activo_inicio":   patrocinio_activo_inicio,
		"patrocinio_tiempo_max_visto": patrocinio_tiempo_max_visto,
		# Obras y entrenamientos con tiempo
		"obras_en_curso":             obras_en_curso,
		"entrenamientos_en_curso":    entrenamientos_en_curso,
		"siguiente_uid_jugador":      siguiente_uid_jugador,
		"pack_inicio_comprado":       pack_inicio_comprado,
		"oferta_id":                  oferta_id,
		"oferta_fin_timestamp":       oferta_fin_timestamp,
		"oferta_compras_restantes":   oferta_compras_restantes,
		"oferta_ultima_fin":          oferta_ultima_fin,
		"ofertas_usadas":             ofertas_usadas,
		"oferta_ascenso_max_division": oferta_ascenso_max_division,
	}
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(datos))
	archivo.close()


func cargar() -> void:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	var texto   = archivo.get_as_text()
	archivo.close()
	var datos = JSON.parse_string(texto)
	if datos == null:
		return

	fichas                          = datos.get("fichas", 0.0)
	tokens                          = datos.get("tokens", 0)
	idioma_guardado                 = datos.get("idioma_guardado", "")
	tutorial_visto                  = datos.get("tutorial_visto", {})
	gradas_norte_nivel              = datos.get("gradas_norte_nivel", 1)
	gradas_sur_nivel                = datos.get("gradas_sur_nivel", 1)
	gradas_este_nivel               = datos.get("gradas_este_nivel", 1)
	gradas_oeste_nivel              = datos.get("gradas_oeste_nivel", 1)
	tienda_nivel                    = datos.get("tienda_nivel", 1)
	cafeteria_nivel                 = datos.get("cafeteria_nivel", 1)
	sala_prensa_nivel               = datos.get("sala_prensa_nivel", 1)
	palco_vip_nivel                 = datos.get("palco_vip_nivel", 1)
	academia_nivel                  = datos.get("academia_nivel", 1)
	palco_vip_desbloqueado          = datos.get("palco_vip_desbloqueado", false)
	academia_desbloqueada           = datos.get("academia_desbloqueada", false)
	entrenador_nivel                = datos.get("entrenador_nivel", 1)
	entrenador_desbloqueado         = datos.get("entrenador_desbloqueado", false)
	# Partidas antiguas: si ya lo tienes desbloqueado, cuenta como comprado.
	entrenador_comprado_alguna_vez  = datos.get("entrenador_comprado_alguna_vez", entrenador_desbloqueado)
	jugadores_normal_fichados_total    = datos.get("jugadores_normal_fichados_total", 0)
	jugadores_destacado_fichados_total = datos.get("jugadores_destacado_fichados_total", 0)
	jugadores_estrella_fichados_total  = datos.get("jugadores_estrella_fichados_total", 0)
	overall_equipo                  = datos.get("overall_equipo", 45)
	nivel_division                  = datos.get("nivel_division", 1)
	temporada                       = datos.get("temporada", 1)
	jornada_actual                  = datos.get("jornada_actual", 0)
	puntos                          = datos.get("puntos", 0)
	partidos_ganados                = datos.get("partidos_ganados", 0)
	partidos_empatados              = datos.get("partidos_empatados", 0)
	partidos_perdidos               = datos.get("partidos_perdidos", 0)
	goles_favor                     = datos.get("goles_favor", 0)
	goles_contra                    = datos.get("goles_contra", 0)
	rivales                         = datos.get("rivales", [])
	mercado_jugadores               = datos.get("mercado_jugadores", [])
	mercado_premium                 = datos.get("mercado_premium", [])
	tiempo_ultima_rotacion          = datos.get("tiempo_ultima_rotacion", 0.0)
	tiempo_ultima_rotacion_premium  = datos.get("tiempo_ultima_rotacion_premium", 0.0)
	hueco_extra_premium_comprado    = bool(datos.get("hueco_extra_premium_comprado", false))
	rotaciones_premium_sin_destacado = int(datos.get("rotaciones_premium_sin_destacado", 0))
	racha_actual                    = datos.get("racha_actual", 0)
	racha_maxima                    = datos.get("racha_maxima", 0)
	racha_victorias_actual          = datos.get("racha_victorias_actual", 0)
	racha_victorias_maxima          = datos.get("racha_victorias_maxima", 0)
	mayor_victoria                  = datos.get("mayor_victoria", {})
	ultima_temporada                = datos.get("ultima_temporada", {})
	ascensos_totales                = datos.get("ascensos_totales", 0)
	descensos_totales               = datos.get("descensos_totales", 0)
	trofeos                         = datos.get("trofeos", 0)
	mejor_division_alcanzada        = datos.get("mejor_division_alcanzada", nivel_division)
	mejor_division_ciclo            = datos.get("mejor_division_ciclo", nivel_division)
	partidos_totales                = datos.get("partidos_totales", 0)
	ultimo_video_timestamp          = datos.get("ultimo_video_timestamp", 0.0)
	videos_vistos_hoy               = datos.get("videos_vistos_hoy", 0)
	videos_obra_vistos_hoy          = int(datos.get("videos_obra_vistos_hoy", 0))
	ultimo_video_obra_timestamp     = datos.get("ultimo_video_obra_timestamp", 0.0)
	videos_entrenamiento_vistos_hoy = int(datos.get("videos_entrenamiento_vistos_hoy", 0))
	ultimo_video_entrenamiento_timestamp = datos.get("ultimo_video_entrenamiento_timestamp", 0.0)
	fecha_ultimo_video_dia          = datos.get("fecha_ultimo_video_dia", "")
	videos_ciclo_especial           = clampi(int(datos.get("videos_ciclo_especial", 0)), 0, VIDEOS_POR_CICLO_ESPECIAL - 1)
	boost_segundos_restantes        = int(datos.get("boost_segundos_restantes", 0))

	# Bloque 4 — Club (con valores por defecto para saves antiguos que no
	# tienen todavía estos campos). Ojo: si tu save anterior ya tenía un
	# hito marcado como "reclamado" con el sistema viejo (el que pagaba
	# solo), aquí se sigue leyendo como reclamado = ya pagado, así que no
	# se vuelve a cobrar dos veces.
	club_nombre                = datos.get("club_nombre", "Tu Club")
	nombre_cambiado_gratis     = datos.get("nombre_cambiado_gratis", false)
	jugadores_fichados_total   = datos.get("jugadores_fichados_total", 0)
	fecha_ultimo_login         = datos.get("fecha_ultimo_login", "")
	racha_login_actual         = datos.get("racha_login_actual", 0)
	racha_login_maxima         = datos.get("racha_login_maxima", 0)

	hitos_ascensos_disponibles = datos.get("hitos_ascensos_disponibles", [false, false, false, false, false, false, false, false, false])
	hitos_ascensos_reclamados  = datos.get("hitos_ascensos_reclamados", [false, false, false, false, false, false, false, false, false])
	hitos_fichajes_disponibles = datos.get("hitos_fichajes_disponibles", [false, false, false, false, false, false])
	hitos_fichajes_reclamados  = datos.get("hitos_fichajes_reclamados", [false, false, false, false, false, false])
	hitos_ojeador_estrellas_disponibles = datos.get("hitos_ojeador_estrellas_disponibles", [false, false, false, false, false])
	hitos_ojeador_estrellas_reclamados  = datos.get("hitos_ojeador_estrellas_reclamados", [false, false, false, false, false])
	hitos_partidos_disponibles = datos.get("hitos_partidos_disponibles", [false, false, false, false, false, false])
	hitos_partidos_reclamados  = datos.get("hitos_partidos_reclamados", [false, false, false, false, false, false])
	# Bloque 4.5: tabla de racha ampliada de 3 a 4 hitos (5/10/20/50).
	# Sin migración especial — si vienes de un save de antes de este
	# cambio, borra user://savegame.json antes de probar.
	hitos_racha_disponibles    = datos.get("hitos_racha_disponibles", [false, false, false, false, false])
	hitos_racha_reclamados     = datos.get("hitos_racha_reclamados", [false, false, false, false, false])
	hitos_login_disponibles    = datos.get("hitos_login_disponibles", [false, false, false, false, false, false, false])
	hitos_login_reclamados     = datos.get("hitos_login_reclamados", [false, false, false, false, false, false, false])
	# Bloque Logros revisado: categoría fusionada, save antiguo no la
	# tiene todavía (empieza en blanco, no se migra desde las 2 tablas
	# viejas por decisión expresa — se juega desde savegame nuevo).
	hitos_estadio_progreso_disponibles = datos.get("hitos_estadio_progreso_disponibles", [false, false, false, false, false])
	hitos_estadio_progreso_reclamados  = datos.get("hitos_estadio_progreso_reclamados", [false, false, false, false, false])

	# Bloque 4.5 — Trofeos (categoría nueva, no existe en saves antiguos)
	hitos_trofeos_disponibles = datos.get("hitos_trofeos_disponibles", [false, false, false, false, false, false, false, false])
	hitos_trofeos_reclamados  = datos.get("hitos_trofeos_reclamados", [false, false, false, false, false, false, false, false])

	# Bloque post-v0.7.1 (parte 5) — Copa y Prestigio (logros, categorías nuevas)
	hitos_copa_trofeos_disponibles = datos.get("hitos_copa_trofeos_disponibles", [false, false, false, false, false])
	hitos_copa_trofeos_reclamados  = datos.get("hitos_copa_trofeos_reclamados", [false, false, false, false, false])
	hitos_prestigio_disponibles    = datos.get("hitos_prestigio_disponibles", [false, false, false, false, false])
	hitos_prestigio_reclamados     = datos.get("hitos_prestigio_reclamados", [false, false, false, false, false])

	# Bloque Logros ampliado (parte 2) — racha de Copa
	copa_racha_finales_actual = datos.get("copa_racha_finales_actual", 0)
	copa_racha_finales_maxima = datos.get("copa_racha_finales_maxima", 0)
	hitos_racha_copa_disponibles = datos.get("hitos_racha_copa_disponibles", [false, false, false, false])
	hitos_racha_copa_reclamados  = datos.get("hitos_racha_copa_reclamados", [false, false, false, false])

	# Bloque 2 — Prestigio (no existe en saves antiguos)
	nivel_prestigio     = datos.get("nivel_prestigio", 0)
	ha_sido_campeon_max = datos.get("ha_sido_campeon_max", false)

	# Bloque 3 — Plantilla-lite (no existe en saves antiguos)
	plantilla = datos.get("plantilla", [])
	for j in plantilla:
		if not j.has("precio_pagado"):
			j["precio_pagado"] = 0.0  # saves de antes de este campo: sin reembolso al vender
		if not j.has("fecha_fichaje_timestamp"):
			j["fecha_fichaje_timestamp"] = 0.0  # saves de antes del cooldown: ya vendibles de inmediato
		if not j.has("mejora_efectiva"):
			j["mejora_efectiva"] = j.get("mejora", 0)  # saves antiguos: se comportan como antes

	# Bloque post-v0.7.1 — Copa/Champions (no existe en saves antiguos;
	# se regenera solo en _ready() si calendario_temporada sale vacío)
	copa_rondas_totales  = datos.get("copa_rondas_totales", 0)
	copa_ronda_actual    = datos.get("copa_ronda_actual", 0)
	copa_decidida        = datos.get("copa_decidida", false)
	copa_rival_actual    = datos.get("copa_rival_actual", {})
	copa_trofeos_totales = datos.get("copa_trofeos_totales", 0)
	calendario_temporada = datos.get("calendario_temporada", [])
	indice_calendario    = int(datos.get("indice_calendario", 0))
	resultados_calendario = datos.get("resultados_calendario", [])

	# Bloque post-v0.7.1 (parte 2) — estadísticas detalladas Liga/Copa
	# (no existen en saves antiguos, empiezan de 0 según lo acordado)
	partidos_ganados_totales   = datos.get("partidos_ganados_totales", 0)
	partidos_empatados_totales = datos.get("partidos_empatados_totales", 0)
	partidos_perdidos_totales  = datos.get("partidos_perdidos_totales", 0)
	goles_favor_totales        = datos.get("goles_favor_totales", 0)
	goles_contra_totales       = datos.get("goles_contra_totales", 0)
	copa_rondas_ganadas_temporada = datos.get("copa_rondas_ganadas_temporada", 0)
	copa_goles_favor_temporada    = datos.get("copa_goles_favor_temporada", 0)
	copa_goles_contra_temporada   = datos.get("copa_goles_contra_temporada", 0)
	copa_partidos_totales        = datos.get("copa_partidos_totales", 0)
	copa_rondas_ganadas_totales  = datos.get("copa_rondas_ganadas_totales", 0)
	copa_rondas_perdidas_totales = datos.get("copa_rondas_perdidas_totales", 0)
	copa_goles_favor_totales     = datos.get("copa_goles_favor_totales", 0)
	copa_goles_contra_totales    = datos.get("copa_goles_contra_totales", 0)
	copa_historial_temporada     = datos.get("copa_historial_temporada", [])

	# Fase 5 — Tienda. Si el save no trae fecha de primera apertura, queda en
	# -1.0 y _ready() la fija a "ahora" (se trata como partida nueva).
	fecha_primera_apertura      = float(datos.get("fecha_primera_apertura", -1.0))
	lote_gratis_reclamado       = datos.get("lote_gratis_reclamado", false)
	patrocinio_activo_id            = datos.get("patrocinio_activo_id", "")
	patrocinio_activo_inicio        = datos.get("patrocinio_activo_inicio", 0.0)
	patrocinio_tiempo_max_visto     = datos.get("patrocinio_tiempo_max_visto", 0.0)
	obras_en_curso                  = datos.get("obras_en_curso", [])
	entrenamientos_en_curso         = datos.get("entrenamientos_en_curso", [])
	siguiente_uid_jugador           = int(datos.get("siguiente_uid_jugador", 1))
	pack_inicio_comprado        = datos.get("pack_inicio_comprado", false)
	oferta_id                   = datos.get("oferta_id", "")
	oferta_fin_timestamp        = float(datos.get("oferta_fin_timestamp", 0.0))
	oferta_compras_restantes    = int(datos.get("oferta_compras_restantes", 0))
	oferta_ultima_fin           = float(datos.get("oferta_ultima_fin", 0.0))
	ofertas_usadas              = datos.get("ofertas_usadas", {})
	oferta_ascenso_max_division = int(datos.get("oferta_ascenso_max_division", 0))

	for r in rivales:
		if not r.has("pg"): r["pg"] = 0
		if not r.has("pe"): r["pe"] = 0
		if not r.has("pp"): r["pp"] = 0
		if not r.has("gf"): r["gf"] = 0
		if not r.has("gc"): r["gc"] = 0

	# Migración del mercado premium: saves de antes del coste dual no
	# tienen "precio_fichas". Esto sí se mantiene aunque borres el save
	# de prueba, por si algún día hay un save real de antes de este cambio.
	for j in mercado_premium:
		if not j.has("mejora") or j.get("precio_tokens", 1) < 1:
			var diferencia: int = max(1, j.get("overall", overall_equipo) - overall_equipo)
			j["mejora"]         = max(2, int(diferencia / 3.0))
			j["precio_tokens"]  = _calcular_tokens_premium(overall_equipo)
		if not j.has("precio_fichas"):
			j["precio_fichas"] = _calcular_precio_fichas_premium(j.get("overall", overall_equipo), j["mejora"])

	var tiempo_cierre: float = datos.get("tiempo_cierre", 0.0)
	if tiempo_cierre > 0:
		var ahora: float          = Time.get_unix_time_from_system()
		var segundos_reales: int  = maxi(0, int(ahora - tiempo_cierre))
		var segundos_offline: int = int(ahora - tiempo_cierre)
		const MAX_OFFLINE_SEGUNDOS: int = 8 * 3600
		segundos_offline = min(segundos_offline, MAX_OFFLINE_SEGUNDOS)
		if segundos_offline > 60:
			recalcular_produccion()
			var fichas_offline: float = fichas_por_segundo * segundos_offline
			# Boost ×2 en tiempo real: extra solo durante los segundos de boost
			# que quedaban al cerrar, siempre dentro del tope offline.
			if boost_segundos_restantes > 0:
				var segundos_con_boost: int = mini(boost_segundos_restantes, segundos_offline)
				fichas_offline += fichas_por_segundo * segundos_con_boost * (BOOST_MULTIPLICADOR - 1.0)
			añadir_fichas(fichas_offline)
			offline_fichas_pendientes   = fichas_offline
			offline_segundos_pendientes = segundos_offline
			emit_signal("offline_earnings_recibidas", fichas_offline, segundos_offline)
		# El boost gasta el tiempo real que el juego estuvo cerrado (haya o no
		# ganancias offline que mostrar).
		boost_segundos_restantes = maxi(0, boost_segundos_restantes - segundos_reales)

	# Obras y entrenamientos que terminaron mientras el juego estaba cerrado: llegan
	# ahora, DESPUÉS del cálculo offline (que va con los niveles de cuando se cerró).
	_procesar_tiempos()
