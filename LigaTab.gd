# scenes/LigaTab.gd
extends PanelContainer

@onready var jornada_label: Label                   = $VBoxContainer/JornadaLabel
@onready var puntos_label: Label                    = $VBoxContainer/PuntosLabel
@onready var jugar_button: Button                   = $VBoxContainer/JugarButton
@onready var resultado_label: Label                 = $VBoxContainer/ResultadoLabel
@onready var vbox_container: VBoxContainer          = $VBoxContainer
@onready var clasificacion_scroll: ScrollContainer  = $VBoxContainer/ClasificacionScroll
@onready var clasificacion_container: GridContainer = $VBoxContainer/ClasificacionScroll/ClasificacionContainer

var _popup_fin: PanelContainer = null

# PUNTO 8 — Colores de fondo para las zonas de ascenso / descenso.
const COLOR_ZONA_ASCENSO: Color  = Color(0.10, 0.48, 0.24, 0.55)  # verde
const COLOR_ZONA_DESCENSO: Color = Color(0.70, 0.15, 0.15, 0.50)  # rojo
const COLOR_FONDO_TRANSPARENTE: Color = Color(0, 0, 0, 0)

# Icono que marca tu fila en la clasificación. Si el archivo todavía no
# existe (por ejemplo, si se ha movido de carpeta), caemos en el emoji
# "⭐" como respaldo, para que la tabla nunca se quede sin ese marcador.
const RUTA_ESTRELLA: String = "res://assets/images/star.png"

func _ready() -> void:
	# ── Panel semitransparente ─────────────────────────────────────────────
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	style.set_corner_radius_all(8)
	style.content_margin_left   = 12
	style.content_margin_right  = 12
	style.content_margin_top    = 8
	style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", style)

	# ── Header "CLASIFICACIÓN" encima del ScrollContainer ──────────────────
	# Fix bug tabs: antes se colgaba del padre directo de clasificacion_container
	# (que era la misma VBoxContainer). Ahora que la tabla vive dentro de un
	# ScrollContainer, el header se ancla explícitamente a vbox_container para
	# que quede FIJO (no haga scroll junto con las filas de equipos).
	if not vbox_container.get_node_or_null("ClasificacionHeader"):
		var header = Label.new()
		header.name = "ClasificacionHeader"
		header.text = "CLASIFICACIÓN"
		vbox_container.add_child(header)
		vbox_container.move_child(header, clasificacion_scroll.get_index())
	# ──────────────────────────────────────────────────────────────────────

	# PUNTO 9 — La tabla debe ocupar todo el ancho disponible, no solo el
	# mínimo necesario para el contenido.
	clasificacion_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clasificacion_container.add_theme_constant_override("h_separation", 4)
	clasificacion_container.add_theme_constant_override("v_separation", 4)

	# Ahora la tabla tiene 8 columnas: #, Equipo, Pts, PG, PE, PP, GF, GC.
	# Lo forzamos por código para no depender de tocar el Inspector a mano.
	clasificacion_container.columns = 8

	jugar_button.pressed.connect(_on_jugar_pressed)
	GameManager.partido_jugado.connect(_on_partido_jugado)
	GameManager.temporada_finalizada.connect(_on_temporada_finalizada)
	# Si cambias el nombre del club estando en esta pestaña, la tabla se
	# refresca en el momento sin tener que jugar un partido para verlo.
	GameManager.club_nombre_actualizado.connect(_on_club_nombre_actualizado)
	# Copa/Champions (Bloque post-v0.7.1): cuando se juega un partido de
	# Copa desde la otra pestaña, aquí hay que refrescar el botón/label
	# por si el turno ha vuelto a ser de Liga.
	GameManager.copa_partido_jugado.connect(func(_r): _actualizar_ui())
	# Fix: sin esto, tras prestigiar (que resetea jornada/puntos/rivales sin
	# jugar ningún partido) esta pestaña se quedaba con la tabla vieja hasta
	# que se jugaba otro partido de Liga.
	GameManager.prestigio_realizado.connect(func(_n):
		resultado_label.text = ""
		_actualizar_ui()
	)
	_actualizar_ui()

