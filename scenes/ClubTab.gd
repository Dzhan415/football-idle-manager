# scripts/ClubTab.gd
extends PanelContainer

# ─────────────────────────────────────────
#  ESTILO (mismos colores/fuentes que el resto del juego)
# ─────────────────────────────────────────
const COLOR_VERDE        := Color("#1A7A3C")
const COLOR_VERDE_OSCURO  := Color("#0F4A24")
const COLOR_BLANCO        := Color("#FFFFFF")
const COLOR_DORADO        := Color("#F4C430")

const FUENTE_TITULO := preload("res://assets/fonts/Oswald-Bold.ttf")

const MARGEN_LATERAL: int = 18
const MARGEN_VERTICAL: int = 12

# Referencias a nodos que necesitamos actualizar después de construir la UI
var escudo_display: TextureRect
var nombre_label: Label
var btn_cambiar_nombre: Button
var btn_cambiar_escudo: Button

var racha_login_label: Label

var video_progreso_label: Label
var btn_ver_video: Button
var timer_video: Timer

var banner_reclamar: Label
var logros_container: VBoxContainer

var legado_nivel_label: Label
var legado_stats_label: Label
var btn_prestigiar: Button


func _ready() -> void:
	# Limpiamos cualquier hijo que tuviera la escena antes, porque toda la
	# UI se construye por código.
	for hijo in get_children():
		hijo.queue_free()

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	# Margen lateral: sin esto, el contenido tocaba el borde de la
	# pantalla porque el ScrollContainer no aplica ningún margen propio.
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_left", MARGEN_LATERAL)
	margen.add_theme_constant_override("margin_right", MARGEN_LATERAL)
	margen.add_theme_constant_override("margin_top", MARGEN_VERTICAL)
	margen.add_theme_constant_override("margin_bottom", MARGEN_VERTICAL)
	scroll.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 18)
	margen.add_child(vbox)

	_construir_cabecera(vbox)
	_construir_separador(vbox)
	_construir_boton_ficha(vbox)
	_construir_separador(vbox)
	_construir_personalizacion_estadio(vbox)
	_construir_separador(vbox)
	_construir_racha_login(vbox)
	_construir_separador(vbox)
	_construir_seccion_video(vbox)
	_construir_separador(vbox)
	_construir_legado_club(vbox)
	_construir_separador(vbox)

	var titulo_logros := _crear_label("🏆 LOGROS", 22, COLOR_DORADO, true)
	vbox.add_child(titulo_logros)

	banner_reclamar = _crear_label("", 14, COLOR_DORADO, false)
	vbox.add_child(banner_reclamar)

	logros_container = VBoxContainer.new()
	logros_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logros_container.add_theme_constant_override("separation", 14)
	vbox.add_child(logros_container)
	_refrescar_logros()

	# Señales de GameManager que hacen que la pantalla se actualice sola
	GameManager.club_nombre_actualizado.connect(_on_club_nombre_actualizado)
	GameManager.club_escudo_actualizado.connect(_on_club_escudo_actualizado)
	GameManager.estadio_nombre_actualizado.connect(_on_estadio_nombre_actualizado)
	GameManager.estadio_bandera_actualizada.connect(_on_estadio_bandera_actualizada)
	GameManager.estadio_cesped_actualizado.connect(_on_estadio_cesped_actualizado)
	GameManager.racha_login_actualizada.connect(_on_racha_login_actualizada)
	GameManager.video_visto.connect(_on_video_visto)
	GameManager.logro_disponible.connect(_on_logro_disponible)
	GameManager.logro_alcanzado.connect(_on_logro_alcanzado)
	GameManager.estadio_mejorado.connect(_on_cambio_generico)
	GameManager.partido_jugado.connect(_on_cambio_generico_dict)
	GameManager.temporada_finalizada.connect(_on_cambio_generico_temporada)
	GameManager.mercado_actualizado.connect(_refrescar_logros)
	GameManager.mercado_premium_actualizado.connect(_refrescar_logros)
	GameManager.prestigio_realizado.connect(_on_prestigio_realizado)


func _construir_separador(parent: VBoxContainer) -> void:
	var linea := ColorRect.new()
	linea.color = COLOR_VERDE_OSCURO
	linea.custom_minimum_size = Vector2(0, 2)
	parent.add_child(linea)


# ─────────────────────────────────────────
#  CABECERA: escudo + nombre + botones
# ─────────────────────────────────────────
func _construir_cabecera(parent: VBoxContainer) -> void:
	var contenedor := VBoxContainer.new()
	contenedor.alignment = BoxContainer.ALIGNMENT_CENTER
	contenedor.add_theme_constant_override("separation", 8)
	parent.add_child(contenedor)

	escudo_display = TextureRect.new()
	escudo_display.custom_minimum_size = Vector2(128, 128)
	escudo_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	escudo_display.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	contenedor.add_child(escudo_display)

	nombre_label = _crear_label(GameManager.club_nombre, 24, COLOR_BLANCO, true)
	nombre_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenedor.add_child(nombre_label)

	var fila_botones := HBoxContainer.new()
	fila_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_botones.add_theme_constant_override("separation", 10)
	contenedor.add_child(fila_botones)

	btn_cambiar_nombre = Button.new()
	btn_cambiar_nombre.pressed.connect(_abrir_dialogo_nombre)
	fila_botones.add_child(btn_cambiar_nombre)

	btn_cambiar_escudo = Button.new()
	btn_cambiar_escudo.pressed.connect(_abrir_selector_escudo)
	fila_botones.add_child(btn_cambiar_escudo)

	_actualizar_escudo_display()
	_actualizar_textos_botones()


