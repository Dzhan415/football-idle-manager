extends PanelContainer

# Bloque post-v0.7.1 — Copa/Champions. Pestaña gemela de LigaTab.gd:
# mismo patrón ($VBoxContainer/... construido en la escena, estilo y
# refrescos añadidos por código), pero para el bracket de eliminación
# directa en vez de la tabla de puntos.
# Atajo cuando toca Liga: Partidos.gd cambia a esa página.
signal pedir_vista(clave: String)

@onready var _vbox: VBoxContainer = $VBoxContainer
@onready var ronda_label: Label     = $VBoxContainer/RondaLabel
@onready var rival_label: Label     = $VBoxContainer/RivalLabel
@onready var jugar_button: Button   = $VBoxContainer/JugarButton
@onready var resultado_label: Label = $VBoxContainer/ResultadoLabel

var _popup_fin: PanelContainer = null

# Recuerda el último resultado jugado (en bruto, con "ronda_indice" y
# "rondas_totales", no ya traducido) para poder repintar resultado_label
# si el jugador cambia de idioma después de jugar — ver
# _actualizar_resultado_label(), llamada tanto desde aquí como desde
# _aplicar_textos_estaticos().
var _ultimo_resultado: Dictionary = {}

# Bloque post-v0.7.1 (parte 4) — llaves visuales: una fila con una tarjeta
# por ronda de la edición actual, construida por código (no existe en la
# escena, se añade aquí en _ready(), igual que el header de "CLASIFICACIÓN"
# que LigaTab añade por código sobre su GridContainer).
var bracket_container: Container = null

const RUTA_TROFEO: String = "res://assets/images/trophy.png"

func _ready() -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)

	# Margen de pantalla y scroll (antes el contenido tocaba los bordes).
	Ui.mover_a_scroll(_vbox, self)
	_vbox.add_theme_constant_override("separation", Ui.SEPARACION)
	ronda_label.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
	ronda_label.add_theme_color_override("font_color", Ui.COLOR_DORADO)
	rival_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resultado_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_crear_bracket_container()

	jugar_button.pressed.connect(_on_jugar_pressed)
	GameManager.copa_partido_jugado.connect(_on_copa_partido_jugado)
	# Cuando se juega un partido de Liga desde la otra pestaña, aquí hay
	# que refrescar por si el turno ha pasado a ser de Copa.
	GameManager.partido_jugado.connect(func(_r): _actualizar_ui())
	GameManager.copa_desbloqueada.connect(_on_copa_desbloqueada)
	GameManager.temporada_finalizada.connect(func(_p, _t, _f, _tok, _r): _actualizar_ui())
	GameManager.prestigio_realizado.connect(func(_n):
		resultado_label.text = ""
		_actualizar_ui()
	)
	GameManager.idioma_cambiado.connect(_on_idioma_cambiado)
	# Sin esto, al pulsar "Nueva Temporada" en Liga esta pestaña se quedaba
	# con el bracket y el estado de la edición anterior hasta que se jugaba
	# el primer partido de Liga (que es lo que SÍ refrescaba, vía la señal
	# partido_jugado de arriba). temporada_iniciada se dispara justo al
	# arrancar la temporada nueva, así que ya no hace falta esperar a eso.
	GameManager.temporada_iniciada.connect(func():
		_ultimo_resultado = {}
		resultado_label.text = ""
		_actualizar_ui()
	)

	_aplicar_textos_estaticos()

# Textos fijos (el botón) y, de paso, los valores dinámicos que también
# dependen del idioma (título, estado del rival, bracket) — mismo patrón
# que HistorialTab.gd y AjustesTab.gd.
func _aplicar_textos_estaticos() -> void:
	jugar_button.text = tr("COPA_BOTON_JUGAR")
	_actualizar_ui()
	_actualizar_resultado_label()

func _on_idioma_cambiado(_nuevo_idioma: String) -> void:
	_aplicar_textos_estaticos()

# Crea el HBoxContainer de las llaves visuales y lo coloca justo debajo de
# RivalLabel (por encima del botón de jugar).
func _crear_bracket_container() -> void:
	# HFlowContainer: si las rondas no caben en una fila (pantalla estrecha),
	# las tarjetas pasan a la línea siguiente en vez de salirse de la pantalla.
	var flujo := HFlowContainer.new()
	flujo.add_theme_constant_override("h_separation", 8)
	flujo.add_theme_constant_override("v_separation", 8)
	flujo.alignment = FlowContainer.ALIGNMENT_CENTER
	bracket_container = flujo
	bracket_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vbox: VBoxContainer = _vbox
	vbox.add_child(bracket_container)
	vbox.move_child(bracket_container, rival_label.get_index() + 1)

# La Copa ya no es una pestaña: vive dentro de Partidos (Partidos.gd), que
# muestra u oculta su selector según si ya se ha prestigiado alguna vez.

func _on_copa_desbloqueada() -> void:
	_actualizar_ui()

