class_name Partidos
extends VBoxContainer

# ─────────────────────────────────────────────────────────────────────────────
#  Partidos — pestaña que reúne Liga y Copa.
# ─────────────────────────────────────────────────────────────────────────────
# En la escena (Main.tscn) este nodo tiene dos hijos: "Liga" (LigaTab.gd) y
# "Copa" (CopaTab.gd). Aquí solo se añade, por código, el selector de arriba
# (Liga / Copa) y se decide cuál de las dos páginas se ve. Liga y Copa no
# saben que están dentro: siguen funcionando exactamente igual.
#
#  - Antes del primer prestigio solo existe Liga: el selector se oculta.
#  - Cada botón del selector lleva un punto si es SU turno (el calendario
#    mezcla partidos de Liga y de Copa). Con la temporada terminada el turno
#    es de Liga, porque ahí está el botón de "Nueva temporada".
#  - Cada vez que se abre la pestaña, empieza en la página a la que le toca.
#  - Entre el selector y las páginas hay un CALENDARIO (CalendarioPartidos) con
#    todos los turnos de la temporada y el próximo partido.
#  - Liga y Copa pueden pedir cambiar de página ("Ir a Copa ▸" / "Ir a Liga ▸")
#    con su señal pedir_vista: es el atajo cuando no es su turno.
#  - El mensaje de ayuda (tutorial) depende de la página visible: Main.gd lo
#    pide con clave_vista(), y vista_cambiada avisa cuando el JUGADOR cambia
#    de página con el selector.

signal vista_cambiada(clave: String)

# Son identificadores (coinciden con las claves del tutorial): NO se traducen.
const VISTA_LIGA: String = "liga"
const VISTA_COPA: String = "copa"

var _vista: String = VISTA_LIGA

var _liga: Control
var _copa: Control
var _selector: Control
var _calendario: CalendarioPartidos
var _boton_liga: Button
var _boton_copa: Button
var _punto_liga: Control
var _punto_copa: Control
var _grupo: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	_liga = get_node("Liga") as Control
	_copa = get_node("Copa") as Control
	_crear_selector()
	_calendario = CalendarioPartidos.new()
	add_child(_calendario)
	move_child(_calendario, 1)   # justo debajo del selector

	# Atajo: la página a la que no le toca pide ir a la que sí.
	_liga.pedir_vista.connect(_elegir)
	_copa.pedir_vista.connect(_elegir)

	GameManager.partido_jugado.connect(func(_r): _refrescar())
	GameManager.copa_partido_jugado.connect(func(_r): _refrescar())
	GameManager.temporada_iniciada.connect(_refrescar)
	GameManager.temporada_finalizada.connect(func(_p, _t, _f, _tok, _r): _refrescar())
	GameManager.prestigio_realizado.connect(func(_n): _refrescar())
	GameManager.copa_desbloqueada.connect(_refrescar)
	GameManager.idioma_cambiado.connect(func(_i): _refrescar())
	visibility_changed.connect(_on_visibilidad_cambiada)

	_fijar_vista(_vista_que_toca(), false)
	_refrescar()


# Página visible ahora mismo ("liga" o "copa"). Main.gd la usa para elegir el
# mensaje del tutorial y de la ayuda "?".
func clave_vista() -> String:
	return _vista


func _crear_selector() -> void:
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 8)
	margen.add_theme_constant_override("margin_right", 8)
	margen.add_theme_constant_override("margin_top", 8)
	margen.add_theme_constant_override("margin_bottom", 0)
	add_child(margen)
	move_child(margen, 0)
	_selector = margen

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	margen.add_child(fila)

	_boton_liga = _crear_boton_selector(VISTA_LIGA)
	_boton_copa = _crear_boton_selector(VISTA_COPA)
	fila.add_child(_boton_liga)
	fila.add_child(_boton_copa)

	_punto_liga = Ui.crear_punto_aviso()
	_boton_liga.add_child(_punto_liga)
	_punto_copa = Ui.crear_punto_aviso()
	_boton_copa.add_child(_punto_copa)


func _crear_boton_selector(clave: String) -> Button:
	var boton := Button.new()
	boton.theme_type_variation = &"BotonCompacto"
	boton.toggle_mode = true
	boton.button_group = _grupo
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.clip_text = true
	boton.pressed.connect(func(): _elegir(clave))
	return boton


