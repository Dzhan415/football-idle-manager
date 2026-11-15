class_name Ui
extends RefCounted

# ─────────────────────────────────────────────────────────────────────────────
#  Ui — constantes y ayudas de interfaz compartidas por TODO el juego.
# ─────────────────────────────────────────────────────────────────────────────
# Mismo patrón que Utilidades.gd: todo es estático, así que se llama desde
# cualquier archivo sin instanciar nada ni tocar los autoloads:
#   Ui.crear_label("Hola", Ui.FUENTE_CUERPO, Ui.COLOR_BLANCO)
#
# CÓMO SE REPARTE EL TRABAJO DE "TAMAÑOS":
#   1. ESCALA GLOBAL (este archivo, aplicar_escala): el juego se diseña con una
#      base de 720 px de ancho. Al arrancar se calcula un factor según el ancho
#      REAL de la pantalla en dp, de forma que 1 px lógico = 0,75 dp en
#      cualquier móvil. Así un botón de 64 px mide ~48 dp en un móvil grande
#      y en uno pequeño, y el texto de 17 px mide ~12,75 dp en los dos.
#   2. TEMA GLOBAL (assets/theme/tema_juego.tres, activo desde Project
#      Settings → GUI → Theme → Custom): estilo de botones (tamaño táctil
#      mínimo, colores, estados), diálogos, listas desplegables y tamaño de
#      fuente por defecto. Sale de crear_tema() de este archivo.
#   3. CONSTANTES (este archivo): tamaños de fuente, márgenes e iconos para lo
#      que se crea por código en cada pestaña.
#
# Si cambias algo que afecte al tema (colores, altura de botón...), vuelve a
# generar el .tres: abre tools/GenerarTema.gd en el editor y pulsa
# File → Run (Ctrl+Mayús+X).

# ─────────────────────────────────────────
#  ESCALA
# ─────────────────────────────────────────
const BASE_ANCHO_PX: float        = 720.0   # = display/window/size/viewport_width
const DP_POR_PIXEL_LOGICO: float  = 0.75    # 1 px lógico = 0,75 dp
const ANCHO_DP_REFERENCIA: float  = 392.0   # tu Xiaomi (1080 px / 2,75)
const FACTOR_ESCALA_MIN: float    = 0.9
const FACTOR_ESCALA_MAX: float    = 1.8

# Si DisplayServer.get_display_safe_area() devolviera 0 arriba en el móvil
# (según el log "[Ui] ..." de adb logcat), sube esto (en px lógicos) para que
# el HUD no quede bajo la barra de estado. Con 0 se usa solo lo que dice Android.
const MARGEN_SUPERIOR_MIN_MOVIL: float = 0.0
const MARGEN_INFERIOR_MIN_MOVIL: float = 0.0

# ─────────────────────────────────────────
#  COLORES (paleta del proyecto)
# ─────────────────────────────────────────
const COLOR_VERDE_OSCURO: Color = Color("#0F4A24")
const COLOR_VERDE: Color        = Color("#1A7A3C")
const COLOR_VERDE_CLARO: Color  = Color("#2FA85A")
const COLOR_DORADO: Color       = Color("#F4C430")
const COLOR_BLANCO: Color       = Color("#FFFFFF")
const COLOR_PANEL: Color        = Color(0.04, 0.11, 0.07, 0.97)
const COLOR_BARRA: Color        = Color(0.039215688, 0.08627451, 0.15686275, 0.95)
# Punto de aviso ("aquí hay algo por hacer"): rojo con borde blanco para que se
# vea tanto sobre la barra oscura como sobre un botón verde.
const COLOR_AVISO: Color        = Color("#E5484D")
# Textos secundarios. Antes se usaba alfa 0.5 (casi ilegible sobre el fondo
# verde); 0.75 mantiene la jerarquía y se lee bien.
const COLOR_TEXTO_SUAVE: Color  = Color(1, 1, 1, 0.75)
const COLOR_TEXTO_TENUE: Color  = Color(1, 1, 1, 0.62)
const COLOR_TEXTO_OK: Color     = Color(0.6, 0.95, 0.65)

# ─────────────────────────────────────────
#  TAMAÑOS (px lógicos: ver nota de ESCALA)
# ─────────────────────────────────────────
const FUENTE_TITULO_GRANDE: int = 28
const FUENTE_TITULO: int        = 24
const FUENTE_SUBTITULO: int     = 20
const FUENTE_CUERPO: int        = 17   # = tamaño por defecto del tema (≈12,75 dp)
const FUENTE_PEQUENA: int       = 15
const FUENTE_MINI: int          = 13   # solo etiquetas cortas (rareza, notas)