func _on_jugar_pressed() -> void:
	if GameManager.turno_actual() != "copa" or GameManager.copa_decidida:
		pedir_vista.emit("liga")
		return
	var resultado: Dictionary = GameManager.jugar_partido_copa()
	if resultado.has("error"):
		_actualizar_ui()

func _on_copa_partido_jugado(resultado: Dictionary) -> void:
	_ultimo_resultado = resultado
	_actualizar_resultado_label()
	_actualizar_ui()
	if resultado["gano"] and resultado.get("es_final", false):
		_mostrar_popup_campeon(resultado.get("tokens_ganados", 0))

# Reconstruye resultado_label.text a partir de _ultimo_resultado. Separada
# de _on_copa_partido_jugado() para poder llamarla también desde
# _aplicar_textos_estaticos() cuando cambia el idioma, sin tener que volver
# a jugar el partido — nombre_ronda_copa() se llama AQUÍ (al pintar), no al
# jugar, para que ya salga en el idioma que toque en cada momento.
func _actualizar_resultado_label() -> void:
	if _ultimo_resultado.is_empty():
		return

	var emoji: String = "🏆" if _ultimo_resultado["gano"] else "😞"
	var marcador: String = "%d-%d" % [_ultimo_resultado.get("goles_favor", 0), _ultimo_resultado.get("goles_contra", 0)]
	if _ultimo_resultado.get("fue_penaltis", false):
		marcador += " " + tr("COPA_SUFIJO_PENALTIS")

	var nombre_ronda: String = GameManager.nombre_ronda_copa(_ultimo_resultado["ronda_indice"], _ultimo_resultado["rondas_totales"])
	var resultado_texto: String = tr("COPA_VICTORIA") if _ultimo_resultado["gano"] else tr("COPA_ELIMINADO")
	var texto: String = tr("COPA_RESULTADO_LINEA").format({
		"emoji":     emoji,
		"ronda":     nombre_ronda,
		"rival":     _ultimo_resultado["rival"],
		"resultado": resultado_texto,
		"marcador":  marcador
	})
	if _ultimo_resultado.has("recompensa"):
		texto += " | 💵 +%s" % Utilidades.formatear_numero(_ultimo_resultado["recompensa"])

	resultado_label.text = texto

func _actualizar_ui() -> void:
	if GameManager.nivel_prestigio < 1:
		return

	var toca_copa: bool = GameManager.turno_actual() == "copa"
	# Si no es su turno (o la Copa ya está decidida), el botón lleva a la Liga.
	if toca_copa and not GameManager.copa_decidida:
		jugar_button.text = tr("COPA_BOTON_JUGAR")
	else:
		jugar_button.text = tr("COMUN_IR_A_LIGA")
	jugar_button.disabled = false

	ronda_label.text = tr("COPA_TITULO")

	if GameManager.copa_rondas_totales <= 0:
		rival_label.text = tr("COPA_GENERANDO")
		_construir_bracket()
		return

	if GameManager.copa_decidida:
		rival_label.text = tr("COPA_DECIDIDA")
	elif toca_copa:
		rival_label.text = tr("COPA_TU_TURNO")
	else:
		rival_label.text = tr("COPA_TURNO_LIGA")

	_construir_bracket()

# ─────────────────────────────────────────────────────────────────────────
#  Llaves visuales — una tarjeta por ronda de la edición actual
# ─────────────────────────────────────────────────────────────────────────
func _construir_bracket() -> void:
	for child in bracket_container.get_children():
		child.queue_free()

	if GameManager.copa_rondas_totales <= 0:
		return

	for i in GameManager.copa_rondas_totales:
		var es_final: bool      = i == GameManager.copa_rondas_totales - 1
		var entrada: Dictionary = _buscar_entrada_historial(i)
		bracket_container.add_child(_crear_tarjeta_ronda(i, es_final, entrada))

func _buscar_entrada_historial(indice_ronda: int) -> Dictionary:
	for e in GameManager.copa_historial_temporada:
		if e.get("ronda_indice", -1) == indice_ronda:
			return e
	return {}

# Icono reutilizable: trofeo (Final) o emoji de respaldo. custom_minimum_size
# + EXPAND_IGNORE_SIZE, mismo patrón que ya usan las demás pestañas para
# iconos de tamaño fijo.
func _crear_icono_trofeo(tamano: Vector2, color: Color) -> TextureRect:
	var icon = TextureRect.new()
	icon.texture             = load(RUTA_TROFEO)
	icon.custom_minimum_size = tamano
	icon.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.modulate            = color
	return icon

