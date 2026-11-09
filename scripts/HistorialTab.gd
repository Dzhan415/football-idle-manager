extends Control
# ── Temporada actual — Liga ───────────────────────────────────────────────────
@onready var lbl_temporada    : Label = %ValTemporada
@onready var lbl_division     : Label = %ValDivision
@onready var lbl_puntos       : Label = %ValPuntos
@onready var lbl_ganados      : Label = %ValGanados
@onready var lbl_empatados    : Label = %ValEmpatados
@onready var lbl_perdidos     : Label = %ValPerdidos
@onready var lbl_gf           : Label = %ValGF
@onready var lbl_gc           : Label = %ValGC
@onready var lbl_racha_actual : Label = %ValRachaActual
# ── Temporada actual — Copa ───────────────────────────────────────────────────
@onready var lbl_copa_ronda_actual       : Label = %ValCopaRondaActual
@onready var lbl_copa_rondas_ganadas_tmp : Label = %ValCopaRondasGanadasTemporada
@onready var lbl_copa_gf_tmp             : Label = %ValCopaGFTemporada
@onready var lbl_copa_gc_tmp             : Label = %ValCopaGCTemporada
# ── Historial total — Liga ────────────────────────────────────────────────────
@onready var lbl_partidos_tot : Label = %ValPartidosTotales
@onready var lbl_pg_totales   : Label = %ValPGTotales
@onready var lbl_pe_totales   : Label = %ValPETotales
@onready var lbl_pp_totales   : Label = %ValPPTotales
@onready var lbl_gf_totales   : Label = %ValGFTotales
@onready var lbl_gc_totales   : Label = %ValGCTotales
@onready var lbl_trofeos      : Label = %ValTrofeos
@onready var lbl_ascensos     : Label = %ValAscensos
@onready var lbl_descensos    : Label = %ValDescensos
@onready var lbl_mejor_div    : Label = %ValMejorDivision
@onready var lbl_racha_max    : Label = %ValRachaMaxima
# ── Historial total — Copa ────────────────────────────────────────────────────
@onready var lbl_copa_trofeos            : Label = %ValCopaTrofeos
@onready var lbl_copa_partidos_tot       : Label = %ValCopaPartidosTotales
@onready var lbl_copa_rondas_ganadas_tot : Label = %ValCopaRondasGanadasTotales
@onready var lbl_copa_rondas_perdidas_tot: Label = %ValCopaRondasPerdidasTotales
@onready var lbl_copa_gf_tot             : Label = %ValCopaGFTotales
@onready var lbl_copa_gc_tot             : Label = %ValCopaGCTotales