const ALTO_BOTON: int           = 64   # ≈ 48 dp (mínimo táctil de Google)
const ANCHO_BOTON_CORTO: int    = 110  # "Fichar", "Mejorar", "Vender"...
const ANCHO_BOTON_MEDIO: int    = 150
const ALTO_NAV: int             = 72

const MARGEN_PANTALLA: int      = 14
const SEPARACION: int           = 12
const SEPARACION_FILA: int      = 8
const MARGEN_TARJETA_H: int     = 12
const MARGEN_TARJETA_V: int     = 10

const ICONO_TOKEN: int          = 28
const ICONO_TOKEN_PEQUENO: int  = 22
const ICONO_FILA: int           = 48

# Barra de navegación: false = arriba (como hasta ahora), true = abajo.
# Abajo es más cómodo para el pulgar, pero depende de que Android informe bien
# del margen inferior (barra de gestos / botones). Pruébalo con adb logcat.
const NAV_ABAJO: bool           = false
const NAV_TEXTO_MAX: int        = 12
const NAV_TEXTO_MIN: int        = 9
const NAV_ICONO: int            = 24

const FUENTE_TITULOS: FontFile = preload("res://assets/fonts/Oswald-Bold.ttf")
const FUENTE_TEXTO: FontFile   = preload("res://assets/fonts/Nunito-Regular.ttf")
const RUTA_TOKEN: String       = "res://assets/images/coin_gold.png"
# Título que Godot 4.6 pone por defecto a un ConfirmationDialog (siempre en inglés).
const TITULO_CONFIRMAR_GODOT: String = "Please Confirm..."

# ─────────────────────────────────────────
#  ESCALA Y ZONA SEGURA
# ─────────────────────────────────────────
static func es_movil() -> bool:
	return OS.has_feature("mobile")


# Ancho de la pantalla en dp. En PC se usa la referencia, para que la
# previsualización del editor se vea igual que en tu móvil.
static func ancho_dp(ventana: Window) -> float:
	if not es_movil():
		return ANCHO_DP_REFERENCIA
	var dpi: int = DisplayServer.screen_get_dpi()
	if dpi <= 0:
		return ANCHO_DP_REFERENCIA
	var px: float = float(ventana.size.x)
	if px <= 0.0:
		return ANCHO_DP_REFERENCIA
	return px / (float(dpi) / 160.0)


static func calcular_factor_escala(ventana: Window) -> float:
	var dp: float = maxf(ancho_dp(ventana), 1.0)
	var factor: float = (BASE_ANCHO_PX * DP_POR_PIXEL_LOGICO) / dp
	return clampf(factor, FACTOR_ESCALA_MIN, FACTOR_ESCALA_MAX)


static func aplicar_escala(ventana: Window) -> void:
	var factor: float = calcular_factor_escala(ventana)
	ventana.content_scale_factor = factor
	print("[Ui] ventana=%s dpi=%d ancho_dp=%.1f factor=%.3f ancho_logico=%.0f" % [
		ventana.size, DisplayServer.screen_get_dpi(), ancho_dp(ventana),
		factor, BASE_ANCHO_PX / factor
	])


