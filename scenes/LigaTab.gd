# scripts/LigaTab.gd
extends PanelContainer

@onready var jornada_label: Label                   = $VBoxContainer/JornadaLabel
@onready var puntos_label: Label                    = $VBoxContainer/PuntosLabel
@onready var jugar_button: Button                   = $VBoxContainer/JugarButton
@onready var resultado_label: Label                 = $VBoxContainer/ResultadoLabel
@onready var clasificacion_container: GridContainer = $VBoxContainer/ClasificacionContainer

var _popup_fin: PanelContainer = null  # referencia al popup de fin de temporada

func _ready() -> void:
	jugar_button.pressed.connect(_on_jugar_pressed)
	GameManager.partido_jugado.connect(_on_partido_jugado)
	GameManager.temporada_finalizada.connect(_on_temporada_finalizada)  # NUEVO
	_actualizar_ui()

func _on_jugar_pressed() -> void:
	var resultado = GameManager.simular_partido()
	if resultado.has("error"):
		resultado_label.text = "⏳ Temporada terminada. ¡Espera la siguiente!"
		jugar_button.disabled = true

func _on_partido_jugado(resultado: Dictionary) -> void:
	var emoji = "🏆" if resultado["resultado"] == "victoria" else \
				"🤝" if resultado["resultado"] == "empate" else "😞"
	resultado_label.text = "%s %s %d - %d %s | +%d fichas" % [
		emoji,
		"⭐",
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

	puntos_label.text  = "Puntos: %d" % GameManager.puntos
	jugar_button.disabled = GameManager.jornada_actual >= jornadas_totales
	_construir_tabla(GameManager.get_clasificacion())


# ── Tabla de clasificación ────────────────────────────────────────────────────
func _construir_tabla(tabla: Array) -> void:
	for child in clasificacion_container.get_children():
		child.queue_free()

	# Cabeceras
	for texto in ["#", "Equipo", "Pts", "PG", "PE", "PP"]:
		var lbl = Label.new()
		lbl.text = texto
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
		clasificacion_container.add_child(lbl)

	# Filas
	for i in tabla.size():
		var e      = tabla[i]
		var celdas = [
			str(i + 1),
			e["nombre"],
			str(int(e["puntos"])),
			str(int(e["pg"])),
			str(int(e["pe"])),
			str(int(e["pp"]))
		]
		for j in celdas.size():
			var lbl = Label.new()
			lbl.text = celdas[j]
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if j == 1 \
									   else HORIZONTAL_ALIGNMENT_CENTER
			if "Tu Equipo" in e["nombre"]:
				lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			clasificacion_container.add_child(lbl)


# ── Fin de temporada ──────────────────────────────────────────────────────────
func _on_temporada_finalizada(posicion: int, total: int) -> void:
	_mostrar_popup_fin_temporada(posicion, total)

func _mostrar_popup_fin_temporada(posicion: int, total: int) -> void:
	# Si ya hay un popup abierto, lo eliminamos primero
	if _popup_fin:
		_popup_fin.queue_free()

	_popup_fin = PanelContainer.new()
	_popup_fin.set_anchors_preset(Control.PRESET_FULL_RECT)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 24)
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)

	# Trofeo si es campeón
	if posicion == 1:
		var trophy = TextureRect.new()
		trophy.texture = load("res://assets/images/trophy.png")
		trophy.custom_minimum_size = Vector2(96, 96)
		trophy.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(trophy)

	# Título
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
		titulo.add_theme_color_override("font_color", Color("#FFFFFF"))
	vbox.add_child(titulo)

	# Subtítulo con nueva división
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

	# Botón Nueva Temporada
	var btn = Button.new()
	btn.text = "▶ Nueva Temporada"
	btn.custom_minimum_size       = Vector2(220, 52)
	btn.size_flags_horizontal     = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_on_nueva_temporada_pressed)
	vbox.add_child(btn)

	_popup_fin.add_child(vbox)
	add_child(_popup_fin)

func _on_nueva_temporada_pressed() -> void:
	GameManager.nueva_temporada()
	if _popup_fin:
		_popup_fin.queue_free()
		_popup_fin = null
	resultado_label.text = ""  # limpia el resultado del último partido
	_actualizar_ui()
