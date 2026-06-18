# scripts/LigaTab.gd
extends MarginContainer

@onready var jornada_label: Label       = $VBoxContainer/JornadaLabel
@onready var puntos_label: Label        = $VBoxContainer/PuntosLabel
@onready var jugar_button: Button       = $VBoxContainer/JugarButton
@onready var resultado_label: Label     = $VBoxContainer/ResultadoLabel
@onready var clasificacion_label: Label = $VBoxContainer/ClasificacionLabel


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
	# Mostramos el resultado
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

	# Tabla de clasificación
	var tabla = GameManager.get_clasificacion()
	var texto = "── CLASIFICACIÓN ──\n"
	for i in tabla.size():
		var equipo = tabla[i]
		texto += "%d. %s — %dpts\n" % [i + 1, equipo["nombre"], equipo["puntos"]]
	clasificacion_label.text = texto