func _on_jugar_pressed() -> void:
	var resultado = GameManager.simular_partido()
	if resultado.has("error"):
		if resultado["error"] == "temporada_terminada":
			resultado_label.text  = "⏳ Temporada terminada. ¡Espera la siguiente!"
			jugar_button.disabled = true
		elif resultado["error"] == "no_toca_liga":
			# No debería poder pulsarse en este estado (el botón se
			# desactiva en _actualizar_ui), pero por seguridad no hacemos
			# nada más si de algún modo se llega a llamar.
			_actualizar_ui()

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

func _on_club_nombre_actualizado(_nuevo_nombre: String) -> void:
	_construir_tabla(GameManager.get_clasificacion())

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
	puntos_label.text = "Puntos: %d" % GameManager.puntos

	# Bloque post-v0.7.1 — Copa/Champions: si ahora mismo toca turno de
	# Copa, se desactiva el botón de Liga y se avisa de a dónde ir.
	var toca_copa: bool = GameManager.turno_actual() == "copa"
	jugar_button.disabled = GameManager.jornada_actual >= jornadas_totales or toca_copa
	if toca_copa:
		resultado_label.text = "🏆 Toca partido de Copa — ve a la pestaña Copa"

	_construir_tabla(GameManager.get_clasificacion())


# PUNTO 9 — Celda de cabecera: fondo verde sólido + texto blanco, para que
# destaque claramente frente a las filas de equipos.
func _crear_celda_header(texto: String) -> PanelContainer:
	var celda = PanelContainer.new()
	celda.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var style = StyleBoxFlat.new()
	style.bg_color             = Color("#1A7A3C")
	style.content_margin_left   = 4
	style.content_margin_right  = 4
	style.content_margin_top    = 6
	style.content_margin_bottom = 6
	celda.add_theme_stylebox_override("panel", style)

	var lbl = Label.new()
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_font_size_override("font_size", 15)
	celda.add_child(lbl)

	return celda


# PUNTO 8 y 9 — Celda de datos: PanelContainer (permite fondo de color según
# zona de ascenso/descenso) + Label dentro, en vez de un Label suelto.
func _crear_celda(texto: String, alineacion: int, color_texto: Color, color_fondo: Color) -> PanelContainer:
	var celda = PanelContainer.new()
	celda.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if color_fondo.a > 0.0:
		var style = StyleBoxFlat.new()
		style.bg_color             = color_fondo
		style.content_margin_left   = 4
		style.content_margin_right  = 4
		style.content_margin_top    = 4
		style.content_margin_bottom = 4
		celda.add_theme_stylebox_override("panel", style)

	var lbl = Label.new()
	lbl.text                      = texto
	lbl.horizontal_alignment      = alineacion
	lbl.add_theme_color_override("font_color", color_texto)
	lbl.clip_text                 = true
	lbl.text_overrun_behavior     = TextServer.OVERRUN_TRIM_ELLIPSIS
	celda.add_child(lbl)

	return celda


# Celda específica para la columna EQUIPO: igual que _crear_celda, pero
# con hueco para el icono de estrella delante del nombre cuando es tu fila.
# La separamos de _crear_celda en vez de meter un "if" ahí dentro porque
# esta sí necesita un HBoxContainer interno (icono + texto) y las demás
# columnas (puntos, goles...) no lo necesitan.
func _crear_celda_equipo(nombre: String, es_jugador: bool, color_texto: Color, color_fondo: Color) -> PanelContainer:
	var celda = PanelContainer.new()
	celda.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if color_fondo.a > 0.0:
		var style = StyleBoxFlat.new()
		style.bg_color             = color_fondo
		style.content_margin_left   = 4
		style.content_margin_right  = 4
		style.content_margin_top    = 4
		style.content_margin_bottom = 4
		celda.add_theme_stylebox_override("panel", style)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)

	if es_jugador:
		if ResourceLoader.exists(RUTA_ESTRELLA):
			var icono = TextureRect.new()
			icono.texture             = load(RUTA_ESTRELLA)
			icono.custom_minimum_size = Vector2(26, 26)
			icono.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icono.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
			hbox.add_child(icono)
		else:
			var estrella_txt = Label.new()
			estrella_txt.text = "⭐"
			hbox.add_child(estrella_txt)

	var lbl = Label.new()
	lbl.text                  = nombre
	lbl.add_theme_color_override("font_color", color_texto)
	lbl.clip_text              = true
	lbl.text_overrun_behavior  = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.size_flags_horizontal  = Control.SIZE_EXPAND_FILL
	hbox.add_child(lbl)

	celda.add_child(hbox)
	return celda


