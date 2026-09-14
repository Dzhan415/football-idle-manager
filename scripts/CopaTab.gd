# scripts/CopaTab.gd
extends PanelContainer

# Bloque post-v0.7.1 — Copa/Champions. Pestaña gemela de LigaTab.gd:
# mismo patrón ($VBoxContainer/... construido en la escena, estilo y
# refrescos añadidos por código), pero para el bracket de eliminación
# directa en vez de la tabla de puntos.
@onready var ronda_label: Label     = $VBoxContainer/RondaLabel
@onready var rival_label: Label     = $VBoxContainer/RivalLabel
@onready var jugar_button: Button   = $VBoxContainer/JugarButton
@onready var resultado_label: Label = $VBoxContainer/ResultadoLabel

var _popup_fin: PanelContainer = null

# Bloque post-v0.7.1 (parte 4) — llaves visuales: una fila con una tarjeta
# por ronda de la edición actual, construida por código (no existe en la
# escena, se añade aquí en _ready(), igual que el header de "CLASIFICACIÓN"
# que LigaTab añade por código sobre su GridContainer).
var bracket_container: HBoxContainer = null

const RUTA_TROFEO: String = "res://assets/images/trophy.png"

func _ready() -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	style.set_corner_radius_all(8)
	style.content_margin_left   = 12
	style.content_margin_right  = 12
	style.content_margin_top    = 8
	style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", style)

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

	_actualizar_visibilidad_pestaña()
	_actualizar_ui()

# Crea el HBoxContainer de las llaves visuales y lo coloca justo debajo de
# RivalLabel (por encima del botón de jugar).
func _crear_bracket_container() -> void:
	bracket_container = HBoxContainer.new()
	bracket_container.add_theme_constant_override("separation", 8)
	bracket_container.alignment = BoxContainer.ALIGNMENT_CENTER
	bracket_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vbox: VBoxContainer = $VBoxContainer
	vbox.add_child(bracket_container)
	vbox.move_child(bracket_container, rival_label.get_index() + 1)

# Oculta/muestra esta pestaña en el TabContainer según si ya se ha
# prestigiado alguna vez. Se hace aquí (no en Main.gd) porque el propio
# nodo Copa ya sabe cuál es su índice dentro de su padre.
func _actualizar_visibilidad_pestaña() -> void:
	var tab_container = get_parent()
	if tab_container and tab_container.has_method("set_tab_hidden"):
		tab_container.set_tab_hidden(get_index(), GameManager.nivel_prestigio < 1)

func _on_copa_desbloqueada() -> void:
	_actualizar_visibilidad_pestaña()
	_actualizar_ui()

func _on_jugar_pressed() -> void:
	var resultado: Dictionary = GameManager.jugar_partido_copa()
	if resultado.has("error"):
		_actualizar_ui()

func _on_copa_partido_jugado(resultado: Dictionary) -> void:
	var emoji: String = "🏆" if resultado["gano"] else "😞"
	var marcador: String = "%d-%d" % [resultado.get("goles_favor", 0), resultado.get("goles_contra", 0)]
	if resultado.get("fue_penaltis", false):
		marcador += " (penaltis)"

	var texto: String = "%s %s vs %s — %s (%s)" % [
		emoji, resultado["ronda"], resultado["rival"],
		"¡Victoria!" if resultado["gano"] else "Eliminado",
		marcador
	]
	if resultado.has("recompensa"):
		texto += " | 💵 +%s" % GameManager.formatear_numero(resultado["recompensa"])

	resultado_label.text = texto
	_actualizar_ui()
	if resultado["gano"] and resultado.get("es_final", false):
		_mostrar_popup_campeon(resultado.get("tokens_ganados", 0))

func _actualizar_ui() -> void:
	if GameManager.nivel_prestigio < 1:
		return

	var toca_copa: bool = GameManager.turno_actual() == "copa"
	jugar_button.disabled = not toca_copa or GameManager.copa_decidida

	if GameManager.copa_rondas_totales <= 0:
		ronda_label.text = "Copa"
		rival_label.text = "Se genera al empezar la temporada"
		_construir_bracket()
		return

	ronda_label.text = "Copa"

	if GameManager.copa_decidida:
		rival_label.text = "Edición decidida — vuelve la próxima temporada"
	elif toca_copa:
		rival_label.text = "Toca jugar esta ronda"
	else:
		rival_label.text = "Ahora toca Liga — vuelve cuando te toque Copa"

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
	panel.custom_minimum_size = Vector2(92, 74)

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
		ronda_lbl.add_theme_font_size_override("font_size", 12)
		vbox.add_child(ronda_lbl)

		var marcador_lbl = Label.new()
		marcador_lbl.text = "%d-%d" % [entrada.get("goles_favor", 0), entrada.get("goles_contra", 0)]
		if entrada.get("fue_penaltis", false):
			marcador_lbl.text += " (p)"
		marcador_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marcador_lbl.add_theme_font_size_override("font_size", 11)
		vbox.add_child(marcador_lbl)

		panel.tooltip_text = "vs %s" % entrada.get("rival", "?")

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
		ronda_lbl.add_theme_font_size_override("font_size", 12)
		vbox.add_child(ronda_lbl)

		if not GameManager.copa_rival_actual.is_empty():
			panel.tooltip_text = "vs %s" % GameManager.copa_rival_actual.get("nombre", "?")
		else:
			panel.tooltip_text = "Rival por sortear"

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
		ronda_lbl.add_theme_font_size_override("font_size", 12)
		ronda_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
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
	trophy.custom_minimum_size   = Vector2(96, 96)
	trophy.stretch_mode          = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(trophy)

	var titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.text = "¡CAMPEÓN DE COPA!"
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", Color("#F4C430"))
	vbox.add_child(titulo)

	var tokens_hbox = HBoxContainer.new()
	tokens_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tokens_hbox.add_theme_constant_override("separation", 10)

	var tokens_lbl = Label.new()
	tokens_lbl.text = "+%d" % tokens_ganados
	tokens_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	tokens_lbl.add_theme_font_size_override("font_size", 18)
	tokens_hbox.add_child(tokens_lbl)

	var coin_img = TextureRect.new()
	coin_img.texture             = load("res://assets/images/coin_gold.png")
	coin_img.custom_minimum_size = Vector2(22, 22)
	coin_img.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tokens_hbox.add_child(coin_img)

	vbox.add_child(tokens_hbox)

	var btn = Button.new()
	btn.text                  = "Cerrar"
	btn.custom_minimum_size   = Vector2(220, 52)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func():
		_popup_fin.queue_free()
		_popup_fin = null
	)
	vbox.add_child(btn)

	_popup_fin.add_child(vbox)
	add_child(_popup_fin)