# ── Labels estáticos (títulos y etiquetas de la izquierda de cada fila) ──────
# Antes tenían el texto fijo en el .tscn; ahora nacen vacíos ahí y los
# rellena _aplicar_textos_estaticos(), traducidos y reactivos al cambio de
# idioma en caliente (mismo patrón que AjustesTab.gd).
@onready var lbl_titulo_temporada          : Label = $ScrollContainer/VBoxContainer/TituloTemporada
@onready var lbl_subtitulo_temporada_liga  : Label = $ScrollContainer/VBoxContainer/SubtituloTemporadaLiga
@onready var lbl_label_temporada           : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelTemporada
@onready var lbl_label_division            : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelDivision
@onready var lbl_label_puntos              : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelPuntos
@onready var lbl_label_ganados             : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelGanados
@onready var lbl_label_empatados           : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelEmpatados
@onready var lbl_label_perdidos            : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelPerdidos
@onready var lbl_label_gf                  : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelGF
@onready var lbl_label_gc                  : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelGC
@onready var lbl_label_racha               : Label = $ScrollContainer/VBoxContainer/PanelTemporada/MarginContainer/GridTemporada/LabelRacha
@onready var lbl_subtitulo_temporada_copa  : Label = $ScrollContainer/VBoxContainer/SubtituloTemporadaCopa
@onready var lbl_label_copa_ronda_actual                  : Label = $ScrollContainer/VBoxContainer/PanelTemporadaCopa/MarginContainer/GridTemporadaCopa/LabelCopaRondaActual
@onready var lbl_label_copa_rondas_ganadas_temporada       : Label = $ScrollContainer/VBoxContainer/PanelTemporadaCopa/MarginContainer/GridTemporadaCopa/LabelCopaRondasGanadasTemporada
@onready var lbl_label_copa_gf_temporada                  : Label = $ScrollContainer/VBoxContainer/PanelTemporadaCopa/MarginContainer/GridTemporadaCopa/LabelCopaGFTemporada
@onready var lbl_label_copa_gc_temporada                  : Label = $ScrollContainer/VBoxContainer/PanelTemporadaCopa/MarginContainer/GridTemporadaCopa/LabelCopaGCTemporada
@onready var lbl_titulo_historial          : Label = $ScrollContainer/VBoxContainer/TituloHistorial
@onready var lbl_subtitulo_historial_liga  : Label = $ScrollContainer/VBoxContainer/SubtituloHistorialLiga
@onready var lbl_partidos_totales_label    : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/PartidosTotales
@onready var lbl_label_pg_totales          : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelPGTotales
@onready var lbl_label_pe_totales          : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelPETotales
@onready var lbl_label_pp_totales          : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelPPTotales
@onready var lbl_label_gf_totales          : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelGFTotales
@onready var lbl_label_gc_totales          : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelGCTotales
@onready var lbl_label_trofeos             : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelTrofeos
@onready var lbl_label_ascensos            : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelAscensos
@onready var lbl_label_descensos           : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelDescensos
@onready var lbl_label_mejor_division      : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelMejorDivision
@onready var lbl_label_racha_maxima        : Label = $ScrollContainer/VBoxContainer/PanelHistorial/MarginContainer/GridHistorial/LabelRachaMaxima
@onready var lbl_subtitulo_historial_copa  : Label = $ScrollContainer/VBoxContainer/SubtituloHistorialCopa
@onready var lbl_label_copa_trofeos                  : Label = $ScrollContainer/VBoxContainer/PanelCopa/MarginContainer/GridCopa/LabelCopaTrofeos
@onready var lbl_label_copa_partidos_totales          : Label = $ScrollContainer/VBoxContainer/PanelCopa/MarginContainer/GridCopa/LabelCopaPartidosTotales
@onready var lbl_label_copa_rondas_ganadas_totales    : Label = $ScrollContainer/VBoxContainer/PanelCopa/MarginContainer/GridCopa/LabelCopaRondasGanadasTotales
@onready var lbl_label_copa_rondas_perdidas_totales   : Label = $ScrollContainer/VBoxContainer/PanelCopa/MarginContainer/GridCopa/LabelCopaRondasPerdidasTotales
@onready var lbl_label_copa_gf_totales                : Label = $ScrollContainer/VBoxContainer/PanelCopa/MarginContainer/GridCopa/LabelCopaGFTotales
@onready var lbl_label_copa_gc_totales                : Label = $ScrollContainer/VBoxContainer/PanelCopa/MarginContainer/GridCopa/LabelCopaGCTotales


func _ready() -> void:
	_ajustar_diseno()
	GameManager.partido_jugado.connect(_on_partido_jugado)
	GameManager.temporada_finalizada.connect(_on_temporada_finalizada)
	GameManager.prestigio_realizado.connect(_on_prestigio_realizado)
	GameManager.copa_partido_jugado.connect(_on_copa_partido_jugado)
	GameManager.idioma_cambiado.connect(_on_idioma_cambiado)
	_aplicar_textos_estaticos()


# Ajustes de diseño hechos por código para no tocar la escena (.tscn):
#  - margen alrededor de todo el contenido (antes tocaba los bordes),
#  - títulos con la tipografía y colores del resto del juego,
#  - tablas de datos: la etiqueta ocupa el espacio libre y el valor queda
#    pegado a la derecha (antes el valor se pegaba a la etiqueta:
#    "Partidos empatados 0"), con más aire entre filas.
func _ajustar_diseno() -> void:
	var scroll: ScrollContainer = $ScrollContainer
	var vbox: VBoxContainer = $ScrollContainer/VBoxContainer
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Ui.mover_a_margen(vbox, scroll)
	vbox.add_theme_constant_override("separation", Ui.SEPARACION)

	for titulo: Label in [lbl_titulo_temporada, lbl_titulo_historial]:
		titulo.add_theme_font_override("font", Ui.FUENTE_TITULOS)
		titulo.add_theme_font_size_override("font_size", Ui.FUENTE_TITULO)
		titulo.add_theme_color_override("font_color", Ui.COLOR_DORADO)
	for sub: Label in [lbl_subtitulo_temporada_liga, lbl_subtitulo_temporada_copa,
			lbl_subtitulo_historial_liga, lbl_subtitulo_historial_copa]:
		sub.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
		sub.add_theme_color_override("font_color", Color(0.62, 0.92, 0.70))

	for grid: GridContainer in vbox.find_children("*", "GridContainer", true, false):
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 10)
		var hijos: Array[Node] = grid.get_children()
		for i in range(hijos.size()):
			var etiqueta := hijos[i] as Label
			if etiqueta == null:
				continue
			if i % 2 == 0:
				etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				etiqueta.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
			else:
				etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				etiqueta.size_flags_horizontal = Control.SIZE_SHRINK_END


