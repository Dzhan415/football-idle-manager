# scripts/Main.gd
extends Node

@onready var fichas_label: Label  = $CanvasLayer/UI/TopBar/HBoxContainer/FichasLabel
@onready var fps_label: Label     = $CanvasLayer/UI/TopBar/HBoxContainer/FpsLabel
@onready var tokens_label: Label  = $CanvasLayer/UI/TopBar/HBoxContainer/TokensLabel

# Tamaño consistente con el resto del juego (mismo criterio que
# los demás iconos de moneda).
const TAMANO_ICONO_TOKEN: Vector2 = Vector2(30, 30)

# ── Tutorial ───────────────────────────────────────────────────────────────
# Clave del mensaje de cada pestaña, en el MISMO orden que el TabContainer:
# Club → Mercado → Plantilla → Estadio → Liga → Copa → Historial.
# "" = esa pestaña no tiene mensaje propio (ninguna ahora mismo).
# Si algún día cambias el orden de las pestañas, cambia también este array.
const CLAVES_POR_PESTANA: Array[String] = [
	"club", "mercado", "plantilla", "estadio", "liga", "copa", "historial"
]

var _tabs: TabContainer
var _dialogo_ayuda: AcceptDialog

# ── Manual (Bloque 5) ───────────────────────────────────────────────────────
# Secciones del Manual completo. "divisiones" NO usa el campo "texto": esa
# sección se rellena con una tabla generada por código en
# _rellenar_tabla_divisiones() (Bloque 5.2), porque necesita recalcularse
# según el nivel de Prestigio y la división actual. Prestigio y Economía
# (Bloque 5.3) sí son texto fijo, ya que explican reglas, no datos que
# cambien turno a turno.
const SECCIONES_MANUAL: Array[Dictionary] = [
	{"id": "divisiones", "titulo": "Divisiones", "texto": ""},

	{"id": "prestigio", "titulo": "Prestigio", "texto": "Prestigiar (Legado del Club)\n\nPrestigiar es la forma que tiene el club de empezar una nueva era sin partir del todo de cero. Se desbloquea en cuanto seas CAMPEÓN de Primera División I — no vale solo con llegar, hay que ganarla — y a partir de ahí la decisión es tuya: prestigias cuando quieras desde la pestaña Club, nunca es automático.\n\nAl prestigiar, tu división vuelve a Provincial III, y también se reinician el Estadio, el Entrenador y toda la Plantilla, como si empezaras una pretemporada desde cero. Pero no todo se pierde: conservas tus Tokens, los logros que ya has reclamado, y todas tus estadísticas de por vida — trofeos, ascensos, la mejor división que has alcanzado alguna vez...\n\nY de propina, cada Prestigio trae ventajas que se quedan contigo para siempre: 5 Tokens de golpe solo por dar el paso, y un +10% permanente en tu producción de Fichas que se va acumulando con cada ciclo que completes. Tampoco vuelves a empezar exactamente igual que la primera vez: tu overall de equipo arranca algo más alto (+4 por cada Prestigio ya hecho), así que el primer tramo no se siente tan cuesta arriba.\n\nEso sí, los rivales también aprenden de la experiencia: en cada ciclo se vuelven un poco más duros en todas las divisiones (+8 de overall), aunque tu propio tope de overall sube exactamente lo mismo, para que la distancia entre vosotros nunca se dispare. Y mejorar el Estadio o entrenar a tus jugadores cuesta un poquito más caro con cada Prestigio (+5% acumulado), lo justo para que cada ciclo siga pidiéndote algo de esfuerzo.\n\nLa primera vez que prestigias, además, pasa algo especial: se desbloquea la Copa, una competición nueva a eliminatorias que a partir de ahí se juega en paralelo a tu Liga de siempre."},

	{"id": "economia", "titulo": "Economía", "texto": "Fichas\n\nSon la moneda del día a día, la que mueve el club: las genera tu Estadio solo con el paso del tiempo (incluso con el juego cerrado), y también las ganas jugando partidos de Liga y Copa, viendo vídeos recompensados, o al reclamar algunos logros.\n\nTe las gastarás sobre todo en fichar jugadores en el Mercado normal, en mejorar cualquier edificio del Estadio, y en entrenar a los jugadores que ya tienes en la Plantilla. También hacen falta, junto con Tokens, para desbloquear al Entrenador o para fichar en el Mercado Premium — y si te gusta personalizar tu Estadio (nombre, bandera, césped), el primer cambio de cada uno es gratis, pero a partir del segundo también se paga en Fichas.\n\n\nTokens\n\nSon la moneda especial, mucho más escasa, y por eso se reservan para las decisiones importantes. Los consigues ascendiendo de un tier de división al siguiente (cuanto más alto el tier, más Tokens caen), siendo campeón absoluto de Primera División I, cada 10 niveles que subas Palco VIP o Academia, ganando una final de Copa, prestigiando, o al reclamar logros de las categorías más exigentes (Trofeos, Copa, Prestigio, rachas...).\n\nSe van en desbloquear Palco VIP (5) y Academia (10), en desbloquear al Entrenador (1, junto con Fichas), en fichar en el Mercado Premium (entre 1 y 3 según tu overall, también junto con Fichas), en forzar una rotación anticipada del Mercado o del Mercado Premium (entre 1 y 4, según cuánto falte para que rote sola), y en cambiar el nombre o el escudo del club a partir del segundo cambio de cada uno."},
]

