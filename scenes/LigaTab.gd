# scripts/LigaTab.gd
extends MarginContainer

@onready var jornada_label: Label            = $VBoxContainer/JornadaLabel
@onready var puntos_label: Label             = $VBoxContainer/PuntosLabel
@onready var jugar_button: Button            = $VBoxContainer/JugarButton
@onready var resultado_label: Label          = $VBoxContainer/ResultadoLabel
@onready var clasificacion_container: GridContainer = $VBoxContainer/ClasificacionContainer  # ← CAMBIO

func _ready() -> void:
	jugar_button.pressed.connect(_on_jugar_pressed)
	GameManager.partido_jugado.connect(_on_partido_jugado)
	_actualizar_ui()

func _on_jugar_pressed() -> void:
	var resultado = GameManager.simular_partido()
	if resultado.has("error"):
		resultado_label.text = "⏳ Temporada terminada. ¡Espera la siguiente!"
		jugar_button.disabled = true

func _on_partido_jugado(resultado: Dictionary) -> void:
	var emoji = "🏆" if resultado["resultado"] == "victoria" else \
				"🤝" if resultado["resultado"] == "empate" else "😞"
	resultado_label.text = "%s %d - %d %s\n%s | +%d fichas" % [
		"⭐",
		resultado["goles_local"],
		resultado["goles_visitante"],
		resultado["rival"],
		resultado["resultado"].to_upper(),
		resultado["recompensa"]
	]
	resultado_label.text = emoji + " " + resultado_label.text
	_actualizar_ui()

func _actualizar_ui() -> void:
	var jornadas_totales = GameManager.rivales.size()
	if GameManager.jornada_actual >= jornadas_totales:
		jornada_label.text = "⏳ Temporada finalizada"
	else:
		jornada_label.text = "Jornada %d de %d" % [
			GameManager.jornada_actual + 1,
			jornadas_totales
		]
	puntos_label.text = "Puntos: %d" % GameManager.puntos
	jugar_button.disabled = GameManager.jornada_actual >= jornadas_totales
	_construir_tabla(GameManager.get_clasificacion())  # ← CAMBIO


# NUEVO: construye la tabla de clasificación con GridContainer
func _construir_tabla(tabla: Array) -> void:
	# Borrar filas anteriores antes de repintar
	for child in clasificacion_container.get_children():
		child.queue_free()

	# Cabeceras
	var cabeceras = ["#", "Equipo", "Pts", "PG", "PE", "PP"]
	for texto in cabeceras:
		var lbl = Label.new()
		lbl.text = texto
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))  # azul claro
		clasificacion_container.add_child(lbl)

	# Filas de equipos
	for i in tabla.size():
		var e = tabla[i]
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
			# La columna de nombre se alinea a la izquierda; el resto centrado
			if j == 1:
				lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			else:
				lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			# Destacar la fila del jugador en amarillo
			if "Tu Equipo" in e["nombre"]:
				lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			clasificacion_container.add_child(lbl)
