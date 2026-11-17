extends Node

@onready var fichas_label: Label  = $CanvasLayer/UI/TopBar/HBoxContainer/FichasLabel
@onready var fps_label: Label     = $CanvasLayer/UI/TopBar/HBoxContainer/FpsLabel
@onready var tokens_label: Label  = $CanvasLayer/UI/TopBar/HBoxContainer/TokensLabel

# Tamaño consistente con el resto del juego (mismo criterio que
# los demás iconos de moneda).
const TAMANO_ICONO_TOKEN: Vector2 = Vector2(Ui.ICONO_TOKEN, Ui.ICONO_TOKEN)

# ── Tutorial ───────────────────────────────────────────────────────────────
# Clave del mensaje de cada pestaña, en el MISMO orden que el TabContainer:
# Club → Mercado → Plantilla → Estadio → Partidos → Historial → Tienda → Ajustes.
# "" = esa pestaña no tiene mensaje propio (Ajustes, ahora mismo).
# Partidos (Liga + Copa) tiene dos mensajes: la clave de aquí ("liga") es solo
# la de reserva; la real la da _clave_de_pestana() según la página visible.
# Son identificadores (flags del save): NO se traducen.
# Si algún día cambias el orden de las pestañas, cambia también este array
# y CLAVES_TITULO_PESTANA.
const CLAVES_POR_PESTANA: Array[String] = [
	"club", "mercado", "plantilla", "estadio", "liga", "historial", "tienda", ""
]

# Clave de traducción del título de cada pestaña, MISMO orden que arriba.
const CLAVES_TITULO_PESTANA: Array[String] = [
	"COMUN_PESTANA_CLUB", "COMUN_PESTANA_MERCADO", "COMUN_PESTANA_PLANTILLA",
	"COMUN_PESTANA_ESTADIO", "COMUN_PESTANA_PARTIDOS",
	"COMUN_PESTANA_HISTORIAL", "COMUN_PESTANA_TIENDA", "COMUN_PESTANA_AJUSTES",
]

var _tabs: TabContainer
var _dialogo_ayuda: AcceptDialog
# Pestaña Partidos (Liga + Copa). Ver Partidos.gd.
var _partidos: Partidos

# Barra de navegación propia (pestañas del mismo ancho). Ver BarraNavegacion.gd.
var _nav: BarraNavegacion
# Estilo del TopBar, copiado para poder sumarle el margen de la barra de estado.
var _estilo_topbar: StyleBoxFlat

# ── Manual (Bloque 5) ───────────────────────────────────────────────────────
# Secciones del Manual completo. Cada sección guarda su id (identificador
# interno, no se traduce) y la CLAVE de su título. El texto NO está aquí:
# se genera al abrir la sección en _texto_seccion_manual(), a partir de las
# claves MANUAL_* del CSV (así siempre sale en el idioma actual).
# "divisiones" no tiene texto: es una tabla generada por código en
# _rellenar_tabla_divisiones().
# Los títulos de la barra lateral son cortos a propósito: la barra mide
# 160 px y un título largo la ensancharía a costa del texto.
const SECCIONES_MANUAL: Array[Dictionary] = [
	{"id": "divisiones", "titulo": "MANUAL_SECCION_DIVISIONES"},
	{"id": "prestigio",  "titulo": "MANUAL_SECCION_PRESTIGIO"},
	{"id": "economia",   "titulo": "MANUAL_SECCION_ECONOMIA"},
	{"id": "obras",      "titulo": "MANUAL_SECCION_OBRAS"},
	{"id": "overall",    "titulo": "MANUAL_SECCION_OVERALL"},
	{"id": "ayudas",     "titulo": "MANUAL_SECCION_AYUDAS"},
]

# Párrafos de cada sección, en orden. Se unen con una línea en blanco
# (el CSV no admite saltos de línea dentro de las celdas).
const PARRAFOS_MANUAL: Dictionary = {
	"prestigio": [
		"MANUAL_PRESTIGIO_TITULO", "MANUAL_PRESTIGIO_P1", "MANUAL_PRESTIGIO_P2",
		"MANUAL_PRESTIGIO_P3", "MANUAL_PRESTIGIO_P4", "MANUAL_PRESTIGIO_P5",
	],
	"economia": [
		"MANUAL_ECONOMIA_FICHAS_TITULO", "MANUAL_ECONOMIA_FICHAS_P1", "MANUAL_ECONOMIA_FICHAS_PREMIO",
		"MANUAL_ECONOMIA_FICHAS_P2",
		"MANUAL_ECONOMIA_TOKENS_TITULO", "MANUAL_ECONOMIA_TOKENS_P1", "MANUAL_ECONOMIA_TOKENS_P2",
		"MANUAL_ECONOMIA_TOKENS_P3",
		"MANUAL_ECONOMIA_RELLENO_TITULO", "MANUAL_ECONOMIA_RELLENO_P1",
		"MANUAL_ECONOMIA_LOTES_TITULO", "MANUAL_ECONOMIA_LOTES_P1", "MANUAL_ECONOMIA_LOTES_P2",
	],
	"obras": [
		"MANUAL_OBRAS_TITULO", "MANUAL_OBRAS_P1", "MANUAL_OBRAS_P2", "MANUAL_OBRAS_P3", "MANUAL_OBRAS_P4",
	],
	"overall": [
		"MANUAL_OVERALL_TITULO", "MANUAL_OVERALL_P1", "MANUAL_OVERALL_P2",
		"MANUAL_OVERALL_P3", "MANUAL_OVERALL_P4", "MANUAL_OVERALL_P5",
	],
	"ayudas": [
		"MANUAL_AYUDAS_VIDEOS_TITULO", "MANUAL_AYUDAS_VIDEOS_P1", "MANUAL_AYUDAS_VIDEOS_P2",
		"MANUAL_AYUDAS_OFFLINE_TITULO", "MANUAL_AYUDAS_OFFLINE_P1",
		"MANUAL_AYUDAS_BOOST_TITULO", "MANUAL_AYUDAS_BOOST_P1",
	],
}