# Márgenes de la zona segura (barra de estado, muescas, barra de gestos) en
# PÍXELES LÓGICOS, listos para usar en márgenes. En PC devuelve todo a 0.
static func margenes_seguros(ventana: Window) -> Dictionary:
	var m: Dictionary = {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	if not es_movil():
		return m
	var area: Rect2i      = DisplayServer.get_display_safe_area()
	var pantalla: Vector2i = DisplayServer.screen_get_size()
	if area.size.x > 0 and area.size.y > 0 and pantalla.x > 0 and pantalla.y > 0 and ventana.size.x > 0:
		var k: float = ventana.get_visible_rect().size.x / float(ventana.size.x)
		m["top"]    = maxf(0.0, float(area.position.y) * k)
		m["left"]   = maxf(0.0, float(area.position.x) * k)
		m["bottom"] = maxf(0.0, float(pantalla.y - area.end.y) * k)
		m["right"]  = maxf(0.0, float(pantalla.x - area.end.x) * k)
		print("[Ui] zona segura px=%s pantalla=%s -> logico=%s" % [area, pantalla, m])
	m["top"]    = maxf(m["top"], MARGEN_SUPERIOR_MIN_MOVIL)
	m["bottom"] = maxf(m["bottom"], MARGEN_INFERIOR_MIN_MOVIL)
	return m


# ─────────────────────────────────────────
#  CONSTRUCCIÓN DE NODOS
# ─────────────────────────────────────────
static func crear_label(texto: String, tamano: int = FUENTE_CUERPO, color: Color = COLOR_BLANCO,
		titulo: bool = false, ajustar_linea: bool = false) -> Label:
	var label := Label.new()
	label.text = texto
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	if titulo:
		label.add_theme_font_override("font", FUENTE_TITULOS)
	if ajustar_linea:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


# Icono de tamaño fijo. EXPAND_IGNORE_SIZE es imprescindible: sin él el nodo
# ignora custom_minimum_size y se dibuja al tamaño nativo de la imagen.
static func crear_icono(textura: Texture2D, lado: int) -> TextureRect:
	var icono := TextureRect.new()
	icono.texture             = textura
	icono.custom_minimum_size = Vector2(lado, lado)
	icono.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icono.mouse_filter        = Control.MOUSE_FILTER_IGNORE
	return icono


static func crear_icono_ruta(ruta: String, lado: int) -> TextureRect:
	var tex: Texture2D = null
	if ResourceLoader.exists(ruta):
		tex = load(ruta)
	return crear_icono(tex, lado)


static func crear_icono_token(lado: int = ICONO_TOKEN) -> TextureRect:
	return crear_icono_ruta(RUTA_TOKEN, lado)


# Barra de progreso (0..1) para obras y entrenamientos: fondo oscuro y relleno ámbar.
static func crear_barra_progreso() -> ProgressBar:
	var barra := ProgressBar.new()
	barra.min_value = 0.0
	barra.max_value = 1.0
	barra.step = 0.001
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, 12)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_theme_stylebox_override("background", crear_estilo(Color(0, 0, 0, 0.40), 6))
	barra.add_theme_stylebox_override("fill", crear_estilo(Color("#F4A100"), 6))
	return barra


# Confirmación de gastar tokens para terminar una obra o un entrenamiento.
# "padre" es el nodo al que se cuelga el diálogo (modal). Solo se llama si el
# coste es > 0: terminar gratis (quedan ≤ 60 s) no pide confirmación.
static func confirmar_gasto_tokens(padre: Node, nombre: String, n_tokens: int, accion: Callable) -> void:
	var dialogo := ConfirmationDialog.new()
	dialogo.title = padre.tr("COMUN_TERMINAR_CONFIRMAR_TITULO")
	dialogo.dialog_text = padre.tr("COMUN_TERMINAR_CONFIRMAR_UNO" if n_tokens == 1 else "COMUN_TERMINAR_CONFIRMAR").format({"nombre": nombre, "n": n_tokens})
	preparar_dialogo_texto(dialogo, padre.get_viewport().get_visible_rect().size.x)
	dialogo.get_ok_button().text = padre.tr("ESTADIO_RELLENO_PAGAR_UNO" if n_tokens == 1 else "ESTADIO_RELLENO_PAGAR").format({"n": n_tokens})
	dialogo.get_cancel_button().text = padre.tr("ESTADIO_RELLENO_ESPERAR")
	dialogo.confirmed.connect(func():
		accion.call()
		dialogo.queue_free()
	)
	dialogo.canceled.connect(dialogo.queue_free)
	padre.add_child(dialogo)
	dialogo.popup_centered()


# Punto de aviso para la esquina superior derecha de un botón. Se añade como
# hijo del botón (add_child) y se enciende/apaga con .visible. No recibe toques.
static func crear_punto_aviso(lado: int = 12) -> Panel:
	var punto := Panel.new()
	punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	punto.add_theme_stylebox_override("panel", crear_estilo(COLOR_AVISO, lado, Color.WHITE, 2))
	punto.anchor_left = 1.0
	punto.anchor_right = 1.0
	punto.anchor_top = 0.0
	punto.anchor_bottom = 0.0
	punto.offset_left = -(lado + 6)
	punto.offset_right = -6
	punto.offset_top = 6
	punto.offset_bottom = 6 + lado
	return punto