func _actualizar_escudo_display() -> void:
	var ruta: String = GameManager.ruta_escudo_actual()
	if ruta != "" and ResourceLoader.exists(ruta):
		escudo_display.texture = load(ruta)
	else:
		escudo_display.texture = null


func _actualizar_textos_botones() -> void:
	if GameManager.nombre_cambiado_gratis:
		btn_cambiar_nombre.text = "Cambiar nombre (1)"
		_marcar_boton_con_token(btn_cambiar_nombre)
	else:
		btn_cambiar_nombre.text = "Cambiar nombre (Gratis)"

	if GameManager.escudo_cambiado_gratis:
		btn_cambiar_escudo.text = "Cambiar escudo (1)"
		_marcar_boton_con_token(btn_cambiar_escudo)
	else:
		btn_cambiar_escudo.text = "Elegir escudo (Gratis)"


# Los Button no admiten texturas incrustadas en medio del texto, así que
# el token se muestra como icono a la izquierda del botón (boton.icon),
# igual que un botón normal con icono. Sustituye al emoji 🪙 que llevaba
# el texto antes.
func _marcar_boton_con_token(boton: Button) -> void:
	const RUTA_TOKEN: String = "res://assets/images/coin_gold.png"
	if ResourceLoader.exists(RUTA_TOKEN):
		boton.icon = load(RUTA_TOKEN)
		boton.expand_icon = false


func _abrir_dialogo_nombre() -> void:
	var dialogo := ConfirmationDialog.new()
	dialogo.title = "Cambiar nombre del club"

	var line_edit := LineEdit.new()
	line_edit.text = GameManager.club_nombre
	line_edit.max_length = 24
	line_edit.custom_minimum_size = Vector2(260, 0)
	dialogo.add_child(line_edit)

	dialogo.get_ok_button().text = "Guardar"
	dialogo.confirmed.connect(func():
		GameManager.cambiar_nombre_club(line_edit.text)
	)
	add_child(dialogo)
	dialogo.popup_centered()
	line_edit.grab_focus()


func _abrir_selector_escudo() -> void:
	var popup := PopupPanel.new()

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 400)
	popup.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for i in GameManager.NUM_ESCUDOS_DISPONIBLES:
		var ruta: String = GameManager.ruta_escudo(i)
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(64, 64)

		if ResourceLoader.exists(ruta):
			boton.icon = load(ruta)
			boton.expand_icon = true
		else:
			# Todavía no has generado esta imagen: mostramos el número
			# como referencia en vez de romper la pantalla.
			boton.text = str(i + 1)

		boton.pressed.connect(func():
			GameManager.cambiar_escudo_club(i)
			popup.hide()
			popup.queue_free()
		)
		grid.add_child(boton)

	add_child(popup)
	popup.popup_centered()


func _on_club_nombre_actualizado(nuevo_nombre: String) -> void:
	nombre_label.text = nuevo_nombre
	_actualizar_textos_botones()

func _on_club_escudo_actualizado(_nuevo_indice: int) -> void:
	_actualizar_escudo_display()
	_actualizar_textos_botones()


# ─────────────────────────────────────────
#  PERSONALIZACIÓN DE ESTADIO (Bloque 4.5, Tarea 5)
# ─────────────────────────────────────────