# Números que aparecen en el texto del Manual. Van como placeholders (los
# textos del CSV llevan {tokens_prestigio}, {pct_produccion}...) y se leen
# de las constantes de GameManager, así que cambiar el balance se refleja
# solo en el Manual, sin tocar las traducciones.
# Número decimal para el texto: sin ".0" si es entero y con coma decimal en
# es y pt_BR (en inglés, punto). Se usa para los bonos de overall (0,5; 0,2...).
func _dec(valor: float) -> String:
	if is_equal_approx(valor, roundf(valor)):
		return str(roundi(valor))
	var texto: String = "%.1f" % valor
	if GameManager.idioma_actual() != "en":
		texto = texto.replace(".", ",")
	return texto

# OJO: tiene que coincidir con MAX_OFFLINE_SEGUNDOS (8 h), que hoy es una
# constante LOCAL dentro de GameManager.cargar() y por eso no se puede leer
# desde aquí. Si algún día se sube a constante de clase, leerla de allí.
const HORAS_OFFLINE_MANUAL: int = 8

func _numeros_manual() -> Dictionary:
	return {
		"tokens_prestigio": GameManager.TOKENS_POR_PRESTIGIO,
		# Premio de fin de temporada (ver _fichas_participacion() en GameManager).
		"pct_segundo": roundi(GameManager.FRACCION_PREMIO_SEGUNDO * 100.0),
		"pct_ultimo": roundi(GameManager.FRACCION_PREMIO_ULTIMO * 100.0),
		"pct_produccion": roundi(GameManager.PRESTIGIO_BONUS_PRODUCCION_POR_NIVEL * 100.0),
		"ovr_inicio": GameManager.BONUS_OVR_INICIAL_POR_PRESTIGIO,
		"ovr_rivales": GameManager.BONUS_OVR_POR_PRESTIGIO,
		"coste_pct": roundi(GameManager.BONUS_COSTE_PORCENTAJE_POR_PRESTIGIO * 100.0),
		"niveles_token": GameManager.INTERVALO_HITO_TOKENS,
		"coste_palco": GameManager.COSTE_TOKEN_PALCO_VIP,
		"coste_academia": GameManager.COSTE_TOKEN_ACADEMIA,
		"coste_entrenador": GameManager.COSTE_TOKEN_DESBLOQUEO_ENTRENADOR,
		"coste_boost": GameManager.BOOST_COSTE_TOKENS,
		"coste_hueco": GameManager.COSTE_TOKEN_HUECO_PREMIUM,
		# El precio premium no tiene constantes propias: se deduce de los
		# umbrales de _calcular_tokens_premium() (overall bajo / muy alto).
		"premium_min": GameManager._calcular_tokens_premium(0),
		"premium_max": GameManager._calcular_tokens_premium(100000),
		"rotar_min": GameManager.COSTE_ROTACION_TRAMO_4,
		"rotar_max": GameManager.COSTE_ROTACION_TRAMO_1,
		# Tokens: nombre del club y relleno con tokens (se recalibra con el
		# registro: cambiar MINUTOS_POR_TOKEN se refleja solo en el Manual).
		"coste_nombre": GameManager.COSTE_TOKEN_CAMBIO_NOMBRE,
		"minutos_token": roundi(GameManager.MINUTOS_POR_TOKEN),
		# Lotes normales de la tienda (horas de producción).
		"lote_pequeno_h": GameManager.LOTE_PEQUENO_HORAS,
		"lote_mediano_h": GameManager.LOTE_MEDIANO_HORAS,
		"lote_mediano_tokens": GameManager.LOTE_MEDIANO_TOKENS,
		"lote_grande_h": GameManager.LOTE_GRANDE_HORAS,
		"lote_grande_tokens": GameManager.LOTE_GRANDE_TOKENS,
		# Vídeos, offline y boost.
		"video_min": roundi(GameManager.VIDEO_RECOMPENSA_MINUTOS),
		"video_especial_min": roundi(GameManager.VIDEO_ESPECIAL_RECOMPENSA_MINUTOS),
		"ciclo_especial": GameManager.VIDEOS_POR_CICLO_ESPECIAL,
		"cooldown_min": roundi(GameManager.VIDEO_COOLDOWN_SEGUNDOS / 60.0),
		"max_videos": GameManager.VIDEOS_MAXIMOS_DIA,
		# Obras y entrenamientos con tiempo.
		"obras_huecos": GameManager.OBRA_HUECOS,
		"max_videos_obras": GameManager.VIDEOS_OBRA_MAXIMOS_DIA,
		"max_videos_entrenos": GameManager.VIDEOS_ENTRENAMIENTO_MAXIMOS_DIA,
		"entrenos_huecos": GameManager.ENTRENAMIENTO_HUECOS,
		"token_min": roundi(GameManager.ACELERAR_SEGUNDOS_POR_TOKEN / 60.0),
		"gratis_seg": GameManager.ACELERAR_GRATIS_SEGUNDOS,
		"video_obra_min": roundi(GameManager.VIDEO_ACELERAR_SEGUNDOS / 60.0),
		"offline_doble_min": roundi(GameManager.OFFLINE_DOBLE_MINUTOS_MINIMOS),
		"horas_offline": HORAS_OFFLINE_MANUAL,
		"boost_mult": roundi(GameManager.BOOST_MULTIPLICADOR),
		"boost_horas": roundi(GameManager.BOOST_DURACION_SEGUNDOS / 3600.0),
		# Overall: topes BASE (en el ciclo actual suben BONUS_OVR_POR_PRESTIGIO
		# por cada Prestigio, y el texto lo explica con {ovr_rivales}).
		"tope_total": GameManager.OVERALL_MAXIMO_ABSOLUTO,
		"tope_mercado": GameManager.OVERALL_MAXIMO_EQUIPO,
		"entrenador_max": GameManager.entrenador_bono_maximo(),
		"entrenamiento_ref": GameManager.entrenamiento_bono_maximo(),
		"rotacion_h": roundi(GameManager.ROTACION_MERCADO_SEGUNDOS / 3600.0),
		"rotacion_premium_h": roundi(GameManager.ROTACION_MERCADO_PREMIUM_SEGUNDOS / 3600.0),
		# Entrenador.
		"division_entrenador": GameManager.nombre_division_por_nivel(GameManager.DIVISION_DESBLOQUEO_ENTRENADOR),
		"nivel_max_edificio": GameManager.NIVEL_MAXIMO_EDIFICIO,
		"ovr_entrenador": _dec(GameManager.ENTRENADOR_BONUS_OVR_POR_NIVEL),
		"pct_prod_entrenador": roundi(GameManager.ENTRENADOR_BONUS_PRODUCCION_POR_NIVEL * 100.0),
		"pct_prod_entrenador_max": roundi(GameManager.ENTRENADOR_BONUS_PRODUCCION_POR_NIVEL * GameManager.NIVEL_MAXIMO_EDIFICIO * 100.0),
		# Entrenamiento de jugadores, por rareza (décimas por nivel / 10).
		"nivel_max_entr": GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR,
		"ovr_normal": _dec(GameManager.decimas_entrenamiento_por_nivel("Normal") / 10.0),
		"ovr_destacado": _dec(GameManager.decimas_entrenamiento_por_nivel("Destacado") / 10.0),
		"ovr_estrella": _dec(GameManager.decimas_entrenamiento_por_nivel("Estrella") / 10.0),
		"max_normal": _dec(GameManager.decimas_entrenamiento_por_nivel("Normal") * GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR / 10.0),
		"max_destacado": _dec(GameManager.decimas_entrenamiento_por_nivel("Destacado") * GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR / 10.0),
		"max_estrella": _dec(GameManager.decimas_entrenamiento_por_nivel("Estrella") * GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR / 10.0),
	}