# Estilo plano reutilizable (tarjetas, paneles, popups por código).
static func crear_estilo(color_fondo: Color, radio: int = 10, color_borde: Color = Color(0, 0, 0, 0),
		ancho_borde: int = 0, margen_h: int = 0, margen_v: int = 0) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.set_corner_radius_all(radio)
	estilo.set_border_width_all(ancho_borde)
	estilo.border_color = color_borde
	estilo.content_margin_left   = margen_h
	estilo.content_margin_right  = margen_h
	estilo.content_margin_top    = margen_v
	estilo.content_margin_bottom = margen_v
	return estilo


# Panel de pestaña: ScrollContainer > margen > VBox. Devuelve el VBox donde
# la pestaña añade su contenido. (Se repetía igual en Club, Plantilla y Tienda.)
static func crear_pantalla_scroll(padre: Control, separacion: int = SEPARACION) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	padre.add_child(scroll)

	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_left", MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_right", MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_top", MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_bottom", MARGEN_PANTALLA)
	scroll.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", separacion)
	margen.add_child(vbox)
	return vbox


# Mete un nodo YA existente (el VBox de una escena) dentro de margen + scroll,
# sin tener que rehacer la escena. Las variables @onready que apunten a él o a
# sus hijos siguen siendo válidas (el nodo no se destruye, solo cambia de padre).
static func mover_a_scroll(contenido: Control, padre: Control) -> void:
	padre.remove_child(contenido)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	padre.add_child(scroll)
	var margen := crear_margen()
	scroll.add_child(margen)
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_child(contenido)


# Igual pero solo con margen (para pestañas que ya gestionan su propio scroll).
static func mover_a_margen(contenido: Control, padre: Control) -> void:
	padre.remove_child(contenido)
	var margen := crear_margen()
	margen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	padre.add_child(margen)
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_child(contenido)


static func crear_margen() -> MarginContainer:
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_left", MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_right", MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_top", MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_bottom", MARGEN_PANTALLA)
	return margen


# Envuelve un control en una tarjeta con fondo visible y márgenes.
static func envolver_tarjeta(contenido: Control, color_fondo: Color = Color(0, 0, 0, 0.35)) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",
		crear_estilo(color_fondo, 12, Color(1, 1, 1, 0.06), 1, MARGEN_TARJETA_H, MARGEN_TARJETA_V))
	panel.add_child(contenido)
	return panel


# Panel con aspecto de tarjeta y márgenes PROPIOS (sin MarginContainer
# intermedio). Úsalo cuando el código espera PanelContainer > contenido directo.
static func crear_panel_tarjeta(color_fondo: Color = Color(0, 0, 0, 0.35)) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",
		crear_estilo(color_fondo, 12, Color(1, 1, 1, 0.06), 1, MARGEN_TARJETA_H, MARGEN_TARJETA_V))
	return panel


# Hace que las etiquetas de un árbol de nodos se partan en líneas en vez de
# ensanchar su contenedor (un texto largo, sobre todo en pt_BR, podía forzar
# que toda la pestaña fuera más ancha que la pantalla). Solo toca las que no
# se recortan ni parten ya.
static func hacer_labels_flexibles(raiz: Node) -> void:
	for nodo in raiz.find_children("*", "Label", true, false):
		var etiqueta := nodo as Label
		if etiqueta.autowrap_mode == TextServer.AUTOWRAP_OFF and not etiqueta.clip_text:
			etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# Diálogo con texto que se parte en líneas y ancho según la pantalla
# (antes copiado en Tutorial.gd y TiendaTab.gd).
static func preparar_dialogo_texto(dialogo: AcceptDialog, ancho_pantalla: float) -> void:
	var etiqueta: Label = dialogo.get_label()
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size = Vector2(clampf(ancho_pantalla - 80.0, 240.0, 560.0), 0)
	dialogo.wrap_controls = true
	# Textos de los botones y del título por defecto. Es estática, así que no
	# hay tr(): se usa TranslationServer.translate. Se llama en cada apertura,
	# por lo que un cambio de idioma se nota sin recrear el diálogo.
	dialogo.ok_button_text = TranslationServer.translate("COMUN_ACEPTAR")
	if dialogo is ConfirmationDialog:
		(dialogo as ConfirmationDialog).cancel_button_text = TranslationServer.translate("COMUN_CANCELAR")
		# Solo se sustituye el título por defecto de Godot (o uno que ya
		# pusimos nosotros, para que siga el idioma si se reutiliza el diálogo).
		# Un título propio del diálogo se respeta.
		if dialogo.title == TITULO_CONFIRMAR_GODOT or dialogo.has_meta("titulo_confirmar_auto"):
			dialogo.title = TranslationServer.translate("COMUN_CONFIRMAR_TITULO")
			dialogo.set_meta("titulo_confirmar_auto", true)