# Control interno que dibuja un patrón de césped por código (sin
# necesitar ninguna imagen). "seleccionado" pinta un borde dorado
# encima para marcar la opción elegida actualmente.
class CespedPreview:
	extends Control
	var patron: String            = "solido"
	var color_principal: Color    = Color("#1A7A3C")
	var color_secundario: Color   = Color("#156530")
	var seleccionado: bool        = false

	func _draw() -> void:
		var tam: Vector2 = size
		match patron:
			"solido":
				draw_rect(Rect2(Vector2.ZERO, tam), color_principal)
			"rayas_v":
				var franjas: int = 6
				var ancho: float = tam.x / franjas
				for i in franjas:
					var color: Color = color_principal if i % 2 == 0 else color_secundario
					draw_rect(Rect2(Vector2(i * ancho, 0), Vector2(ancho, tam.y)), color)
			"rayas_d":
				var franjas: int = 8
				var paso: float  = (tam.x + tam.y) / franjas
				for i in franjas:
					var color: Color = color_principal if i % 2 == 0 else color_secundario
					var x0: float = i * paso - tam.y
					var puntos := PackedVector2Array([
						Vector2(x0, tam.y), Vector2(x0 + tam.y, 0),
						Vector2(x0 + tam.y + paso, 0), Vector2(x0 + paso, tam.y)
					])
					draw_colored_polygon(puntos, color)
			"cuadros":
				var filas: int    = 4
				var columnas: int = 6
				var ancho: float  = tam.x / columnas
				var alto: float   = tam.y / filas
				for f in filas:
					for c in columnas:
						var color: Color = color_principal if (f + c) % 2 == 0 else color_secundario
						draw_rect(Rect2(Vector2(c * ancho, f * alto), Vector2(ancho, alto)), color)
			"circulos":
				var centro: Vector2  = tam / 2.0
				var radio_max: float = min(tam.x, tam.y) / 2.0
				var anillos: int     = 4
				for i in range(anillos, 0, -1):
					var radio: float = radio_max * i / float(anillos)
					var color: Color = color_principal if i % 2 == 1 else color_secundario
					draw_circle(centro, radio, color)
			"rombos":
				draw_rect(Rect2(Vector2.ZERO, tam), color_secundario)
				var filas_r: int    = 4
				var columnas_r: int = 6
				var ancho_r: float  = tam.x / columnas_r
				var alto_r: float   = tam.y / filas_r
				for f in filas_r:
					for c in columnas_r:
						if (f + c) % 2 == 0:
							var cx: float = c * ancho_r + ancho_r / 2.0
							var cy: float = f * alto_r + alto_r / 2.0
							var puntos_rombo := PackedVector2Array([
								Vector2(cx, cy - alto_r / 2.0),
								Vector2(cx + ancho_r / 2.0, cy),
								Vector2(cx, cy + alto_r / 2.0),
								Vector2(cx - ancho_r / 2.0, cy)
							])
							draw_colored_polygon(puntos_rombo, color_principal)
			"ondas":
				var franjas_o: int    = 4
				var alto_franja: float = tam.y / franjas_o
				var amplitud: float    = alto_franja * 0.3
				var segmentos: int     = 16
				for i in franjas_o:
					var color: Color  = color_principal if i % 2 == 0 else color_secundario
					var y_base: float = i * alto_franja
					var puntos_onda: Array = []
					for s in range(segmentos + 1):
						var x: float    = tam.x * s / float(segmentos)
						var onda: float = sin((x / tam.x) * TAU * 2.0 + i) * amplitud
						puntos_onda.append(Vector2(x, y_base + onda))
					for s in range(segmentos, -1, -1):
						var x: float    = tam.x * s / float(segmentos)
						var onda: float = sin((x / tam.x) * TAU * 2.0 + i) * amplitud
						puntos_onda.append(Vector2(x, y_base + alto_franja + onda))
					draw_colored_polygon(PackedVector2Array(puntos_onda), color)

		if seleccionado:
			draw_rect(Rect2(Vector2.ZERO, tam), Color("#F4C430"), false, 3.0)

var estadio_nombre_label: Label
var btn_cambiar_nombre_estadio: Button
var bandera_display: TextureRect
var btn_cambiar_bandera: Button
var cesped_previews: Array = []  # instancias de CespedPreview, mismo orden que CONFIG_CESPED
var cesped_info_label: Label

func _construir_personalizacion_estadio(parent: VBoxContainer) -> void:
	var titulo := _crear_label("🏟 PERSONALIZACIÓN DEL ESTADIO", 18, COLOR_DORADO, true)
	parent.add_child(titulo)

	# ── Nombre del estadio ──────────────────────────────────────────────────
	var nombre_titulo := _crear_label("Nombre del estadio", 15, COLOR_BLANCO, false)
	parent.add_child(nombre_titulo)

	var fila_nombre := HBoxContainer.new()
	fila_nombre.add_theme_constant_override("separation", 10)
	parent.add_child(fila_nombre)

	estadio_nombre_label = _crear_label(GameManager.estadio_nombre, 15, COLOR_DORADO, false)
	estadio_nombre_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_nombre.add_child(estadio_nombre_label)

	btn_cambiar_nombre_estadio = Button.new()
	btn_cambiar_nombre_estadio.pressed.connect(_abrir_dialogo_nombre_estadio)
	fila_nombre.add_child(btn_cambiar_nombre_estadio)

	# ── Bandera del estadio ──────────────────────────────────────────────────
	var bandera_titulo := _crear_label("Bandera del estadio", 15, COLOR_BLANCO, false)
	parent.add_child(bandera_titulo)

	var fila_bandera := HBoxContainer.new()
	fila_bandera.add_theme_constant_override("separation", 10)
	parent.add_child(fila_bandera)

	bandera_display = TextureRect.new()
	bandera_display.custom_minimum_size = Vector2(48, 32)
	bandera_display.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bandera_display.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	fila_bandera.add_child(bandera_display)

	var espaciador_bandera := Control.new()
	espaciador_bandera.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_bandera.add_child(espaciador_bandera)

	btn_cambiar_bandera = Button.new()
	btn_cambiar_bandera.pressed.connect(_abrir_selector_bandera)
	fila_bandera.add_child(btn_cambiar_bandera)

	# ── Césped: coste ANTES de las miniaturas (para que se vea al elegir) ──
	var cesped_titulo := _crear_label("Césped", 15, COLOR_BLANCO, false)
	parent.add_child(cesped_titulo)

	cesped_info_label = _crear_label("", 13, Color(1, 1, 1, 0.7), false)
	parent.add_child(cesped_info_label)

	# Fila única en horizontal con scroll (no rejilla): todos los patrones
	# se ven en línea, deslizando con el dedo si no caben en pantalla.
	var scroll_cesped := ScrollContainer.new()
	scroll_cesped.vertical_scroll_mode   = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_cesped.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll_cesped.custom_minimum_size    = Vector2(0, 48)
	parent.add_child(scroll_cesped)

	var fila_cesped := HBoxContainer.new()
	fila_cesped.add_theme_constant_override("separation", 10)
	scroll_cesped.add_child(fila_cesped)

	cesped_previews.clear()
	for i in GameManager.CONFIG_CESPED.size():
		var config: Dictionary = GameManager.CONFIG_CESPED[i]
		var preview := CespedPreview.new()
		preview.patron           = config["patron"]
		preview.color_principal  = config["color_principal"]
		preview.color_secundario = config["color_secundario"]
		preview.seleccionado     = (i == GameManager.estadio_cesped_indice)
		preview.custom_minimum_size = Vector2(64, 40)
		preview.clip_contents       = true  # evita que el dibujo se salga del recuadro
		preview.mouse_filter        = Control.MOUSE_FILTER_STOP
		preview.tooltip_text        = config["nombre"]
		preview.gui_input.connect(_on_cesped_preview_input.bind(i))
		fila_cesped.add_child(preview)
		cesped_previews.append(preview)

	_actualizar_textos_estadio()
	_actualizar_bandera_display()