# Pone (o vuelve a poner, tras un cambio de idioma) los textos fijos de
# títulos y etiquetas. Al final llama a actualizar_ui() porque varios
# VALORES dinámicos (división, ronda de Copa, racha con tr_n) también
# dependen del idioma, no solo las etiquetas de la izquierda.
func _aplicar_textos_estaticos() -> void:
	lbl_titulo_temporada.text         = tr("HISTORIAL_TITULO_TEMPORADA")
	lbl_subtitulo_temporada_liga.text = tr("HISTORIAL_SUBTITULO_LIGA")
	lbl_label_temporada.text          = tr("HISTORIAL_LABEL_TEMPORADA")
	lbl_label_division.text           = tr("HISTORIAL_LABEL_DIVISION")
	lbl_label_puntos.text             = tr("HISTORIAL_LABEL_PUNTOS")
	lbl_label_ganados.text            = tr("HISTORIAL_LABEL_GANADOS")
	lbl_label_empatados.text          = tr("HISTORIAL_LABEL_EMPATADOS")
	lbl_label_perdidos.text           = tr("HISTORIAL_LABEL_PERDIDOS")
	lbl_label_gf.text                 = tr("HISTORIAL_LABEL_GF")
	lbl_label_gc.text                 = tr("HISTORIAL_LABEL_GC")
	lbl_label_racha.text              = tr("HISTORIAL_LABEL_RACHA_ACTUAL")
	lbl_subtitulo_temporada_copa.text = tr("HISTORIAL_SUBTITULO_COPA")
	lbl_label_copa_ronda_actual.text                = tr("HISTORIAL_LABEL_COPA_RONDA_ACTUAL")
	lbl_label_copa_rondas_ganadas_temporada.text    = tr("HISTORIAL_LABEL_COPA_RONDAS_GANADAS_TMP")
	lbl_label_copa_gf_temporada.text   = tr("HISTORIAL_LABEL_COPA_GF_TMP")
	lbl_label_copa_gc_temporada.text   = tr("HISTORIAL_LABEL_COPA_GC_TMP")
	lbl_titulo_historial.text         = tr("HISTORIAL_TITULO_HISTORIAL")
	lbl_subtitulo_historial_liga.text = tr("HISTORIAL_SUBTITULO_LIGA")
	lbl_partidos_totales_label.text   = tr("HISTORIAL_LABEL_PARTIDOS_TOTALES")
	lbl_label_pg_totales.text         = tr("HISTORIAL_LABEL_PG_TOTALES")
	lbl_label_pe_totales.text         = tr("HISTORIAL_LABEL_PE_TOTALES")
	lbl_label_pp_totales.text         = tr("HISTORIAL_LABEL_PP_TOTALES")
	lbl_label_gf_totales.text         = tr("HISTORIAL_LABEL_GF_TOTALES")
	lbl_label_gc_totales.text         = tr("HISTORIAL_LABEL_GC_TOTALES")
	lbl_label_trofeos.text            = tr("HISTORIAL_LABEL_TROFEOS")
	lbl_label_ascensos.text           = tr("HISTORIAL_LABEL_ASCENSOS")
	lbl_label_descensos.text          = tr("HISTORIAL_LABEL_DESCENSOS")
	lbl_label_mejor_division.text     = tr("HISTORIAL_LABEL_MEJOR_DIVISION")
	lbl_label_racha_maxima.text       = tr("HISTORIAL_LABEL_RACHA_MAXIMA")
	lbl_subtitulo_historial_copa.text = tr("HISTORIAL_SUBTITULO_COPA")
	lbl_label_copa_trofeos.text                 = tr("HISTORIAL_LABEL_COPA_TROFEOS")
	lbl_label_copa_partidos_totales.text        = tr("HISTORIAL_LABEL_COPA_PARTIDOS_TOTALES")
	lbl_label_copa_rondas_ganadas_totales.text  = tr("HISTORIAL_LABEL_COPA_RONDAS_GANADAS_TOT")
	lbl_label_copa_rondas_perdidas_totales.text = tr("HISTORIAL_LABEL_COPA_RONDAS_PERDIDAS_TOT")
	lbl_label_copa_gf_totales.text    = tr("HISTORIAL_LABEL_COPA_GF_TOTALES")
	lbl_label_copa_gc_totales.text    = tr("HISTORIAL_LABEL_COPA_GC_TOTALES")
	actualizar_ui()


func actualizar_ui() -> void:
	_actualizar_temporada_liga()
	_actualizar_temporada_copa()
	_actualizar_historial_liga()
	_actualizar_historial_copa()

