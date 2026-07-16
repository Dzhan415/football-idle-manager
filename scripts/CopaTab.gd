# scripts/CopaTab.gd
extends PanelContainer

@onready var ronda_label: Label     = $VBoxContainer/RondaLabel
@onready var rival_label: Label     = $VBoxContainer/RivalLabel
@onready var jugar_button: Button   = $VBoxContainer/JugarButton
@onready var resultado_label: Label = $VBoxContainer/ResultadoLabel

var _popup_fin: PanelContainer = null

func _ready() -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	style.set_corner_radius_all(8)
	style.content_margin_left   = 12
	style.content_margin_right  = 12
	style.content_margin_top    = 8
	style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", style)

	jugar_button.pressed.connect(_on_jugar_pressed)
	GameManager.copa_partido_jugado.connect(_on_copa_partido_jugado)
	# Cuando se juega un partido de Liga desde la otra pestaña, aquí hay
	# que refrescar por si el turno ha pasado a ser de Copa.
	GameManager.partido_jugado.connect(func(_r): _actualizar_ui())
	GameManager.copa_desbloqueada.connect(_on_copa_desbloqueada)
	GameManager.temporada_finalizada.connect(func(_p, _t, _f, _tok, _r): _actualizar_ui())
	# Fix: copa_desbloqueada solo se emite en el PRIMER prestigio; a partir
	# del segundo, el bracket se resetea por dentro pero esta pestaña se
	# quedaba con el resultado del ciclo anterior sin refrescarse.
	GameManager.prestigio_realizado.connect(func(_n):
		resultado_label.text = ""
		_actualizar_ui()
	)

	_actualizar_visibilidad_pestaña()
	_actualizar_ui()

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
	resultado_label.text = "%s %s vs %s — %s (%s)" % [
		emoji, resultado["ronda"], resultado["rival"],
		"¡Victoria!" if resultado["gano"] else "Eliminado",
		marcador
	]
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
		rival_label.text = "Se generará al empezar la próxima temporada"
		return

	var nombre_ronda: String = GameManager.nombre_ronda_copa(
		GameManager.copa_ronda_actual, GameManager.copa_rondas_totales
	)

	if GameManager.copa_decidida:
		ronda_label.text = "Copa — %s" % nombre_ronda
		rival_label.text = "Ya decidida esta temporada. Vuelve en la próxima."
	elif toca_copa:
		ronda_label.text = "Copa — %s" % nombre_ronda
		rival_label.text = "Toca jugar esta ronda"
	else:
		ronda_label.text = "Copa — %s" % nombre_ronda
		rival_label.text = "Ahora toca Liga — vuelve cuando te toque Copa"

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
	trophy.texture               = load("res://assets/images/trophy.png")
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