func _abrir_dialogo_nombre_estadio() -> void:
	var dialogo := ConfirmationDialog.new()
	dialogo.title = "Cambiar nombre del estadio"

	var vbox_dialogo := VBoxContainer.new()
	vbox_dialogo.add_theme_constant_override("separation", 8)
	dialogo.add_child(vbox_dialogo)

	var line_edit := LineEdit.new()
	line_edit.text = GameManager.estadio_nombre
	line_edit.max_length = 30
	line_edit.custom_minimum_size = Vector2(260, 0)
	vbox_dialogo.add_child(line_edit)

	var coste_lbl := Label.new()
	var coste: float = GameManager.coste_proximo_cambio_nombre_estadio()
	if coste <= 0.0:
		coste_lbl.text = "Este cambio es gratis"
	else:
		coste_lbl.text = "Este cambio cuesta %s 💵" % GameManager.formatear_numero(coste)
	vbox_dialogo.add_child(coste_lbl)

	dialogo.get_ok_button().text = "Guardar"
	dialogo.confirmed.connect(func():
		GameManager.cambiar_nombre_estadio(line_edit.text)
	)
	add_child(dialogo)
	dialogo.popup_centered()
	line_edit.grab_focus()


func _abrir_selector_bandera() -> void:
	var popup := PopupPanel.new()

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 360)
	popup.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for i in GameManager.NUM_BANDERAS_DISPONIBLES:
		var ruta: String = GameManager.ruta_bandera(i)
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(64, 44)

		if ResourceLoader.exists(ruta):
			boton.icon = load(ruta)
			boton.expand_icon = true
		else:
			# Todavía no has generado esta imagen: mostramos el número
			# como referencia en vez de romper la pantalla.
			boton.text = str(i + 1)

		boton.pressed.connect(func():
			_confirmar_cambio_bandera(i, popup)
		)
		grid.add_child(boton)

	add_child(popup)
	popup.popup_centered()


# Si el cambio es gratis (primera vez), se aplica directo. Si tiene
# coste, pide confirmación con el precio antes de gastar las fichas.
func _confirmar_cambio_bandera(indice: int, popup_galeria: PopupPanel) -> void:
	var coste: float = GameManager.coste_proximo_cambio_bandera()
	if coste <= 0.0:
		GameManager.cambiar_bandera_estadio(indice)
		popup_galeria.hide()
		popup_galeria.queue_free()
		return

	var dialogo := ConfirmationDialog.new()
	dialogo.dialog_text = "¿Cambiar la bandera del estadio?\nCuesta %s 💵." % GameManager.formatear_numero(coste)
	dialogo.confirmed.connect(func():
		GameManager.cambiar_bandera_estadio(indice)
		popup_galeria.hide()
		popup_galeria.queue_free()
	)
	add_child(dialogo)
	dialogo.popup_centered()


func _on_cesped_preview_input(event: InputEvent, indice: int) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if indice == GameManager.estadio_cesped_indice:
		return  # ya está puesto este patrón, no hay nada que confirmar

	var coste: float = GameManager.coste_proximo_cambio_cesped()
	if coste <= 0.0:
		GameManager.cambiar_cesped_estadio(indice)
		return

	var nombre_patron: String = GameManager.CONFIG_CESPED[indice]["nombre"]
	var dialogo := ConfirmationDialog.new()
	dialogo.dialog_text = "¿Cambiar el césped a \"%s\"?\nCuesta %s 💵." % [nombre_patron, GameManager.formatear_numero(coste)]
	dialogo.confirmed.connect(func():
		GameManager.cambiar_cesped_estadio(indice)
	)
	add_child(dialogo)
	dialogo.popup_centered()