func _actualizar_temporada_liga() -> void:
	lbl_temporada.text    = tr("HISTORIAL_TEMPORADA_FORMATO").format({"n": GameManager.temporada})
	lbl_division.text     = GameManager.get_nombre_division()
	lbl_puntos.text       = str(GameManager.puntos)
	lbl_ganados.text      = str(GameManager.partidos_ganados)
	lbl_empatados.text    = str(GameManager.partidos_empatados)
	lbl_perdidos.text     = str(GameManager.partidos_perdidos)
	lbl_gf.text           = str(GameManager.goles_favor)
	lbl_gc.text           = str(GameManager.goles_contra)
	# tr_n() elige la clave singular o plural según las reglas de plural del
	# idioma actual y el valor de n (0 -> plural en es/en/pt, 1 -> singular).
	lbl_racha_actual.text = tr_n(
		"HISTORIAL_RACHA_VICTORIAS", "HISTORIAL_RACHA_VICTORIAS_PLURAL", GameManager.racha_actual
	).format({"n": GameManager.racha_actual})

# Aparte porque tiene varios estados posibles (todavía bloqueada / bracket
# sin generar / en curso), a diferencia del resto de campos que son un
# simple número.
func _actualizar_temporada_copa() -> void:
	if GameManager.nivel_prestigio < 1:
		lbl_copa_ronda_actual.text = tr("HISTORIAL_COPA_BLOQUEADA")
	elif GameManager.copa_rondas_totales <= 0:
		lbl_copa_ronda_actual.text = tr("HISTORIAL_COPA_GENERANDO")
	else:
		var nombre_ronda: String = GameManager.nombre_ronda_copa(
			GameManager.copa_ronda_actual, GameManager.copa_rondas_totales
		)
		if GameManager.copa_decidida:
			lbl_copa_ronda_actual.text = tr("HISTORIAL_COPA_RONDA_DECIDIDA").format({"ronda": nombre_ronda})
		else:
			lbl_copa_ronda_actual.text = nombre_ronda

	lbl_copa_rondas_ganadas_tmp.text = str(GameManager.copa_rondas_ganadas_temporada)
	lbl_copa_gf_tmp.text             = str(GameManager.copa_goles_favor_temporada)
	lbl_copa_gc_tmp.text             = str(GameManager.copa_goles_contra_temporada)

func _actualizar_historial_liga() -> void:
	lbl_partidos_tot.text = str(GameManager.partidos_totales)
	lbl_pg_totales.text   = str(GameManager.partidos_ganados_totales)
	lbl_pe_totales.text   = str(GameManager.partidos_empatados_totales)
	lbl_pp_totales.text   = str(GameManager.partidos_perdidos_totales)
	lbl_gf_totales.text   = str(GameManager.goles_favor_totales)
	lbl_gc_totales.text   = str(GameManager.goles_contra_totales)
	lbl_trofeos.text      = str(GameManager.trofeos)
	lbl_ascensos.text     = str(GameManager.ascensos_totales)
	lbl_descensos.text    = str(GameManager.descensos_totales)
	lbl_mejor_div.text    = GameManager.nombre_division_por_nivel(GameManager.mejor_division_alcanzada)
	lbl_racha_max.text    = str(GameManager.racha_maxima)

func _actualizar_historial_copa() -> void:
	lbl_copa_trofeos.text             = str(GameManager.copa_trofeos_totales)
	lbl_copa_partidos_tot.text        = str(GameManager.copa_partidos_totales)
	lbl_copa_rondas_ganadas_tot.text  = str(GameManager.copa_rondas_ganadas_totales)
	lbl_copa_rondas_perdidas_tot.text = str(GameManager.copa_rondas_perdidas_totales)
	lbl_copa_gf_tot.text              = str(GameManager.copa_goles_favor_totales)
	lbl_copa_gc_tot.text              = str(GameManager.copa_goles_contra_totales)

func _on_partido_jugado(_datos: Dictionary) -> void:
	actualizar_ui()

func _on_temporada_finalizada(_pos: int, _total: int, _fichas: float, _tokens: int, _resultado: String) -> void:
	actualizar_ui()

func _on_prestigio_realizado(_nuevo_nivel: int) -> void:
	actualizar_ui()

func _on_copa_partido_jugado(_resultado: Dictionary) -> void:
	actualizar_ui()

# Igual que en AjustesTab.gd: cualquier cambio de idioma (incluido el que
# provoca el propio jugador) vuelve a pintar esta pestaña al momento.
func _on_idioma_cambiado(_nuevo_idioma: String) -> void:
	_aplicar_textos_estaticos()