func _construir_tabla(tabla: Array) -> void:
	for child in clasificacion_container.get_children():
		child.queue_free()

	# Cabeceras de columna
	for texto in ["#", "EQUIPO", "PTS", "PG", "PE", "PP", "GF", "GC"]:
		clasificacion_container.add_child(_crear_celda_header(texto))

	# PUNTO 8 — Solo consideramos "zona de ascenso/descenso" si esa división
	# realmente permite subir/bajar (igual que ya hace _calcular_fin_temporada
	# en GameManager.gd).
	var zona_ascenso_activa: bool  = GameManager.nivel_division < GameManager.NIVEL_DIVISION_MAXIMO
	var zona_descenso_activa: bool = GameManager.nivel_division > 1

	# Filas de equipos
	for i in tabla.size():
		var e = tabla[i]
		# Antes se comparaba texto ("Tu Equipo" in nombre); ahora el club
		# puede llamarse de cualquier forma, así que usamos el campo
		# explícito "es_jugador" que ya viene de GameManager.get_clasificacion().
		var es_jugador   = e.get("es_jugador", false)
		var es_primero   = (i == 0) and zona_ascenso_activa
		var es_ultimo    = (i == tabla.size() - 1) and zona_descenso_activa

		var color_fondo: Color = COLOR_FONDO_TRANSPARENTE
		if es_primero:
			color_fondo = COLOR_ZONA_ASCENSO
		elif es_ultimo:
			color_fondo = COLOR_ZONA_DESCENSO

		var color_texto: Color = Color.WHITE
		if es_jugador:
			color_texto = Color(1.0, 0.85, 0.2)

		clasificacion_container.add_child(_crear_celda(str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, color_texto, color_fondo))
		clasificacion_container.add_child(_crear_celda_equipo(e["nombre"], es_jugador, color_texto, color_fondo))

		var celdas_numericas = [
			str(int(e["puntos"])), str(int(e["pg"])),
			str(int(e["pe"])),    str(int(e["pp"])),
			str(int(e["gf"])),    str(int(e["gc"]))
		]
		for texto in celdas_numericas:
			clasificacion_container.add_child(
				_crear_celda(texto, HORIZONTAL_ALIGNMENT_CENTER, color_texto, color_fondo)
			)


# ── Recibe "resultado" para saber exactamente qué pasó ───────────────────────
func _on_temporada_finalizada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int, resultado: String) -> void:
	_mostrar_popup_fin_temporada(posicion, total, fichas_bonus, tokens_ganados, resultado)

func _mostrar_popup_fin_temporada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int, resultado: String) -> void:
	if _popup_fin:
		_popup_fin.queue_free()

	_popup_fin = PanelContainer.new()
	_popup_fin.set_anchors_preset(Control.PRESET_FULL_RECT)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)

	# ── Trofeo solo si es campeón ──────────────────────────────────────────
	if resultado == "campeon" or resultado == "campeon_tope":
		var trophy = TextureRect.new()
		trophy.texture               = load("res://assets/images/trophy.png")
		trophy.custom_minimum_size   = Vector2(96, 96)
		trophy.stretch_mode          = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(trophy)

	# ── Título según resultado ─────────────────────────────────────────────
	var titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	match resultado:
		"campeon", "campeon_tope":
			titulo.text = "¡CAMPEÓN!"
			titulo.add_theme_color_override("font_color", Color("#F4C430"))
		"descenso":
			titulo.text = "DESCENSO"
			titulo.add_theme_color_override("font_color", Color("#FF4444"))
		_:
			titulo.text = "FIN DE TEMPORADA"
	vbox.add_child(titulo)

	# ── Subtítulo según resultado ──────────────────────────────────────────
	var subtitulo = Label.new()
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 18)
	var nombre_div = GameManager.get_nombre_division()
	match resultado:
		"campeon":
			subtitulo.text = "Asciendes a %s" % nombre_div
		"campeon_tope":
			subtitulo.text = "¡Eres el mejor equipo del mundo!"
		"descenso":
			subtitulo.text = "Desciendes a %s" % nombre_div
		_:
			subtitulo.text = "Quedas %dº — Sigues en %s" % [posicion, nombre_div]
	vbox.add_child(subtitulo)

	# ── Bonus de recompensa (solo si hay) ─────────────────────────────────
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