# Texto de coste dinámico: "Gratis" la primera vez, precio real después.
func _actualizar_textos_estadio() -> void:
	if GameManager.estadio_nombre_cambiado_gratis:
		btn_cambiar_nombre_estadio.text = "Cambiar (%s 💵)" % GameManager.formatear_numero(GameManager.COSTE_FICHAS_CAMBIO_NOMBRE_ESTADIO)
	else:
		btn_cambiar_nombre_estadio.text = "Cambiar (Gratis)"

	if GameManager.estadio_bandera_cambiada_gratis:
		btn_cambiar_bandera.text = "Elegir (%s 💵)" % GameManager.formatear_numero(GameManager.COSTE_FICHAS_CAMBIO_BANDERA)
	else:
		btn_cambiar_bandera.text = "Elegir (Gratis)"

	var coste_cesped: float = GameManager.coste_proximo_cambio_cesped()
	if coste_cesped <= 0.0:
		cesped_info_label.text = "Toca un patrón para elegirlo (el primer cambio es gratis)"
	else:
		cesped_info_label.text = "Cambiar de patrón cuesta %s 💵" % GameManager.formatear_numero(coste_cesped)


func _actualizar_bandera_display() -> void:
	var ruta: String = GameManager.ruta_bandera_actual()
	if ruta != "" and ResourceLoader.exists(ruta):
		bandera_display.texture = load(ruta)
	else:
		bandera_display.texture = null


func _actualizar_cesped_previews() -> void:
	for i in cesped_previews.size():
		cesped_previews[i].seleccionado = (i == GameManager.estadio_cesped_indice)
		cesped_previews[i].queue_redraw()


func _on_estadio_nombre_actualizado(nuevo_nombre: String) -> void:
	estadio_nombre_label.text = nuevo_nombre
	_actualizar_textos_estadio()

func _on_estadio_bandera_actualizada(_nuevo_indice: int) -> void:
	_actualizar_bandera_display()
	_actualizar_textos_estadio()

func _on_estadio_cesped_actualizado(_nuevo_indice: int) -> void:
	_actualizar_cesped_previews()
	_actualizar_textos_estadio()


# ─────────────────────────────────────────
#  RACHA DE LOGIN
# ─────────────────────────────────────────
func _construir_racha_login(parent: VBoxContainer) -> void:
	racha_login_label = _crear_label("", 16, COLOR_BLANCO, false)
	racha_login_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(racha_login_label)
	_actualizar_racha_login_label()

func _actualizar_racha_login_label() -> void:
	racha_login_label.text = "🔥 Racha de login: %d días   ·   Mejor racha: %d días" % [
		GameManager.racha_login_actual, GameManager.racha_login_maxima
	]

func _on_racha_login_actualizada(_actual: int, _maxima: int) -> void:
	_actualizar_racha_login_label()
	_refrescar_logros()


# ─────────────────────────────────────────
#  VÍDEO RECOMPENSADO
# ─────────────────────────────────────────
func _construir_seccion_video(parent: VBoxContainer) -> void:
	video_progreso_label = _crear_label("", 16, COLOR_BLANCO, false)
	video_progreso_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(video_progreso_label)

	btn_ver_video = Button.new()
	btn_ver_video.custom_minimum_size = Vector2(0, 44)
	btn_ver_video.pressed.connect(_on_pulsar_ver_video)
	parent.add_child(btn_ver_video)

	timer_video = Timer.new()
	timer_video.wait_time = 1.0
	timer_video.autostart = true
	timer_video.timeout.connect(_actualizar_estado_video)
	add_child(timer_video)

	_actualizar_video_progreso_label()
	_actualizar_estado_video()


# Bloque "Lotes de fichas" — ya no muestra el histórico de por vida
# (videos_vistos_total se eliminó: no tiene ningún hito ni logro que lo
# consulte), solo el contador diario, que es el único dato relevante
# para el jugador ahora mismo.
func _actualizar_video_progreso_label() -> void:
	video_progreso_label.text = "🎬 Vídeos hoy: %d/%d" % [
		GameManager.videos_vistos_hoy,
		GameManager.VIDEOS_MAXIMOS_DIA
	]


# Bloque "Lotes de fichas" — al llegar al tope diario, en vez de un
# bloqueo mudo ("Máximo diario alcanzado") se informa cuánto falta para
# el reset de medianoche, usando segundos_para_reset_diario().
func _actualizar_estado_video() -> void:
	if GameManager.puede_ver_video():
		btn_ver_video.disabled = false
		btn_ver_video.text = "▶️ Ver vídeo (+%s min de producción)" % str(int(GameManager.VIDEO_RECOMPENSA_MINUTOS))
	else:
		btn_ver_video.disabled = true
		if GameManager.videos_vistos_hoy >= GameManager.VIDEOS_MAXIMOS_DIA:
			var segundos: int = GameManager.segundos_para_reset_diario()
			btn_ver_video.text = "Vuelve en %dh %02dm" % [segundos / 3600, (segundos % 3600) / 60]
		else:
			var segundos: int = GameManager.segundos_para_siguiente_video()
			btn_ver_video.text = "Disponible en %02d:%02d" % [segundos / 60, segundos % 60]


func _on_pulsar_ver_video() -> void:
	# NOTA: hasta que integremos AdMob en la Fase 5, esto simula que el
	# vídeo se ha visto entero y da la recompensa directamente.
	GameManager.ver_video_recompensado()