var _manual_panel: Control
var _manual_margen: MarginContainer
var _manual_titulo: Label
var _manual_boton_volver: Button
var _manual_label_contenido: Label
var _manual_grid_divisiones: GridContainer
var _manual_botones_seccion: Dictionary = {}
var _manual_seccion_actual: String = ""

# _enter_tree corre ANTES que el de los hijos: así la regla de scroll táctil
# ya está activa cuando las pestañas construyen su interfaz (ver Ui.gd).
func _enter_tree() -> void:
	Ui.activar_scroll_tactil(get_tree())


func _ready() -> void:
	# Escala por dispositivo ANTES de construir nada (ver Ui.gd).
	Ui.aplicar_escala(get_window())
	get_window().size_changed.connect(_on_ventana_redimensionada)

	GameManager.fichas_actualizadas.connect(_on_fichas_actualizadas)
	GameManager.produccion_actualizada.connect(_on_produccion_actualizada)
	GameManager.boost_actualizado.connect(_actualizar_fps_label)
	GameManager.tokens_actualizados.connect(_on_tokens_actualizados)
	GameManager.idioma_cambiado.connect(_on_idioma_cambiado)
	_on_fichas_actualizadas(GameManager.fichas)
	_on_produccion_actualizada(GameManager.fichas_por_segundo)
	_on_tokens_actualizados(GameManager.tokens)
	_mostrar_offline_earnings()
	_ajustar_icono_token_topbar()
	fps_label.add_theme_color_override("font_color", Color("#F4C430"))
	_configurar_topbar()
	_iniciar_tutorial()
	_crear_boton_ayuda()
	_construir_manual()
	_aplicar_zona_segura()

	# Ganancias por haber dejado la app en segundo plano SIN que Android la
	# matara (el cálculo está en GameManager.acreditar_ausencia()).
	GameManager.offline_earnings_recibidas.connect(func(_f, _s): _mostrar_offline_earnings())