# El jugador pulsa un botón del selector.
func _elegir(clave: String) -> void:
	_fijar_vista(clave, true)


func _copa_disponible() -> bool:
	return GameManager.nivel_prestigio >= 1


# Página a la que le toca jugar. La Copa solo cuenta si ya está desbloqueada.
func _vista_que_toca() -> String:
	if _copa_disponible() and GameManager.turno_actual() == "copa":
		return VISTA_COPA
	return VISTA_LIGA


func _fijar_vista(clave: String, avisar: bool) -> void:
	if clave == VISTA_COPA and not _copa_disponible():
		clave = VISTA_LIGA
	var cambio: bool = clave != _vista
	_vista = clave
	_liga.visible = (_vista == VISTA_LIGA)
	_copa.visible = (_vista == VISTA_COPA)
	# set_pressed_no_signal no desmarca al resto del ButtonGroup: se hace a mano.
	_boton_liga.set_pressed_no_signal(_vista == VISTA_LIGA)
	_boton_copa.set_pressed_no_signal(_vista == VISTA_COPA)
	if avisar and cambio:
		vista_cambiada.emit(_vista)


# Textos, visibilidad del selector y puntos de turno.
func _refrescar() -> void:
	_boton_liga.text = tr("COMUN_PESTANA_LIGA")
	_boton_copa.text = tr("COMUN_PESTANA_COPA")
	_selector.visible = _copa_disponible()
	# Si la Copa dejara de estar disponible (p. ej. partida nueva), vuelve a Liga.
	if _vista == VISTA_COPA and not _copa_disponible():
		_fijar_vista(VISTA_LIGA, false)
	var toca: String = _vista_que_toca()
	_punto_liga.visible = (toca == VISTA_LIGA)
	_punto_copa.visible = (toca == VISTA_COPA)
	_calendario.mostrar(GameManager.calendario_temporada, GameManager.indice_calendario, GameManager.resultados_calendario, _texto_proximo())


# Línea "Próximo: ..." bajo las casillas del calendario.
func _texto_proximo() -> String:
	match GameManager.turno_actual():
		"liga":
			if GameManager.jornada_actual >= GameManager.jornadas_totales():
				return tr("PARTIDOS_TEMPORADA_COMPLETA")
			var rival: Dictionary = {}
			if GameManager.jornada_actual < GameManager.jornadas_totales():
				rival = GameManager.rivales[GameManager.indice_rival_de_jornada(GameManager.jornada_actual)]
			# Con ida y vuelta se indica en cuál va: "(ida)" / "(vuelta)".
			var clave: String = "PARTIDOS_PROXIMO_LIGA"
			if GameManager.VUELTAS_LIGA > 1:
				clave = "PARTIDOS_PROXIMO_LIGA_VUELTA" if GameManager.es_jornada_de_vuelta(GameManager.jornada_actual) else "PARTIDOS_PROXIMO_LIGA_IDA"
			return tr(clave).format({
				"n": GameManager.jornada_actual + 1, "total": GameManager.jornadas_totales(),
				"rival": rival.get("nombre", "?"), "ovr": rival.get("overall", "?"),
			})
		"copa":
			var ronda: String = tr("COMUN_PESTANA_COPA")
			if GameManager.copa_rondas_totales > 0:
				ronda = GameManager.nombre_ronda_copa(GameManager.copa_ronda_actual, GameManager.copa_rondas_totales)
			if GameManager.copa_rival_actual.is_empty():
				return tr("PARTIDOS_PROXIMO_COPA_SIN_RIVAL").format({"ronda": ronda})
			return tr("PARTIDOS_PROXIMO_COPA").format({
				"ronda": ronda, "rival": GameManager.copa_rival_actual.get("nombre", "?"),
				"ovr": GameManager.copa_rival_actual.get("overall", "?"),
			})
	return tr("PARTIDOS_TEMPORADA_COMPLETA")


# Al abrir la pestaña (cuando pasa a verse), se coloca en la página que toca.
func _on_visibilidad_cambiada() -> void:
	if is_visible_in_tree():
		_fijar_vista(_vista_que_toca(), false)
		_refrescar()