func _on_video_visto(_fichas_ganadas: float) -> void:
	_actualizar_video_progreso_label()
	_actualizar_estado_video()


# ─────────────────────────────────────────
#  LEGADO DEL CLUB (Prestigio — Bloque 2)
# ─────────────────────────────────────────
func _construir_legado_club(parent: VBoxContainer) -> void:
	var titulo := _crear_label("👑 LEGADO DEL CLUB", 22, COLOR_DORADO, true)
	parent.add_child(titulo)

	legado_nivel_label = _crear_label("", 16, COLOR_BLANCO, false)
	parent.add_child(legado_nivel_label)

	# NOTA: aquí antes había una línea con trofeos/ascensos/temporada,
	# pero es pura redundancia con la pestaña Historial (que ya lo
	# muestra con más detalle: descensos, mejor división, racha máxima...).
	# Se sustituye por un puntero corto en vez de mantener el mismo dato
	# en dos sitios que se puedan desincronizar entre sí.
	legado_stats_label = _crear_label("📊 Progreso completo de tu carrera en la pestaña Historial", 13, Color(1, 1, 1, 0.6), false)
	legado_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	parent.add_child(legado_stats_label)

	btn_prestigiar = Button.new()
	btn_prestigiar.custom_minimum_size = Vector2(0, 44)
	btn_prestigiar.pressed.connect(_abrir_dialogo_prestigio)
	parent.add_child(btn_prestigiar)

	_actualizar_legado_club()


func _actualizar_legado_club() -> void:
	var porcentaje_bonus: int = int(GameManager.nivel_prestigio * GameManager.PRESTIGIO_BONUS_PRODUCCION_POR_NIVEL * 100)
	legado_nivel_label.text = "Nivel de prestigio: %d   ·   +%d%% producción permanente" % [
		GameManager.nivel_prestigio, porcentaje_bonus
	]

	if GameManager.puede_prestigiar():
		btn_prestigiar.disabled = false
		btn_prestigiar.text = "🔁 Prestigiar ahora"
	else:
		btn_prestigiar.disabled = true
		btn_prestigiar.text = "🔒 Sé campeón de Primera División I para desbloquear"


func _abrir_dialogo_prestigio() -> void:
	var dialogo := ConfirmationDialog.new()
	dialogo.title = "¿Prestigiar el club?"
	dialogo.dialog_text = (
		"Se REINICIAN: overall, división, Estadio (con sus desbloqueos), fichas y Plantilla.\n\n"
		+ "Se MANTIENEN: tokens, logros ya reclamados, trofeos/ascensos/temporada y la personalización del club.\n\n"
		+ "Ganas: nivel de prestigio +1, +%d%% producción permanente y %d tokens de regalo.\n\n"
		+ "Esta acción no se puede deshacer."
	) % [int(GameManager.PRESTIGIO_BONUS_PRODUCCION_POR_NIVEL * 100), GameManager.TOKENS_POR_PRESTIGIO]
	dialogo.get_ok_button().text = "Prestigiar"
	dialogo.confirmed.connect(func():
		GameManager.prestigiar()
	)
	add_child(dialogo)
	dialogo.popup_centered()


func _on_prestigio_realizado(_nuevo_nivel: int) -> void:
	_actualizar_legado_club()
	_refrescar_logros()


# ─────────────────────────────────────────
#  LOGROS
# ─────────────────────────────────────────
func _actualizar_banner_reclamar() -> void:
	var pendientes: int = GameManager.contar_logros_disponibles()
	if pendientes <= 0:
		banner_reclamar.text = ""
	elif pendientes == 1:
		banner_reclamar.text = "🎁 Tienes 1 recompensa esperando"
	else:
		banner_reclamar.text = "🎁 Tienes %d recompensas esperando" % pendientes