func _crear_tarjeta_ronda(indice_ronda: int, es_final: bool, entrada: Dictionary) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(96, 84)

	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.content_margin_left   = 6
	style.content_margin_right  = 6
	style.content_margin_top    = 6
	style.content_margin_bottom = 6

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)

	var nombre_ronda: String = GameManager.nombre_ronda_copa(indice_ronda, GameManager.copa_rondas_totales)

	if not entrada.is_empty():
		# ── Ronda ya jugada esta edición: ganada o perdida ──────────────────
		var gano: bool = entrada.get("gano", false)
		style.bg_color = Color(0.10, 0.45, 0.20, 0.9) if gano else Color(0.55, 0.12, 0.12, 0.9)

		if es_final and gano:
			vbox.add_child(_crear_icono_trofeo(Vector2(30, 30), Color(1, 0.84, 0, 1)))
		else:
			var emoji_lbl = Label.new()
			emoji_lbl.text = "✅" if gano else "❌"
			emoji_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(emoji_lbl)

		var ronda_lbl = Label.new()
		ronda_lbl.text = nombre_ronda
		ronda_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ronda_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_MINI)
		vbox.add_child(ronda_lbl)

		var marcador_lbl = Label.new()
		marcador_lbl.text = "%d-%d" % [entrada.get("goles_favor", 0), entrada.get("goles_contra", 0)]
		if entrada.get("fue_penaltis", false):
			marcador_lbl.text += " " + tr("COPA_MARCADOR_ABREV_PENALES")
		marcador_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marcador_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_MINI)
		vbox.add_child(marcador_lbl)

		panel.tooltip_text = tr("COPA_TOOLTIP_VS").format({"rival": entrada.get("rival", "?")})

	elif indice_ronda == GameManager.copa_ronda_actual and not GameManager.copa_decidida:
		# ── Ronda en curso, todavía sin jugar ───────────────────────────────
		style.bg_color = Color(0.10, 0.30, 0.55, 0.9)

		if es_final:
			vbox.add_child(_crear_icono_trofeo(Vector2(30, 30), Color(1, 1, 1, 0.7)))
		else:
			var emoji_lbl = Label.new()
			emoji_lbl.text = "⚔️"
			emoji_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(emoji_lbl)

		var ronda_lbl = Label.new()
		ronda_lbl.text = nombre_ronda
		ronda_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ronda_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_MINI)
		vbox.add_child(ronda_lbl)

		if not GameManager.copa_rival_actual.is_empty():
			panel.tooltip_text = tr("COPA_TOOLTIP_VS").format({"rival": GameManager.copa_rival_actual.get("nombre", "?")})
		else:
			panel.tooltip_text = tr("COPA_RIVAL_POR_SORTEAR")

	else:
		# ── Ronda futura, todavía bloqueada ─────────────────────────────────
		style.bg_color = Color(1, 1, 1, 0.06)

		if es_final:
			vbox.add_child(_crear_icono_trofeo(Vector2(30, 30), Color(0.5, 0.5, 0.5, 0.6)))
		else:
			var emoji_lbl = Label.new()
			emoji_lbl.text = "🔒"
			emoji_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(emoji_lbl)

		var ronda_lbl = Label.new()
		ronda_lbl.text = nombre_ronda
		ronda_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ronda_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_MINI)
		ronda_lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		vbox.add_child(ronda_lbl)

	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(vbox)
	return panel

func _mostrar_popup_campeon(tokens_ganados: int) -> void:
	if _popup_fin:
		_popup_fin.queue_free()

	_popup_fin = PanelContainer.new()
	_popup_fin.set_anchors_preset(Control.PRESET_FULL_RECT)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)

	var trophy = TextureRect.new()
	trophy.texture               = load(RUTA_TROFEO)
	trophy.custom_minimum_size   = Vector2(110, 110)
	trophy.expand_mode           = TextureRect.EXPAND_IGNORE_SIZE
	trophy.stretch_mode          = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(trophy)

	var titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.text = tr("COPA_POPUP_TITULO")
	titulo.add_theme_font_size_override("font_size", Ui.FUENTE_TITULO_GRANDE)
	titulo.add_theme_color_override("font_color", Color("#F4C430"))
	vbox.add_child(titulo)

	var tokens_hbox = HBoxContainer.new()
	tokens_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tokens_hbox.add_theme_constant_override("separation", 10)

	var tokens_lbl = Label.new()
	tokens_lbl.text = "+%d" % tokens_ganados
	tokens_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	tokens_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
	tokens_hbox.add_child(tokens_lbl)

	var coin_img = TextureRect.new()
	coin_img.texture             = load("res://assets/images/coin_gold.png")
	coin_img.custom_minimum_size = Vector2(Ui.ICONO_TOKEN_PEQUENO, Ui.ICONO_TOKEN_PEQUENO)
	coin_img.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	coin_img.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tokens_hbox.add_child(coin_img)

	vbox.add_child(tokens_hbox)

	var btn = Button.new()
	btn.text                  = tr("COMUN_CERRAR")
	btn.custom_minimum_size   = Vector2(260, 0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func():
		_popup_fin.queue_free()
		_popup_fin = null
	)
	vbox.add_child(btn)

	_popup_fin.add_child(vbox)
	add_child(_popup_fin)

	# Celebración al ganar la copa (ver Confeti.gd). Igual que en LigaTab: va
	# después de montar todo para que el confeti sea el último hijo.
	Confeti.celebrar_campeon(_popup_fin, trophy, titulo)