var _manual_panel: Control
var _manual_label_contenido: Label
var _manual_grid_divisiones: GridContainer
var _manual_botones_seccion: Dictionary = {}

func _ready() -> void:
	GameManager.fichas_actualizadas.connect(_on_fichas_actualizadas)
	GameManager.produccion_actualizada.connect(_on_produccion_actualizada)
	GameManager.tokens_actualizados.connect(_on_tokens_actualizados)
	_on_fichas_actualizadas(GameManager.fichas)
	_on_produccion_actualizada(GameManager.fichas_por_segundo)
	_on_tokens_actualizados(GameManager.tokens)
	_mostrar_offline_earnings()
	_ajustar_icono_token_topbar()
	fps_label.add_theme_color_override("font_color", Color("#F4C430"))
	_iniciar_tutorial()
	_crear_boton_ayuda()
	_construir_manual()

func _on_fichas_actualizadas(cantidad: float) -> void:
	fichas_label.text = "💵 " + _fmt(cantidad)

func _on_produccion_actualizada(fps: float) -> void:
	fps_label.text = "+%.2f/s" % fps

func _on_tokens_actualizados(cantidad: int) -> void:
	tokens_label.text = str(cantidad)

# ── Tutorial ───────────────────────────────────────────────────────────────
func _iniciar_tutorial() -> void:
	# Busco el TabContainer por tipo, así no dependo de una ruta que no conozco.
	var encontrados: Array[Node] = find_children("*", "TabContainer", true, false)
	if encontrados.is_empty():
		push_warning("Tutorial: no se encontró ningún TabContainer bajo Main.")
		return
	_tabs = encontrados[0]
	_tabs.tab_changed.connect(_on_tab_changed)

	# Intro primero. Si se muestra, espero a que se cierre (el diálogo se
	# libera al cerrarse, y eso emite tree_exited) antes de enseñar el
	# mensaje de la pestaña inicial, para que no salgan dos popups a la vez.
	var intro: AcceptDialog = Tutorial.mostrar_si_no_visto("intro", self)
	if intro != null:
		await intro.tree_exited
	_mostrar_tutorial_de_pestana(_tabs.current_tab)

func _on_tab_changed(indice: int) -> void:
	_mostrar_tutorial_de_pestana(indice)

func _mostrar_tutorial_de_pestana(indice: int) -> void:
	if indice < 0 or indice >= CLAVES_POR_PESTANA.size():
		return
	var clave: String = CLAVES_POR_PESTANA[indice]
	if clave == "":
		return
	Tutorial.mostrar_si_no_visto(clave, self)

# ── Botón "?" (ayuda contextual) ───────────────────────────────────────────
# Se crea por código y se añade AL FINAL del HBoxContainer del TopBar
# (después de fichas, producción y tokens), así no hay que tocar la escena.
func _crear_boton_ayuda() -> void:
	var contenedor: Node = get_node_or_null("CanvasLayer/UI/TopBar/HBoxContainer")
	if contenedor == null:
		push_warning("Ayuda: no se encontró 'CanvasLayer/UI/TopBar/HBoxContainer'.")
		return
	var boton := Button.new()
	boton.text = "?"
	boton.custom_minimum_size = Vector2(36, 0)
	boton.pressed.connect(_on_ayuda_pulsada)
	contenedor.add_child(boton)

func _on_ayuda_pulsada() -> void:
	# Si ya hay una ayuda abierta, no se apila otra encima.
	if is_instance_valid(_dialogo_ayuda):
		return
	if _tabs == null:
		return
	var indice: int = _tabs.current_tab
	if indice < 0 or indice >= CLAVES_POR_PESTANA.size():
		return
	var clave: String = CLAVES_POR_PESTANA[indice]
	if clave == "":
		return
	_dialogo_ayuda = Tutorial.mostrar_ayuda(clave, self)