func _refrescar_logros() -> void:
	_actualizar_banner_reclamar()

	for hijo in logros_container.get_children():
		hijo.queue_free()

	# "categoria" tiene que coincidir con las claves que entiende
	# GameManager._obtener_tablas_categoria(), porque es lo que le
	# pasamos a reclamar_logro() cuando se pulsa el botón.
	#
	# Bloque Logros revisado: se retiran "Fichas históricas" y "Vídeos
	# vistos" (dependían de contadores puramente pasivos/publicitarios,
	# sin decisión real del jugador). "Estadio" y "Edificios al tope a la
	# vez" se fusionan en una sola categoría ("Progreso de Estadio"). Se
	# añade "Ojeador de Estrellas" en Plantilla.
	var categorias: Array = [
		{"nombre": "🏆 Progreso de club", "subs": [
			{"titulo": "Ascensos", "categoria": "ascensos", "hitos": GameManager.HITOS_ASCENSOS,
			 "disponibles": GameManager.hitos_ascensos_disponibles, "reclamados": GameManager.hitos_ascensos_reclamados,
			 "actual": GameManager.ascensos_totales, "unidad": "ascensos"},
			{"titulo": "Trofeos de Liga", "categoria": "trofeos", "hitos": GameManager.HITOS_TROFEOS,
			 "disponibles": GameManager.hitos_trofeos_disponibles, "reclamados": GameManager.hitos_trofeos_reclamados,
			 "actual": GameManager.trofeos, "unidad": "trofeos"},
			{"titulo": "Trofeos de Copa", "categoria": "copa_trofeos", "hitos": GameManager.HITOS_COPA_TROFEOS,
			 "disponibles": GameManager.hitos_copa_trofeos_disponibles, "reclamados": GameManager.hitos_copa_trofeos_reclamados,
			 "actual": GameManager.copa_trofeos_totales, "unidad": "copas"},
			{"titulo": "Nivel de Prestigio", "categoria": "prestigio", "hitos": GameManager.HITOS_PRESTIGIO,
			 "disponibles": GameManager.hitos_prestigio_disponibles, "reclamados": GameManager.hitos_prestigio_reclamados,
			 "actual": GameManager.nivel_prestigio, "unidad": "prestigios"}
		]},
		{"nombre": "👥 Plantilla", "subs": [
			{"titulo": "Jugadores fichados", "categoria": "fichajes", "hitos": GameManager.HITOS_FICHAJES,
			 "disponibles": GameManager.hitos_fichajes_disponibles, "reclamados": GameManager.hitos_fichajes_reclamados,
			 "actual": GameManager.jugadores_fichados_total, "unidad": "jugadores"},
			{"titulo": "Ojeador de Estrellas", "categoria": "ojeador_estrellas", "hitos": GameManager.HITOS_OJEADOR_ESTRELLAS,
			 "disponibles": GameManager.hitos_ojeador_estrellas_disponibles, "reclamados": GameManager.hitos_ojeador_estrellas_reclamados,
			 "actual": GameManager.jugadores_estrella_fichados_total, "unidad": "estrellas"}
		]},
		{"nombre": "⚽ Competición", "subs": [
			{"titulo": "Partidos jugados", "categoria": "partidos", "hitos": GameManager.HITOS_PARTIDOS,
			 "disponibles": GameManager.hitos_partidos_disponibles, "reclamados": GameManager.hitos_partidos_reclamados,
			 "actual": GameManager.partidos_totales, "unidad": "partidos"},
			{"titulo": "Racha de victorias", "categoria": "racha", "hitos": GameManager.HITOS_RACHA_VICTORIAS,
			 "disponibles": GameManager.hitos_racha_disponibles, "reclamados": GameManager.hitos_racha_reclamados,
			 "actual": GameManager.racha_maxima, "unidad": "victorias seguidas"},
			{"titulo": "Racha de Copa", "categoria": "racha_copa", "hitos": GameManager.HITOS_RACHA_COPA,
			 "disponibles": GameManager.hitos_racha_copa_disponibles, "reclamados": GameManager.hitos_racha_copa_reclamados,
			 "actual": GameManager.copa_racha_finales_maxima, "unidad": "finales seguidas"}
		]},
		{"nombre": "🔥 Fidelidad", "subs": [
			{"titulo": "Login diario", "categoria": "login", "hitos": GameManager.HITOS_LOGIN,
			 "disponibles": GameManager.hitos_login_disponibles, "reclamados": GameManager.hitos_login_reclamados,
			 "actual": GameManager.racha_login_maxima, "unidad": "días"}
		]},
		{"nombre": "🏟 Estadio", "subs": [
			{"titulo": "Progreso de Estadio", "categoria": "estadio_progreso", "hitos": GameManager.HITOS_ESTADIO_PROGRESO,
			 "disponibles": GameManager.hitos_estadio_progreso_disponibles, "reclamados": GameManager.hitos_estadio_progreso_reclamados,
			 "actual": GameManager._suma_niveles_estadio(), "unidad": "niveles"}
		]}
	]

	for categoria_grupo in categorias:
		var titulo_cat := _crear_label(categoria_grupo["nombre"], 18, COLOR_DORADO, true)
		logros_container.add_child(titulo_cat)

		for sub in categoria_grupo["subs"]:
			var titulo_sub := _crear_label(sub["titulo"], 15, COLOR_BLANCO, false)
			logros_container.add_child(titulo_sub)

			for i in sub["hitos"].size():
				var fila := _crear_fila_logro(
					sub["categoria"], i, sub["hitos"][i], sub["actual"],
					sub["disponibles"][i], sub["reclamados"][i], sub["unidad"]
				)
				logros_container.add_child(fila)