# ─────────────────────────────────────────
#  SCROLL TÁCTIL
# ─────────────────────────────────────────
# Por defecto PanelContainer y Button tienen mouse_filter = STOP: se quedan
# con el toque y el ScrollContainer de debajo nunca se entera, así que solo
# se podía hacer scroll tocando huecos vacíos. Esta regla central pone PASS a
# todo Button/PanelContainer que entre DENTRO de un ScrollContainer. Se corta
# al llegar a una ventana (diálogos) y no toca lo que esté fuera de un scroll
# (popups superpuestos, barra de navegación...).
# Si un nodo dentro de un scroll tiene que seguir bloqueando el toque:
#   nodo.set_meta("bloquear_toque", true)
# Se llama UNA vez desde Main._enter_tree(), antes de que entren sus hijos.
# La zona muerta del scroll (para que un toque con temblor no cancele el
# botón) está en project.godot: gui/common/default_scroll_deadzone.
static func activar_scroll_tactil(arbol: SceneTree) -> void:
	if not arbol.node_added.is_connected(_on_nodo_anadido):
		arbol.node_added.connect(_on_nodo_anadido)


static func _on_nodo_anadido(nodo: Node) -> void:
	if not (nodo is Button or nodo is PanelContainer):
		return
	var control := nodo as Control
	if control.mouse_filter != Control.MOUSE_FILTER_STOP or control.has_meta("bloquear_toque"):
		return
	var padre: Node = nodo.get_parent()
	while padre != null and not (padre is Window):
		if padre is ScrollContainer:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		padre = padre.get_parent()


# ─────────────────────────────────────────
#  TEMA GLOBAL
# ─────────────────────────────────────────
static func _caja(fondo: Color, borde: Color = Color(0, 0, 0, 0), ancho_borde: int = 0, radio: int = 12,
		mh: int = 16, mv: int = 16) -> StyleBoxFlat:
	return crear_estilo(fondo, radio, borde, ancho_borde, mh, mv)