# Al volver de segundo plano Android puede haber cambiado la zona segura
# (rotación, barra de gestos...). Se recalcula.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_aplicar_zona_segura()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_atras()


# Botón "atrás" de Android. Requiere application/config/quit_on_go_back=false
# en project.godot (si no, Godot cierra la app antes de llegar aquí).
# Orden: Manual → popup abierto → volver a Club → (ya en Club) guardar y salir.
func _on_atras() -> void:
	if _manual_panel != null and _manual_panel.visible:
		_cerrar_manual()
		return
	for nodo in get_tree().root.find_children("*", "AcceptDialog", true, false):
		var dialogo := nodo as AcceptDialog
		if dialogo != null and dialogo.visible:
			# canceled hace lo mismo que la "×": quien lo escucha libera el popup.
			dialogo.canceled.emit()
			dialogo.hide()
			return
	if _tabs != null and _tabs.current_tab != 0:
		_tabs.current_tab = 0
		return
	GameManager.guardar()
	get_tree().quit()


func _on_ventana_redimensionada() -> void:
	Ui.aplicar_escala(get_window())
	_aplicar_zona_segura()


# HUD de arriba: textos más grandes, producción ocupando el hueco central y
# tokens + "?" pegados a la derecha.
func _configurar_topbar() -> void:
	fichas_label.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
	fps_label.add_theme_font_size_override("font_size", Ui.FUENTE_CUERPO)
	tokens_label.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
	fps_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var caja: Control = get_node_or_null("CanvasLayer/UI/TopBar/HBoxContainer")
	if caja != null:
		caja.add_theme_constant_override("separation", 12)
		caja.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Sin hueco entre HUD, barra de navegación y contenido (el tema global pone
	# 8 px de separación por defecto y dejaba ver el fondo entre las piezas).
	var ui_raiz: Control = get_node_or_null("CanvasLayer/UI")
	if ui_raiz != null:
		ui_raiz.add_theme_constant_override("separation", 0)
	var topbar: PanelContainer = get_node_or_null("CanvasLayer/UI/TopBar")
	if topbar != null:
		var base := topbar.get_theme_stylebox("panel") as StyleBoxFlat
		if base != null:
			_estilo_topbar = base.duplicate()
			_estilo_topbar.content_margin_left = Ui.MARGEN_PANTALLA
			_estilo_topbar.content_margin_right = Ui.MARGEN_PANTALLA
			_estilo_topbar.content_margin_top = 8
			_estilo_topbar.content_margin_bottom = 8
			topbar.add_theme_stylebox_override("panel", _estilo_topbar)


# Aplica la zona segura (barra de estado, muescas, barra de gestos): el HUD
# empieza debajo de la barra de estado, pero su fondo la cubre.
func _aplicar_zona_segura() -> void:
	var m: Dictionary = Ui.margenes_seguros(get_window())
	var ui: Control = get_node_or_null("CanvasLayer/UI")
	if ui != null:
		ui.offset_left = m["left"]
		ui.offset_right = -m["right"]
		ui.offset_bottom = -m["bottom"]
		ui.offset_top = 0.0
	if _estilo_topbar != null:
		_estilo_topbar.content_margin_top = 8.0 + m["top"]
	if _manual_margen != null:
		_manual_margen.add_theme_constant_override("margin_top", 16 + int(m["top"]))
		_manual_margen.add_theme_constant_override("margin_bottom", 16 + int(m["bottom"]))
		_manual_margen.add_theme_constant_override("margin_left", 16 + int(m["left"]))
		_manual_margen.add_theme_constant_override("margin_right", 16 + int(m["right"]))

func _on_fichas_actualizadas(cantidad: float) -> void:
	fichas_label.text = "💵 " + Utilidades.formatear_numero(cantidad)

func _on_produccion_actualizada(_fps: float) -> void:
	_actualizar_fps_label()

# Con el boost activo se muestra la producción ya duplicada, con un ⚡ para
# que se note que es temporal. El valor base de GameManager no se toca.
func _actualizar_fps_label() -> void:
	var fps: float = GameManager.fichas_por_segundo
	if GameManager.boost_activo():
		fps_label.text = "+%.2f/s ⚡" % (fps * GameManager.BOOST_MULTIPLICADOR)
	else:
		fps_label.text = "+%.2f/s" % fps

func _on_tokens_actualizados(cantidad: int) -> void:
	tokens_label.text = str(cantidad)

# ── Cambio de idioma ───────────────────────────────────────────────────────
# Patrón (a): repinta lo estático (títulos de pestañas, textos fijos del
# Manual) y, si el Manual está abierto, vuelve a generar la sección visible.
# El parámetro es opcional por si la señal emite el código de idioma.
func _on_idioma_cambiado(_idioma = null) -> void:
	_aplicar_titulos_pestanas()
	_aplicar_textos_manual()
	if _manual_panel != null and _manual_panel.visible:
		_mostrar_seccion_manual(_manual_seccion_actual)

# Títulos de las pestañas del TabContainer. Se llama al arrancar (desde
# _iniciar_tutorial, en cuanto _tabs existe) y en cada cambio de idioma.
func _aplicar_titulos_pestanas() -> void:
	if _tabs == null:
		return
	var total: int = mini(_tabs.get_tab_count(), CLAVES_TITULO_PESTANA.size())
	for i in range(total):
		_tabs.set_tab_title(i, tr(CLAVES_TITULO_PESTANA[i]))
	if _nav != null:
		_nav.refrescar()

# ── Tutorial ───────────────────────────────────────────────────────────────
func _iniciar_tutorial() -> void:
	# Busco el TabContainer por tipo, así no dependo de una ruta que no conozco.
	var encontrados: Array[Node] = find_children("*", "TabContainer", true, false)
	if encontrados.is_empty():
		push_warning("Tutorial: no se encontró ningún TabContainer bajo Main.")
		return
	_tabs = encontrados[0]
	_tabs.tab_changed.connect(_on_tab_changed)
	_partidos = _tabs.get_node_or_null("Partidos") as Partidos
	if _partidos != null:
		_partidos.vista_cambiada.connect(_on_vista_partidos_cambiada)
	_crear_barra_navegacion()
	# Antes del await de la intro, para que los títulos salgan traducidos
	# desde el primer frame.
	_aplicar_titulos_pestanas()

	# Intro primero. Si se muestra, espero a que se cierre (el diálogo se
	# libera al cerrarse, y eso emite tree_exited) antes de enseñar el
	# mensaje de la pestaña inicial, para que no salgan dos popups a la vez.
	var intro: AcceptDialog = Tutorial.mostrar_si_no_visto("intro", self)
	if intro != null:
		await intro.tree_exited
	_mostrar_tutorial_de_pestana(_tabs.current_tab)

func _on_tab_changed(indice: int) -> void:
	_mostrar_tutorial_de_pestana(indice)


# El jugador cambia de Liga a Copa (o al revés) con el selector de Partidos:
# la primera vez que entra en cada una sale su mensaje.
func _on_vista_partidos_cambiada(clave: String) -> void:
	if _partidos != null and _tabs != null and _tabs.current_tab == _partidos.get_index():
		Tutorial.mostrar_si_no_visto(clave, self)


# Clave del mensaje de una pestaña. En Partidos depende de la página visible.
func _clave_de_pestana(indice: int) -> String:
	if indice < 0 or indice >= CLAVES_POR_PESTANA.size():
		return ""
	if _partidos != null and indice == _partidos.get_index():
		return _partidos.clave_vista()
	return CLAVES_POR_PESTANA[indice]


# Crea la barra de navegación y la coloca justo encima (o debajo) del
# TabContainer, dentro del mismo VBox "UI".
func _crear_barra_navegacion() -> void:
	var ui: Node = _tabs.get_parent()
	_nav = BarraNavegacion.new()
	ui.add_child(_nav)
	if Ui.NAV_ABAJO:
		ui.move_child(_nav, ui.get_child_count() - 1)
	else:
		ui.move_child(_nav, _tabs.get_index())
	_nav.configurar(_tabs)
	# Punto de aviso fijo en Partidos: ahí es donde se juega (siempre hay algo
	# por jugar o, al acabar la temporada, "Nueva temporada").
	if _partidos != null:
		_nav.poner_aviso(_partidos.get_index(), true)

func _mostrar_tutorial_de_pestana(indice: int) -> void:
	var clave: String = _clave_de_pestana(indice)
	if clave == "":
		return
	Tutorial.mostrar_si_no_visto(clave, self)

# ── Botón "?" (ayuda contextual) ───────────────────────────────────────────
# Se crea por código y se añade AL FINAL del HBoxContainer del TopBar
# (después de fichas, producción y tokens), así no hay que tocar la escena.
# El "?" es universal: no necesita traducción.
func _crear_boton_ayuda() -> void:
	var contenedor: Node = get_node_or_null("CanvasLayer/UI/TopBar/HBoxContainer")
	if contenedor == null:
		push_warning("Ayuda: no se encontró 'CanvasLayer/UI/TopBar/HBoxContainer'.")
		return
	var boton := Button.new()
	boton.text = "?"
	boton.theme_type_variation = &"BotonCompacto"
	boton.custom_minimum_size = Vector2(Ui.ALTO_BOTON, Ui.ALTO_BOTON)
	boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boton.pressed.connect(_on_ayuda_pulsada)
	contenedor.add_child(boton)

func _on_ayuda_pulsada() -> void:
	# Si ya hay una ayuda abierta, no se apila otra encima.
	if is_instance_valid(_dialogo_ayuda):
		return
	if _tabs == null:
		return
	var clave: String = _clave_de_pestana(_tabs.current_tab)
	if clave == "":
		return
	_dialogo_ayuda = Tutorial.mostrar_ayuda(clave, self)

# ── Manual (Bloque 5.1: esqueleto) ─────────────────────────────────────────
# El Manual es un panel a pantalla completa, por encima de las pestañas,
# construido por código dentro de CanvasLayer (no toca la escena). Tiene
# una barra lateral con las secciones y, a la derecha, el texto de la
# sección elegida. Empieza oculto; se abre con abrir_manual().
# Los textos se asignan en _aplicar_textos_manual(), no aquí, para poder
# repintarlos al cambiar de idioma.
func _construir_manual() -> void:
	var capa: Node = get_node_or_null("CanvasLayer")
	if capa == null:
		push_warning("Manual: no se encontró 'CanvasLayer'.")
		return

	_manual_panel = Control.new()
	_manual_panel.name = "ManualPanel"
	_manual_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual_panel.visible = false
	# Por encima de todo lo demás (TopBar, pestañas, popups del mister
	# incluidos, ya que se abre AL CERRAR el popup de ayuda).
	capa.add_child(_manual_panel)

	var fondo := ColorRect.new()
	# Opaco (alfa 1.0): con 0.9 se transparentaban las pestañas y los
	# textos de la pantalla de debajo, y estorbaban al leer el Manual.
	fondo.color = Color(0, 0, 0, 1.0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual_panel.add_child(fondo)

	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual_margen = margen
	_manual_panel.add_child(margen)

	var vertical := VBoxContainer.new()
	vertical.add_theme_constant_override("separation", 14)
	margen.add_child(vertical)

	# Cabecera: título + botón "Volver".
	var cabecera := HBoxContainer.new()
	vertical.add_child(cabecera)
	_manual_titulo = Label.new()
	_manual_titulo.add_theme_font_size_override("font_size", Ui.FUENTE_TITULO)
	_manual_titulo.add_theme_font_override("font", Ui.FUENTE_TITULOS)
	_manual_titulo.add_theme_color_override("font_color", Ui.COLOR_DORADO)
	_manual_titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_manual_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(_manual_titulo)
	_manual_boton_volver = Button.new()
	_manual_boton_volver.pressed.connect(_cerrar_manual)
	cabecera.add_child(_manual_boton_volver)

	# Secciones en una fila que salta de línea si no caben (antes era una barra
	# lateral fija de 160 px que dejaba poco ancho para el texto en el móvil).
	var barra_secciones := HFlowContainer.new()
	barra_secciones.add_theme_constant_override("h_separation", 8)
	barra_secciones.add_theme_constant_override("v_separation", 8)
	vertical.add_child(barra_secciones)
	for seccion: Dictionary in SECCIONES_MANUAL:
		var boton_seccion := Button.new()
		boton_seccion.theme_type_variation = &"BotonCompacto"
		boton_seccion.toggle_mode = true
		# La clave se captura en el lambda para saber qué sección abrir,
		# aunque el bucle siga avanzando.
		var id_seccion: String = seccion["id"]
		boton_seccion.pressed.connect(func(): _mostrar_seccion_manual(id_seccion))
		barra_secciones.add_child(boton_seccion)
		_manual_botones_seccion[id_seccion] = boton_seccion

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	vertical.add_child(scroll)

	# El scroll necesita un único hijo directo: un contenedor que a su vez
	# aloja el texto (Prestigio/Economía) y la tabla (Divisiones), y se
	# alterna cuál de los dos está visible en _mostrar_seccion_manual().
	var contenido := VBoxContainer.new()
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(contenido)

	_manual_label_contenido = Label.new()
	_manual_label_contenido.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_manual_label_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenido.add_child(_manual_label_contenido)

	_manual_grid_divisiones = GridContainer.new()
	_manual_grid_divisiones.columns = 3
	_manual_grid_divisiones.add_theme_constant_override("h_separation", 14)
	_manual_grid_divisiones.add_theme_constant_override("v_separation", 10)
	_manual_grid_divisiones.visible = false
	contenido.add_child(_manual_grid_divisiones)

	_aplicar_textos_manual()

	# A partir de aquí el botón "Manual completo" de los popups de ayuda
	# deja de estar en gris.
	Tutorial.manual_disponible = true
	Tutorial.manual_solicitado.connect(_on_manual_solicitado)

# Repinta los textos ESTÁTICOS del Manual (título, "Volver", botones de
# sección). El contenido de la sección visible se regenera aparte, en
# _mostrar_seccion_manual().
func _aplicar_textos_manual() -> void:
	if _manual_panel == null:
		return
	_manual_titulo.text = tr("MANUAL_TITULO")
	_manual_boton_volver.text = tr("MANUAL_BOTON_VOLVER")
	for seccion: Dictionary in SECCIONES_MANUAL:
		_manual_botones_seccion[seccion["id"]].text = tr(seccion["titulo"])

# Pestaña de origen -> sección más relacionada. Si la pestaña no tiene
# una relación clara (Historial...), se abre por la primera sección
# (Divisiones), igual que antes de este mapeo.
const SECCION_MANUAL_POR_ORIGEN: Dictionary = {
	"liga": "divisiones",
	"copa": "prestigio",
	"club": "prestigio",
	"mercado": "overall",
	"plantilla": "overall",
	"estadio": "economia",
	"tienda": "economia",
}

func _on_manual_solicitado(clave_origen: String) -> void:
	abrir_manual(SECCION_MANUAL_POR_ORIGEN.get(clave_origen, ""))

func abrir_manual(id_seccion: String = "") -> void:
	if _manual_panel == null:
		return
	if id_seccion == "":
		id_seccion = SECCIONES_MANUAL[0]["id"]
	_manual_panel.visible = true
	_mostrar_seccion_manual(id_seccion)

func _cerrar_manual() -> void:
	_manual_panel.visible = false

func _mostrar_seccion_manual(id_seccion: String) -> void:
	_manual_seccion_actual = id_seccion
	if id_seccion == "divisiones":
		_manual_label_contenido.visible = false
		_manual_grid_divisiones.visible = true
		_rellenar_tabla_divisiones()
	else:
		_manual_grid_divisiones.visible = false
		_manual_label_contenido.visible = true
		# El texto se genera AQUÍ, al pulsar, no al arrancar.
		_manual_label_contenido.text = _texto_seccion_manual(id_seccion)
	# Resalta el botón de la sección activa y suelta los demás.
	for id_boton: String in _manual_botones_seccion:
		_manual_botones_seccion[id_boton].button_pressed = (id_boton == id_seccion)

# Une los párrafos de la sección (cada uno traducido con tr()) y rellena
# los placeholders con números y nombres de división reales.
# {division}         = la división de la cima (nivel NIVEL_DIVISION_MAXIMO).
# {division_inicial} = a la que vuelves al prestigiar (nivel 1).
func _texto_seccion_manual(id_seccion: String) -> String:
	if not PARRAFOS_MANUAL.has(id_seccion):
		return ""
	var datos: Dictionary = _numeros_manual()
	datos["division"] = GameManager.nombre_division_por_nivel(GameManager.NIVEL_DIVISION_MAXIMO)
	datos["division_inicial"] = GameManager.nombre_division_por_nivel(1)

	var parrafos: Array[String] = []
	for clave: String in PARRAFOS_MANUAL[id_seccion]:
		parrafos.append(tr(clave).format(datos))
	return "\n\n".join(parrafos)

# ── Manual (Bloque 5.2: tabla de Divisiones) ───────────────────────────────
# Se reconstruye CADA VEZ que se abre esta sección (no una sola vez al
# arrancar), porque el overall de los rivales depende del nivel de
# Prestigio actual (ver _generar_rivales() en GameManager.gd: TODAS las
# bandas suben GameManager.BONUS_OVR_POR_PRESTIGIO por cada Prestigio), y
# la división actual del jugador puede cambiar mientras la partida sigue
# abierta.
func _rellenar_tabla_divisiones() -> void:
	for hijo in _manual_grid_divisiones.get_children():
		_manual_grid_divisiones.remove_child(hijo)
		hijo.queue_free()

	var bonus_prestigio: int = GameManager.nivel_prestigio * GameManager.BONUS_OVR_POR_PRESTIGIO

	_agregar_celda_divisiones(tr("MANUAL_COL_DIVISION"), false, true)
	_agregar_celda_divisiones(tr("MANUAL_COL_EQUIPOS"), false, true)
	_agregar_celda_divisiones(tr("MANUAL_COL_OVERALL_RIVALES"), false, true)

	for nivel in range(1, GameManager.NIVEL_DIVISION_MAXIMO + 1):
		var config: Dictionary = GameManager.CONFIG_DIVISIONES[nivel - 1]
		var es_actual: bool    = nivel == GameManager.nivel_division
		var ovr_min: int        = config["ovr_min"] + bonus_prestigio
		var ovr_max: int        = config["ovr_max"] + bonus_prestigio

		# nombre_division_por_nivel() da el nombre real en es y "Tier N" en en/pt.
		_agregar_celda_divisiones(GameManager.nombre_division_por_nivel(nivel), es_actual, false)
		_agregar_celda_divisiones(str(config["equipos"]), es_actual, false)
		_agregar_celda_divisiones("%d - %d" % [ovr_min, ovr_max], es_actual, false)

# "resaltado" (tu división actual) se pinta en el mismo dorado que ya usa
# el FPS del TopBar, para no meter un color nuevo en el juego.
# "cabecera" pone el texto en negrita mediante un tamaño de fuente mayor
# (Label no tiene "negrita" directa sin cambiar de fuente).
func _agregar_celda_divisiones(texto: String, resaltado: bool, cabecera: bool) -> void:
	var etiqueta := Label.new()
	etiqueta.text = texto
	# Las celdas se parten en líneas y se reparten el ancho (la 1ª columna,
	# con el nombre de la división, recibe más): así la tabla nunca es más
	# ancha que la pantalla, aunque el texto sea largo (sobre todo en pt_BR).
	var pesos: Array[float] = [2.4, 1.0, 1.6]
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta.size_flags_stretch_ratio = pesos[_manual_grid_divisiones.get_child_count() % 3]
	if cabecera:
		etiqueta.add_theme_font_size_override("font_size", Ui.FUENTE_CUERPO)
		etiqueta.add_theme_color_override("font_color", Ui.COLOR_DORADO)
	elif resaltado:
		etiqueta.add_theme_color_override("font_color", Color("#F4C430"))
	_manual_grid_divisiones.add_child(etiqueta)

# ── Icono del token en el TopBar ───────────────────────────────────────────
# Este nodo viene puesto a mano en el árbol de escena (no lo crea el
# script), así que si en tu proyecto tiene una ruta distinta a la que
# asumo aquí, ajústala en la línea de get_node_or_null().
func _ajustar_icono_token_topbar() -> void:
	var icono: TextureRect = get_node_or_null("CanvasLayer/UI/TopBar/HBoxContainer/TextureRect")
	if icono == null:
		push_warning("No se encontró 'TextureRect' en TopBar/HBoxContainer. Nodos reales dentro:")
		var contenedor: Node = get_node_or_null("CanvasLayer/UI/TopBar/HBoxContainer")
		if contenedor == null:
			push_warning("Tampoco se encontró 'CanvasLayer/UI/TopBar/HBoxContainer' — esa parte de la ruta ya está mal. Revisa el árbol desde CanvasLayer hacia abajo.")
			return
		for hijo in contenedor.get_children():
			push_warning(" - %s  (tipo: %s)" % [hijo.name, hijo.get_class()])
		return
	icono.custom_minimum_size = TAMANO_ICONO_TOKEN
	icono.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE

# ── Offline earnings popup ────────────────────────────────────────────────
# Dos claves cortas unidas con "\n" (el CSV no admite saltos en celdas).
# Los datos van como placeholders; "h"/"m"/"min" son iguales en los 3 idiomas.
func _mostrar_offline_earnings() -> void:
	if GameManager.offline_fichas_pendientes <= 0:
		return
	var fichas   = GameManager.offline_fichas_pendientes
	var segundos = GameManager.offline_segundos_pendientes
	var tiempo_texto: String
	if segundos >= 3600:
		tiempo_texto = "%dh %dm" % [segundos / 3600, (segundos % 3600) / 60]
	else:
		tiempo_texto = "%d min" % (segundos / 60)
	var dialog := AcceptDialog.new()
	dialog.title       = tr("COMUN_OFFLINE_TITULO")
	dialog.dialog_text = "\n".join([
	tr("COMUN_OFFLINE_FUERA").format({"tiempo": tiempo_texto}),
	tr("COMUN_OFFLINE_GANASTE").format({"fichas": Utilidades.formatear_compacto(fichas)}),
])
	dialog.get_label().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.preparar_dialogo_texto(dialog, get_viewport().get_visible_rect().size.x)
	
	# Doblar las ganancias viendo un anuncio (simulado hasta integrar AdMob).
	# Solo se ofrece si lo ganado supera un mínimo (ver GameManager).
	if GameManager.puede_doblar_offline(fichas):
		dialog.add_button(tr("COMUN_OFFLINE_DOBLAR"), true, "doblar")
		dialog.custom_action.connect(func(accion: StringName) -> void:
			if accion == &"doblar":
				GameManager.doblar_ganancias_offline(fichas)
				dialog.hide()
		)
	add_child(dialog)
	dialog.popup_centered()
	GameManager.offline_fichas_pendientes   = 0.0
	GameManager.offline_segundos_pendientes = 0