# ── Manual (Bloque 5.1: esqueleto) ─────────────────────────────────────────
# El Manual es un panel a pantalla completa, por encima de las pestañas,
# construido por código dentro de CanvasLayer (no toca la escena). Tiene
# una barra lateral con las secciones y, a la derecha, el texto de la
# sección elegida. Empieza oculto; se abre con abrir_manual().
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
	fondo.color = Color(0, 0, 0, 0.9)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual_panel.add_child(fondo)

	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 24)
	margen.add_theme_constant_override("margin_right", 24)
	margen.add_theme_constant_override("margin_top", 24)
	margen.add_theme_constant_override("margin_bottom", 24)
	_manual_panel.add_child(margen)

	var vertical := VBoxContainer.new()
	vertical.add_theme_constant_override("separation", 16)
	margen.add_child(vertical)

	# Cabecera: título + botón "Volver".
	var cabecera := HBoxContainer.new()
	vertical.add_child(cabecera)
	var titulo := Label.new()
	titulo.text = "Manual completo"
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(titulo)
	var boton_volver := Button.new()
	boton_volver.text = "Volver"
	boton_volver.pressed.connect(_cerrar_manual)
	cabecera.add_child(boton_volver)

	# Cuerpo: barra lateral de secciones + texto de la sección elegida.
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 24)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vertical.add_child(cuerpo)

	var barra_lateral := VBoxContainer.new()
	barra_lateral.custom_minimum_size = Vector2(160, 0)
	cuerpo.add_child(barra_lateral)
	for seccion: Dictionary in SECCIONES_MANUAL:
		var boton_seccion := Button.new()
		boton_seccion.text = seccion["titulo"]
		boton_seccion.toggle_mode = true
		# La clave se captura en el lambda para saber qué sección abrir,
		# aunque el bucle siga avanzando.
		var id_seccion: String = seccion["id"]
		boton_seccion.pressed.connect(func(): _mostrar_seccion_manual(id_seccion))
		barra_lateral.add_child(boton_seccion)
		_manual_botones_seccion[id_seccion] = boton_seccion

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(scroll)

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
	_manual_grid_divisiones.add_theme_constant_override("h_separation", 24)
	_manual_grid_divisiones.add_theme_constant_override("v_separation", 6)
	_manual_grid_divisiones.visible = false
	contenido.add_child(_manual_grid_divisiones)

	# A partir de aquí el botón "Manual completo" de los popups de ayuda
	# deja de estar en gris.
	Tutorial.manual_disponible = true
	Tutorial.manual_solicitado.connect(_on_manual_solicitado)

# Pestaña de origen -> sección más relacionada. Si la pestaña no tiene
# una relación clara (Mercado, Estadio, Historial...), se abre por la
# primera sección (Divisiones), igual que antes de este mapeo.
const SECCION_MANUAL_POR_ORIGEN: Dictionary = {
	"liga": "divisiones",
	"copa": "prestigio",
	"club": "prestigio",
	"plantilla": "economia",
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
	if id_seccion == "divisiones":
		_manual_label_contenido.visible = false
		_manual_grid_divisiones.visible = true
		_rellenar_tabla_divisiones()
	else:
		_manual_grid_divisiones.visible = false
		_manual_label_contenido.visible = true
		for seccion: Dictionary in SECCIONES_MANUAL:
			if seccion["id"] == id_seccion:
				_manual_label_contenido.text = seccion["texto"]
				break
	# Resalta el botón de la sección activa y suelta los demás.
	for id_boton: String in _manual_botones_seccion:
		_manual_botones_seccion[id_boton].button_pressed = (id_boton == id_seccion)

# ── Manual (Bloque 5.2: tabla de Divisiones) ───────────────────────────────
# Se reconstruye CADA VEZ que se abre esta sección (no una sola vez al
# arrancar), porque el overall de los rivales depende del nivel de
# Prestigio actual (ver _generar_rivales() en GameManager.gd: TODAS las
# bandas suben GameManager.BONUS_OVR_POR_PRESTIGIO por cada Prestigio), y
# la división actual del jugador puede cambiar mientras la partida sigue
# abierta.
func _rellenar_tabla_divisiones() -> void:
	for hijo in _manual_grid_divisiones.get_children():
		hijo.queue_free()

	var bonus_prestigio: int = GameManager.nivel_prestigio * GameManager.BONUS_OVR_POR_PRESTIGIO

	_agregar_celda_divisiones("División", false, true)
	_agregar_celda_divisiones("Equipos", false, true)
	_agregar_celda_divisiones("Overall rivales", false, true)

	for nivel in range(1, GameManager.NIVEL_DIVISION_MAXIMO + 1):
		var config: Dictionary = GameManager.CONFIG_DIVISIONES[nivel - 1]
		var es_actual: bool    = nivel == GameManager.nivel_division
		var ovr_min: int        = config["ovr_min"] + bonus_prestigio
		var ovr_max: int        = config["ovr_max"] + bonus_prestigio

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
	if cabecera:
		etiqueta.add_theme_font_size_override("font_size", 16)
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
	dialog.title       = "¡Bienvenido de vuelta!"
	dialog.dialog_text = "⏱ Estuviste fuera %s\n💵 Ganaste %s fichas" % [tiempo_texto, _fmt(fichas)]
	add_child(dialog)
	dialog.popup_centered()
	GameManager.offline_fichas_pendientes   = 0.0
	GameManager.offline_segundos_pendientes = 0

# ── Formato de números ─────────────────────────────────────────────────────
func _fmt(n: float) -> String:
	if n >= 1_000_000.0:
		return "%.1fM" % (n / 1_000_000.0)
	elif n >= 1_000.0:
		return "%.1fK" % (n / 1_000.0)
	else:
		return str(int(n))