func _crear_fila_logro(categoria: String, indice: int, hito: Dictionary, actual: int, disponible: bool, reclamado: bool, unidad: String) -> Control:
	var fila := HBoxContainer.new()
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_theme_constant_override("separation", 10)

	# La barra de progreso se expande para ocupar todo el espacio libre
	# de la fila; el resto de elementos tienen ancho fijo, así que la
	# barra es la que "respira" según el ancho de pantalla.
	var barra := ProgressBar.new()
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.min_value = 0
	barra.max_value = hito["cantidad"]
	barra.value      = min(actual, hito["cantidad"])
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(60, 18)

	var fondo := StyleBoxFlat.new()
	fondo.bg_color = COLOR_VERDE_OSCURO
	fondo.corner_radius_top_left     = 6
	fondo.corner_radius_top_right    = 6
	fondo.corner_radius_bottom_left  = 6
	fondo.corner_radius_bottom_right = 6
	# Borde sutil: sin esto, el fondo de la barra (verde muy oscuro) se
	# confunde con el fondo de la pantalla, y una barra casi vacía parece
	# que "no está ahí" en vez de "le falta por rellenar".
	fondo.border_width_left   = 1
	fondo.border_width_right  = 1
	fondo.border_width_top    = 1
	fondo.border_width_bottom = 1
	fondo.border_color = COLOR_VERDE

	var relleno := StyleBoxFlat.new()
	relleno.bg_color = COLOR_DORADO if reclamado else COLOR_VERDE
	relleno.corner_radius_top_left     = 6
	relleno.corner_radius_top_right    = 6
	relleno.corner_radius_bottom_left  = 6
	relleno.corner_radius_bottom_right = 6

	barra.add_theme_stylebox_override("background", fondo)
	barra.add_theme_stylebox_override("fill", relleno)
	fila.add_child(barra)

	var texto_progreso := "%d/%d %s" % [min(actual, hito["cantidad"]), hito["cantidad"], unidad]
	var label_progreso := _crear_label(texto_progreso, 13, COLOR_BLANCO, false)
	label_progreso.custom_minimum_size = Vector2(120, 0)
	fila.add_child(label_progreso)

	var premio_hbox := HBoxContainer.new()
	premio_hbox.add_theme_constant_override("separation", 4)
	premio_hbox.custom_minimum_size = Vector2(90, 0)

	var label_premio := _crear_label(_texto_premio(hito), 13, COLOR_DORADO if reclamado else COLOR_BLANCO, false)
	premio_hbox.add_child(label_premio)
	if hito.get("tokens", 0) > 0:
		premio_hbox.add_child(_crear_icono_token_logro())

	fila.add_child(premio_hbox)

	# Tres estados: bloqueado (nada), disponible (botón), reclamado (check).
	if reclamado:
		var check := _crear_label("✅", 15, COLOR_DORADO, false)
		fila.add_child(check)
	elif disponible:
		var boton := Button.new()
		boton.text = "¡Reclamar! 🎁"
		boton.pressed.connect(func():
			GameManager.reclamar_logro(categoria, indice)
		)
		fila.add_child(boton)

	return fila


# Textos cortos con icono, al estilo de otros juegos idle: el icono hace
# el trabajo de decir "qué es" y el número el de decir "cuánto". Sin
# frases largas, que no caben bien en una fila pequeña.
func _texto_premio(hito: Dictionary) -> String:
	var partes: Array = []
	if hito.get("fichas", 0.0) > 0.0:
		partes.append("+%s 💵" % GameManager.formatear_numero(hito["fichas"]))
	if hito.get("horas", 0.0) > 0.0:
		var horas: float = hito["horas"]
		if horas < 1.0:
			partes.append("+%dmin 💵" % int(round(horas * 60.0)))
		else:
			partes.append("+%dh 💵" % int(round(horas)))
	if hito.get("tokens", 0) > 0:
		partes.append("+%d" % hito["tokens"])

	if partes.is_empty():
		return "—"
	var resultado: String = partes[0]
	for i in range(1, partes.size()):
		resultado += "  " + partes[i]
	return resultado


# Icono de token reutilizable para la fila de logros (sustituye al 🪙).
# Independiente del que ya existe en EstadioTab/MercadoTab porque cada
# escena crea sus propios nodos, no se pueden compartir instancias.
func _crear_icono_token_logro() -> TextureRect:
	var icon := TextureRect.new()
	const RUTA_TOKEN: String = "res://assets/images/coin_gold.png"
	if ResourceLoader.exists(RUTA_TOKEN):
		icon.texture = load(RUTA_TOKEN)
	icon.custom_minimum_size = Vector2(16, 16)
	icon.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


func _on_logro_disponible(_categoria: String, _indice: int, _cantidad: int) -> void:
	_refrescar_logros()

func _on_logro_alcanzado(_categoria: String, _cantidad: int, _fichas: float, _tokens: int) -> void:
	_refrescar_logros()

func _on_cambio_generico(_arg1 = null, _arg2 = null) -> void:
	_refrescar_logros()

func _on_cambio_generico_dict(_resultado: Dictionary) -> void:
	_refrescar_logros()

func _on_cambio_generico_temporada(_posicion, _total, _fichas_bonus, _tokens_ganados, _resultado) -> void:
	_refrescar_logros()
	_actualizar_legado_club()


# ─────────────────────────────────────────
#  BOTÓN "+1 FICHA" (el que ya existía)
# ─────────────────────────────────────────
func _construir_boton_ficha(parent: VBoxContainer) -> void:
	var boton := Button.new()
	boton.text = "+1 Ficha"
	boton.custom_minimum_size = Vector2(0, 44)
	boton.pressed.connect(func(): GameManager.añadir_fichas(1.0))
	parent.add_child(boton)

# ─────────────────────────────────────────
#  UTILIDAD: crear Label con estilo consistente
# ─────────────────────────────────────────
func _crear_label(texto: String, tamano: int, color: Color, usar_titulo: bool) -> Label:
	var label := Label.new()
	label.text = texto
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	if usar_titulo:
		label.add_theme_font_override("font", FUENTE_TITULO)
	return label
