class_name BarraNavegacion
extends PanelContainer

# ─────────────────────────────────────────────────────────────────────────────
#  BarraNavegacion — sustituye a la barra de pestañas del TabContainer.
# ─────────────────────────────────────────────────────────────────────────────
# El TabContainer sigue existiendo y manda (tab_changed, current_tab...),
# así que Main.gd y el tutorial no cambian.
# Esta barra solo lo "refleja": un botón por pestaña, todos del MISMO ancho
# (el ancho total se reparte entre las pestañas visibles: ahora siempre 8,
# porque Liga y Copa viven juntas dentro de "Partidos").
#
# Cada botón lleva un emoji arriba y el nombre abajo. El texto se encoge solo
# (de NAV_TEXTO_MAX a NAV_TEXTO_MIN) hasta que cabe en su ancho.

# Emoji de cada pestaña, MISMO orden que el TabContainer de Main.tscn:
# Club, Mercado, Plantilla, Estadio, Partidos, Historial, Tienda, Ajustes.
const ICONOS: Array[String] = ["⚽", "🤝", "👥", "🏟️", "🏆", "📊", "🛒", "⚙️"]

const COLOR_TEXTO_ACTIVO: Color   = Color("#F4C430")
const COLOR_TEXTO_INACTIVO: Color = Color(1, 1, 1, 0.85)

var _tabs: TabContainer
var _hbox: HBoxContainer
var _grupo: ButtonGroup = ButtonGroup.new()
var _botones: Array[Button] = []
var _iconos: Array[Label] = []
var _textos: Array[Label] = []
# Puntos de aviso por índice de pestaña (se crean al pedirlos con poner_aviso).
var _avisos: Dictionary = {}


func _init() -> void:
	# Fondo propio (el mismo azul oscuro del TopBar) y una línea fina arriba.
	var estilo := Ui.crear_estilo(Ui.COLOR_BARRA, 0, Color(0.17, 0.55, 0.30), 0, 0, 0)
	estilo.border_width_top = 2
	add_theme_stylebox_override("panel", estilo)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	_hbox = HBoxContainer.new()
	_hbox.add_theme_constant_override("separation", 0)
	add_child(_hbox)


# Se llama una vez, con el TabContainer ya construido.
func configurar(tabs: TabContainer) -> void:
	_tabs = tabs
	_tabs.tabs_visible = false

	for i in range(_tabs.get_tab_count()):
		_crear_boton(i)

	_tabs.tab_changed.connect(_on_tab_changed)
	refrescar()


# Margen inferior extra (zona segura) cuando la barra va abajo.
func aplicar_margen_inferior(extra: float) -> void:
	var estilo := get_theme_stylebox("panel") as StyleBoxFlat
	if estilo == null:
		return
	estilo = estilo.duplicate()
	estilo.content_margin_bottom = extra
	add_theme_stylebox_override("panel", estilo)


func _crear_boton(indice: int) -> void:
	var boton := Button.new()
	boton.theme_type_variation = &"BotonNav"
	boton.toggle_mode = true
	boton.button_group = _grupo
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.custom_minimum_size = Vector2(0, Ui.ALTO_NAV)
	boton.clip_contents = true
	boton.pressed.connect(func(): _tabs.current_tab = indice)
	boton.resized.connect(func(): _ajustar_texto(indice))

	# Contenido: emoji + nombre. mouse_filter IGNORE para que el toque llegue
	# al botón entero (toda la celda es zona táctil).
	var columna := VBoxContainer.new()
	columna.set_anchors_preset(Control.PRESET_FULL_RECT)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override("separation", 0)
	boton.add_child(columna)

	var icono := Label.new()
	icono.text = ICONOS[indice] if indice < ICONOS.size() else "•"
	icono.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icono.add_theme_font_size_override("font_size", Ui.NAV_ICONO)
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(icono)

	var texto := Label.new()
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texto.clip_text = true
	texto.add_theme_font_size_override("font_size", Ui.NAV_TEXTO_MAX)
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(texto)

	_hbox.add_child(boton)
	_botones.append(boton)
	_iconos.append(icono)
	_textos.append(texto)


# Enciende o apaga el punto de aviso de una pestaña (esquina superior derecha).
func poner_aviso(indice: int, mostrar: bool) -> void:
	if indice < 0 or indice >= _botones.size():
		return
	if not _avisos.has(indice):
		if not mostrar:
			return
		var punto := Ui.crear_punto_aviso()
		_botones[indice].add_child(punto)
		_avisos[indice] = punto
	(_avisos[indice] as Control).visible = mostrar


# Repinta títulos, visibilidad y la pestaña activa. Main.gd lo llama al
# cambiar el idioma.
func refrescar() -> void:
	if _tabs == null:
		return
	for i in range(_botones.size()):
		_botones[i].visible = not _tabs.is_tab_hidden(i)
		_textos[i].text = _tabs.get_tab_title(i)
		_ajustar_texto(i)
	_on_tab_changed(_tabs.current_tab)


func _on_tab_changed(indice: int) -> void:
	for i in range(_botones.size()):
		var activo: bool = (i == indice)
		# set_pressed_no_signal NO desmarca al resto del ButtonGroup, así que
		# se marca/desmarca cada botón a mano (si no, las pestañas por las que
		# ya has pasado se quedaban iluminadas).
		_botones[i].set_pressed_no_signal(activo)
		_textos[i].add_theme_color_override("font_color", COLOR_TEXTO_ACTIVO if activo else COLOR_TEXTO_INACTIVO)


# Busca el mayor tamaño de letra (entre MAX y MIN) con el que el nombre cabe
# en su celda. Si ni al mínimo cabe, se recorta con "…".
func _ajustar_texto(indice: int) -> void:
	if indice < 0 or indice >= _textos.size():
		return
	var etiqueta: Label = _textos[indice]
	var disponible: float = _botones[indice].size.x - 6.0
	var fuente: Font = etiqueta.get_theme_default_font()
	var tamano: int = Ui.NAV_TEXTO_MAX
	if disponible > 0.0 and fuente != null and etiqueta.text != "":
		while tamano > Ui.NAV_TEXTO_MIN:
			if fuente.get_string_size(etiqueta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x <= disponible:
				break
			tamano -= 1
	etiqueta.add_theme_font_size_override("font_size", tamano)
