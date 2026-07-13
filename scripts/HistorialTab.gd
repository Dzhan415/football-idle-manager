# scripts/HistorialTab.gd
extends Control
# ── Temporada actual ──────────────────────────────────────────────────────────
@onready var lbl_temporada    : Label = %ValTemporada
@onready var lbl_division     : Label = %ValDivision
@onready var lbl_puntos       : Label = %ValPuntos
@onready var lbl_ganados      : Label = %ValGanados
@onready var lbl_empatados    : Label = %ValEmpatados
@onready var lbl_perdidos     : Label = %ValPerdidos
@onready var lbl_gf           : Label = %ValGF
@onready var lbl_gc           : Label = %ValGC
@onready var lbl_racha_actual : Label = %ValRachaActual
# ── Historial total ───────────────────────────────────────────────────────────
@onready var lbl_partidos_tot : Label = %ValPartidosTotales
@onready var lbl_trofeos      : Label = %ValTrofeos
@onready var lbl_ascensos     : Label = %ValAscensos
@onready var lbl_descensos    : Label = %ValDescensos
@onready var lbl_mejor_div    : Label = %ValMejorDivision
@onready var lbl_racha_max    : Label = %ValRachaMaxima

func _ready() -> void:
	GameManager.partido_jugado.connect(_on_partido_jugado)
	GameManager.temporada_finalizada.connect(_on_temporada_finalizada)
	# Bloque post-v0.7.0 — el Prestigio resetea nivel_division, puntos,
	# racha_actual, etc., así que esta pestaña también tiene que refrescarse
	# cuando se prestigia, o se queda mostrando la temporada de antes del reset.
	GameManager.prestigio_realizado.connect(_on_prestigio_realizado)
	actualizar_ui()

func actualizar_ui() -> void:
	lbl_temporada.text    = "T%d" % GameManager.temporada
	lbl_division.text     = GameManager.get_nombre_division()
	lbl_puntos.text       = str(GameManager.puntos)
	lbl_ganados.text      = str(GameManager.partidos_ganados)
	lbl_empatados.text    = str(GameManager.partidos_empatados)
	lbl_perdidos.text     = str(GameManager.partidos_perdidos)
	lbl_gf.text           = str(GameManager.goles_favor)
	lbl_gc.text           = str(GameManager.goles_contra)
	# BUG 5 — Antes mostraba "-" cuando no había racha activa; ahora
	# muestra "0 victorias" para que sea consistente con el resto de contadores.
	if GameManager.racha_actual > 0:
		lbl_racha_actual.text = "%d victorias" % GameManager.racha_actual
	else:
		lbl_racha_actual.text = "0 victorias"
	lbl_partidos_tot.text = str(GameManager.partidos_totales)
	lbl_trofeos.text      = str(GameManager.trofeos)
	lbl_ascensos.text     = str(GameManager.ascensos_totales)
	lbl_descensos.text    = str(GameManager.descensos_totales)
	# BUG post-Bloque 5 — antes esto llamaba a una fórmula local
	# (_nombre_division) calculada para 15 divisiones (5 tiers), nunca
	# actualizada cuando el juego pasó a 21 divisiones (7 tiers). Se
	# sustituye por la función pública de GameManager, que sí conoce la
	# estructura real de divisiones y no puede quedarse desactualizada
	# dos veces (solo hay una fórmula, no dos copias).
	lbl_mejor_div.text    = GameManager.nombre_division_por_nivel(GameManager.mejor_division_alcanzada)
	lbl_racha_max.text    = str(GameManager.racha_maxima)

func _on_partido_jugado(_datos: Dictionary) -> void:
	actualizar_ui()

func _on_temporada_finalizada(_pos: int, _total: int, _fichas: float, _tokens: int, _resultado: String) -> void:
	actualizar_ui()

func _on_prestigio_realizado(_nuevo_nivel: int) -> void:
	actualizar_ui()