static func crear_tema() -> Theme:
	var tema := Theme.new()
	tema.default_font = FUENTE_TEXTO
	tema.default_font_size = FUENTE_CUERPO

	# ── Label ──
	tema.set_color("font_color", "Label", COLOR_BLANCO)

	# ── Button: tamaño táctil ≥ ALTO_BOTON y estados bien visibles ──
	# Alto = línea de texto (~24) + 2 × 20 de margen ≈ 64 px.
	var mv: int = 20
	tema.set_stylebox("normal", "Button", _caja(COLOR_VERDE, COLOR_VERDE_CLARO, 2, 12, 18, mv))
	tema.set_stylebox("hover", "Button", _caja(Color("#238F49"), COLOR_VERDE_CLARO, 2, 12, 18, mv))
	tema.set_stylebox("pressed", "Button", _caja(COLOR_VERDE_OSCURO, COLOR_DORADO, 2, 12, 18, mv))
	tema.set_stylebox("disabled", "Button", _caja(Color(0.07, 0.17, 0.11, 0.92), Color(0.22, 0.38, 0.28), 1, 12, 18, mv))
	tema.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	tema.set_color("font_color", "Button", COLOR_BLANCO)
	tema.set_color("font_hover_color", "Button", COLOR_BLANCO)
	tema.set_color("font_pressed_color", "Button", COLOR_DORADO)
	tema.set_color("font_focus_color", "Button", COLOR_BLANCO)
	tema.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.55))
	tema.set_constant("h_separation", "Button", 8)
	tema.set_constant("icon_max_width", "Button", ICONO_TOKEN)

	# OptionButton (lista de idiomas) usa los mismos estados.
	for estado in ["normal", "hover", "pressed", "disabled"]:
		tema.set_stylebox(estado, "OptionButton", tema.get_stylebox(estado, "Button"))
	tema.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	tema.set_color("font_color", "OptionButton", COLOR_BLANCO)
	tema.set_color("font_hover_color", "OptionButton", COLOR_BLANCO)
	tema.set_color("font_pressed_color", "OptionButton", COLOR_BLANCO)

	# ── Variante compacta para botones secundarios dentro de filas ──
	tema.set_type_variation("BotonCompacto", "Button")
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var e: StyleBoxFlat = (tema.get_stylebox(estado, "Button") as StyleBoxFlat).duplicate()
		e.content_margin_top = 16
		e.content_margin_bottom = 16
		tema.set_stylebox(estado, "BotonCompacto", e)

	# ── Botones de la barra de navegación ──
	tema.set_type_variation("BotonNav", "Button")
	var nav_normal := _caja(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 2, 2)
	var nav_hover := _caja(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 0, 0, 2, 2)
	var nav_activo := _caja(Color(0.10, 0.36, 0.20, 0.9), COLOR_DORADO, 0, 0, 2, 2)
	nav_activo.border_width_top = 3
	tema.set_stylebox("normal", "BotonNav", nav_normal)
	tema.set_stylebox("hover", "BotonNav", nav_hover)
	tema.set_stylebox("pressed", "BotonNav", nav_activo)
	tema.set_stylebox("hover_pressed", "BotonNav", nav_activo)
	tema.set_stylebox("focus", "BotonNav", StyleBoxEmpty.new())

	# ── LineEdit ──
	var campo := _caja(Color(0.03, 0.09, 0.06, 0.95), Color(0.17, 0.55, 0.30), 2, 10, 14, 14)
	tema.set_stylebox("normal", "LineEdit", campo)
	tema.set_stylebox("focus", "LineEdit", _caja(Color(0.03, 0.09, 0.06, 0.95), COLOR_DORADO, 2, 10, 14, 14))
	tema.set_color("font_color", "LineEdit", COLOR_BLANCO)
	tema.set_font_size("font_size", "LineEdit", FUENTE_SUBTITULO)

	# ── Listas desplegables (OptionButton) ──
	tema.set_stylebox("panel", "PopupMenu", _caja(COLOR_PANEL, Color(0.17, 0.55, 0.30), 2, 8, 6, 6))
	tema.set_stylebox("hover", "PopupMenu", _caja(COLOR_VERDE, Color(0, 0, 0, 0), 0, 6, 8, 8))
	tema.set_constant("v_separation", "PopupMenu", 26)
	tema.set_constant("item_start_padding", "PopupMenu", 14)
	tema.set_constant("item_end_padding", "PopupMenu", 14)
	tema.set_font_size("font_size", "PopupMenu", FUENTE_SUBTITULO)
	tema.set_color("font_color", "PopupMenu", COLOR_BLANCO)
	tema.set_color("font_hover_color", "PopupMenu", COLOR_BLANCO)

	# ── Ventanas / diálogos ──
	# Las de Godot por defecto son grises con título de 36 px y la "×" de 16 px.
	var alto_titulo: int = 52
	tema.set_constant("title_height", "Window", alto_titulo)
	tema.set_font_size("title_font_size", "Window", FUENTE_SUBTITULO)
	tema.set_color("title_color", "Window", COLOR_DORADO)
	for nombre in ["embedded_border", "embedded_unfocused_border"]:
		var borde := _caja(COLOR_PANEL, COLOR_DORADO if nombre == "embedded_border" else Color(0.17, 0.55, 0.30), 2, 14, 16, 16)
		borde.content_margin_top = alto_titulo - 4
		borde.content_margin_bottom = 16
		borde.expand_margin_top = alto_titulo - 4
		tema.set_stylebox(nombre, "Window", borde)
	# El cuerpo del diálogo (debajo del título) lo pinta "panel": tiene que ser
	# OPACO y con margen interior, o se ve el juego a través y el texto toca el borde.
	var cuerpo := _caja(COLOR_PANEL, COLOR_DORADO, 0, 0, 20, 16)
	cuerpo.border_width_left = 2
	cuerpo.border_width_right = 2
	cuerpo.border_width_bottom = 2
	tema.set_stylebox("panel", "AcceptDialog", cuerpo)
	tema.set_stylebox("panel", "ConfirmationDialog", cuerpo)

	# ── Separación por defecto entre elementos (antes 4 px, se veía apretado) ──
	tema.set_constant("separation", "VBoxContainer", SEPARACION_FILA)
	tema.set_constant("separation", "HBoxContainer", SEPARACION_FILA)
	return tema
