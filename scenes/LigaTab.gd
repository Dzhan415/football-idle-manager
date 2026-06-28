# scenes/LigaTab.gd
extends PanelContainer

@onready var jornada_label: Label                   = $VBoxContainer/JornadaLabel
@onready var puntos_label: Label                    = $VBoxContainer/PuntosLabel
@onready var jugar_button: Button                   = $VBoxContainer/JugarButton
@onready var resultado_label: Label                 = $VBoxContainer/ResultadoLabel
@onready var clasificacion_container: GridContainer = $VBoxContainer/ClasificacionContainer

var _popup_fin: PanelContainer = null

func _ready() -> void:
	jugar_button.pressed.connect(_on_jugar_pressed)
	GameManager.partido_jugado.connect(_on_partido_jugado)
	GameManager.temporada_finalizada.connect(_on_temporada_finalizada)
	_actualizar_ui()

func _on_jugar_pressed() -> void:
	var resultado = GameManager.simular_partido()
	if resultado.has("error"):
		resultado_label.text  = "⏳ Temporada terminada. ¡Espera la siguiente!"
		jugar_button.disabled = true

func _on_partido_jugado(resultado: Dictionary) -> void:
	var emoji = "🏆" if resultado["resultado"] == "victoria" else \
				"🤝" if resultado["resultado"] == "empate" else "😞"
	resultado_label.text = "%s ⭐ %d - %d %s | 💵 +%d" % [
		emoji,
		resultado["goles_local"],
		resultado["goles_visitante"],
		resultado["rival"],
		resultado["recompensa"]
	]
	_actualizar_ui()

func _actualizar_ui() -> void:
	var jornadas_totales = GameManager.rivales.size()
	var division_texto   = GameManager.get_nombre_division()
	if GameManager.jornada_actual >= jornadas_totales:
		jornada_label.text = "⏳ %s — Temporada finalizada" % division_texto
	else:
		jornada_label.text = "%s | Jornada %d/%d" % [
			division_texto,
			GameManager.jornada_actual + 1,
			jornadas_totales
		]
	puntos_label.text     = "Puntos: %d" % GameManager.puntos
	jugar_button.disabled = GameManager.jornada_actual >= jornadas_totales
	_construir_tabla(GameManager.get_clasificacion())


func _construir_tabla(tabla: Array) -> void:
	for child in clasificacion_container.get_children():
		child.queue_free()

	for texto in ["#", "Equipo", "Pts", "PG", "PE", "PP"]:
		var lbl = Label.new()
		lbl.text = texto
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
		clasificacion_container.add_child(lbl)

	for i in tabla.size():
		var e      = tabla[i]
		var celdas = [
			str(i + 1), e["nombre"],
			str(int(e["puntos"])), str(int(e["pg"])),
			str(int(e["pe"])),    str(int(e["pp"]))
		]
		for j in celdas.size():
			var lbl = Label.new()
			lbl.text = celdas[j]
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if j == 1 \
									   else HORIZONTAL_ALIGNMENT_CENTER
			if "Tu Equipo" in e["nombre"]:
				lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			clasificacion_container.add_child(lbl)


func _on_temporada_finalizada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int) -> void:
	_mostrar_popup_fin_temporada(posicion, total, fichas_bonus, tokens_ganados)

func _mostrar_popup_fin_temporada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int) -> void:
	if _popup_fin:
		_popup_fin.queue_free()

	_popup_fin = PanelContainer.new()
	_popup_fin.set_anchors_preset(Control.PRESET_FULL_RECT)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)

	if posicion == 1:
		var trophy = TextureRect.new()
		trophy.texture               = load("res://assets/images/trophy.png")
		trophy.custom_minimum_size   = Vector2(96, 96)
		trophy.stretch_mode          = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(trophy)

	var titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	if posicion == 1:
		titulo.text = "¡CAMPEÓN!"
		titulo.add_theme_color_override("font_color", Color("#F4C430"))
	elif posicion == total:
		titulo.text = "DESCENSO"
		titulo.add_theme_color_override("font_color", Color("#FF4444"))
	else:
		titulo.text = "FIN DE TEMPORADA"
	vbox.add_child(titulo)

	var subtitulo = Label.new()
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 18)
	var nombre_div = GameManager.get_nombre_division()
	if posicion == 1:
		subtitulo.text = "Asciendes a %s" % nombre_div
	elif posicion == total:
		subtitulo.text = "Desciendes a %s" % nombre_div
	else:
		subtitulo.text = "Quedas %dº — Sigues en %s" % [posicion, nombre_div]
	vbox.add_child(subtitulo)

	# Bonus de ascenso con 💵 y coin.png  — CAMBIO
	if fichas_bonus > 0:
		var bonus_hbox = HBoxContainer.new()
		bonus_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		bonus_hbox.add_theme_constant_override("separation", 10)

		var fichas_lbl = Label.new()
		fichas_lbl.text = "💵 +%s fichas" % _fmt(fichas_bonus)
		fichas_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
		fichas_lbl.add_theme_font_size_override("font_size", 16)
		bonus_hbox.add_child(fichas_lbl)

		var separador = Label.new()
		separador.text = "  ·  "
		bonus_hbox.add_child(separador)

		var token_lbl = Label.new()
		token_lbl.text = "+%d" % tokens_ganados
		token_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		token_lbl.add_theme_font_size_override("font_size", 16)
		bonus_hbox.add_child(token_lbl)

		var coin_img = TextureRect.new()
		coin_img.texture             = load("res://assets/images/coin_gold.png")
		coin_img.custom_minimum_size = Vector2(22, 22)
		coin_img.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bonus_hbox.add_child(coin_img)

		vbox.add_child(bonus_hbox)

	var btn = Button.new()
	btn.text                  = "▶ Nueva Temporada"
	btn.custom_minimum_size   = Vector2(220, 52)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_on_nueva_temporada_pressed)
	vbox.add_child(btn)

	_popup_fin.add_child(vbox)
	add_child(_popup_fin)

func _on_nueva_temporada_pressed() -> void:
	GameManager.nueva_temporada()
	if _popup_fin:
		_popup_fin.queue_free()
		_popup_fin = null
	resultado_label.text = ""
	_actualizar_ui()

func _fmt(n: float) -> String:
	if n >= 1_000_000.0:
		return "%.1fM" % (n / 1_000_000.0)
	elif n >= 1_000.0:
		return "%.1fK" % (n / 1_000.0)
	else:
		return str(int(n))
