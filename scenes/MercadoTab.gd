# scripts/MercadoTab.gd
extends PanelContainer

@onready var overall_label: Label   = $VBoxContainer/OverallLabel
@onready var rotacion_label: Label  = $VBoxContainer/RotacionLabel
@onready var jugadores_container: VBoxContainer = $VBoxContainer/JugadoresContainer

func _ready() -> void:
	GameManager.mercado_actualizado.connect(_actualizar_ui)
	GameManager.overall_actualizado.connect(_on_overall_actualizado)
	_actualizar_ui()
	# Timer para actualizar la cuenta atrás cada segundo
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_actualizar_cuenta_atras)
	add_child(timer)

func _on_overall_actualizado(_nuevo: int) -> void:
	_actualizar_ui()

func _actualizar_ui() -> void:
	overall_label.text = "Overall del equipo: %d" % GameManager.overall_equipo
	_actualizar_cuenta_atras()
	_construir_tarjetas()

func _actualizar_cuenta_atras() -> void:
	var segundos = GameManager.segundos_para_rotacion()
	if segundos <= 0:
		rotacion_label.text = "Nueva oferta disponible"
		GameManager._verificar_rotacion_mercado()
	else:
		var horas   = segundos / 3600
		var minutos = (segundos % 3600) / 60
		var segs    = segundos % 60
		rotacion_label.text = "Nueva oferta en: %02dh %02dm %02ds" % [horas, minutos, segs]

func _construir_tarjetas() -> void:
	# Limpiar tarjetas anteriores
	for child in jugadores_container.get_children():
		child.queue_free()

	if GameManager.mercado_jugadores.is_empty():
		# --- Estado vacío mejorado ---
		var empty_container = VBoxContainer.new()
		empty_container.alignment = BoxContainer.ALIGNMENT_CENTER
		empty_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_container.add_theme_constant_override("separation", 16)

		# Icono balón centrado
		var icon = TextureRect.new()
		icon.texture = load("res://assets/images/ball.png")
		icon.custom_minimum_size = Vector2(64, 64)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		empty_container.add_child(icon)

		# Texto principal
		var lbl = Label.new()
		lbl.text = "No hay jugadores disponibles"
		lbl.add_theme_font_size_override("font_size", 20)
		lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_container.add_child(lbl)

		# Subtexto informativo
		var sub_lbl = Label.new()
		sub_lbl.text = "Espera la próxima rotación del mercado"
		sub_lbl.add_theme_font_size_override("font_size", 14)
		sub_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_container.add_child(sub_lbl)

		jugadores_container.add_child(empty_container)
		return

	for i in GameManager.mercado_jugadores.size():
		var jugador = GameManager.mercado_jugadores[i]
		jugadores_container.add_child(_crear_tarjeta(jugador, i))

func _crear_tarjeta(jugador: Dictionary, indice: int) -> HBoxContainer:
	var tarjeta = HBoxContainer.new()
	tarjeta.add_theme_constant_override("separation", 12)

	# Nombre
	var nombre_lbl = Label.new()
	nombre_lbl.text = jugador["nombre"]
	nombre_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tarjeta.add_child(nombre_lbl)

	# Overall con color según comparación con el equipo
	var overall_lbl = Label.new()
	overall_lbl.text = "OVR %d" % int(jugador["overall"])
	if jugador["overall"] > GameManager.overall_equipo:
		overall_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))  # verde: mejora
	elif jugador["overall"] == GameManager.overall_equipo:
		overall_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 0.4))  # amarillo: igual
	else:
		overall_lbl.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))  # rojo: peor
	tarjeta.add_child(overall_lbl)

	# Precio con icono de moneda real
	var precio_box = HBoxContainer.new()
	precio_box.add_theme_constant_override("separation", 4)

	var coin_icon = TextureRect.new()
	coin_icon.texture = load("res://assets/images/coin_gold.png")
	coin_icon.custom_minimum_size = Vector2(24, 24)
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	precio_box.add_child(coin_icon)

	var precio_lbl = Label.new()
	precio_lbl.text = "%d" % int(jugador["precio"])
	precio_box.add_child(precio_lbl)

	tarjeta.add_child(precio_box)

	# Botón fichar
	var boton = Button.new()
	boton.text = "Fichar"
	boton.disabled = GameManager.fichas < jugador["precio"]
	boton.pressed.connect(_on_fichar_pressed.bind(indice))
	tarjeta.add_child(boton)

	return tarjeta

func _on_fichar_pressed(indice: int) -> void:
	GameManager.fichar_jugador(indice)
