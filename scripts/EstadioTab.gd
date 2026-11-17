extends PanelContainer

@onready var edificios_container: VBoxContainer = $VBoxContainer

# Control de la notificación de hito, para poder reemplazarla si llegan
# dos hitos muy seguidos (poco probable, pero por seguridad).
var notificacion_actual: PanelContainer = null

# Campus (dibujo con todos los edificios) y panel del edificio elegido. El
# campus se crea una sola vez y se mantiene; el panel se rehace al cambiar
# de edificio o al mejorar.
var _campus: CampusEstadio
var _zona_panel: VBoxContainer
var _seleccionado: String = "gradas_norte"
var _boton_seleccion: Button = null

# Contador "Obras 2/3" y tarjeta "en obras" (se refresca cada segundo).
var _lbl_huecos: Label
var _obra_id: String = ""
var _obra_barra: ProgressBar = null
var _obra_lbl: Label = null
var _obra_btn_tokens: Button = null
var _obra_btn_video: Button = null

const ICONO_GRADAS: String = "res://assets/images/icons_gradas.png"
const ICONOS_EDIFICIO: Dictionary = {
	"gradas_norte": ICONO_GRADAS, "gradas_sur": ICONO_GRADAS, "gradas_este": ICONO_GRADAS, "gradas_oeste": ICONO_GRADAS,
	"tienda": "res://assets/images/icons_tienda.png", "cafeteria": "res://assets/images/icons_cafeteria.png",
	"sala_prensa": "res://assets/images/icons_sala_prensa.png", "palco_vip": "res://assets/images/icons_palco_vip.png",
	"academia": "res://assets/images/icons_academia.png", "entrenador": "res://assets/images/icons_entrenador.png",
}

# Clave de traducción del nombre de cada edificio, por id (para el aviso de
# relleno con tokens).
const CLAVES_NOMBRE_EDIFICIO: Dictionary = {
	"gradas_norte": "ESTADIO_NOMBRE_GRADAS_NORTE", "gradas_sur": "ESTADIO_NOMBRE_GRADAS_SUR",
	"gradas_este": "ESTADIO_NOMBRE_GRADAS_ESTE",   "gradas_oeste": "ESTADIO_NOMBRE_GRADAS_OESTE",
	"tienda": "ESTADIO_NOMBRE_TIENDA",             "cafeteria": "ESTADIO_NOMBRE_CAFETERIA",
	"sala_prensa": "ESTADIO_NOMBRE_SALA_PRENSA",   "palco_vip": "ESTADIO_NOMBRE_PALCO_VIP",
	"academia": "ESTADIO_NOMBRE_ACADEMIA",         "entrenador": "ESTADIO_NOMBRE_ENTRENADOR",
}

# La lista se reconstruye entera: una vez por frame como mucho y solo si la
# pestaña se ve (si cambia estando oculta, se hace al volver a mostrarla).
var _edificios_sucios: bool = false
var _edificios_diferidos: bool = false


func _ready() -> void:
	# Esta pestaña no tenía scroll: con botones de tamaño táctil las 10 tarjetas
	# no caben en pantalla. Se reubica el VBox de la escena en margen + scroll.
	Ui.mover_a_scroll(edificios_container, self)
	edificios_container.add_theme_constant_override("separation", Ui.SEPARACION)
	# Los nodos de ejemplo que trae la escena (GradasPanel, TiendaPanel...) ya
	# no se usaban: se vaciaba el contenedor al reconstruir. Se hace una vez aquí.
	for hijo in edificios_container.get_children():
		edificios_container.remove_child(hijo)
		hijo.queue_free()
	_campus = CampusEstadio.new()
	_campus.edificio_elegido.connect(_on_edificio_elegido)
	_campus.set_club(GameManager.club_nombre)
	GameManager.club_nombre_actualizado.connect(func(nuevo: String): _campus.set_club(nuevo))
	edificios_container.add_child(_campus)
	_lbl_huecos = Label.new()
	_lbl_huecos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_huecos.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
	edificios_container.add_child(_lbl_huecos)
	_zona_panel = VBoxContainer.new()
	edificios_container.add_child(_zona_panel)
	visibility_changed.connect(_on_visibilidad_cambiada)

	GameManager.fichas_actualizadas.connect(func(_x): _actualizar_botones())
	GameManager.tokens_actualizados.connect(func(_t): _actualizar_botones())
	GameManager.estadio_mejorado.connect(func(_e, _n): _construir_edificios())
	# Obras con tiempo: empezar, acelerar o terminar una cambia el panel y el campus.
	GameManager.obras_actualizadas.connect(_construir_edificios)
	var reloj := Timer.new()
	reloj.wait_time = 1.0
	reloj.autostart = true
	reloj.timeout.connect(_on_reloj_obras)
	add_child(reloj)
	GameManager.hito_edificio_alcanzado.connect(_on_hito_edificio_alcanzado)
	# El Entrenador se desbloquea por división (no por edificio), así que
	# necesita reconstruirse también al terminar cada temporada, que es
	# cuando puedes ascender/descender de división — si no, la tarjeta se
	# queda con el estado de la división anterior hasta que mejores algo.
	GameManager.temporada_finalizada.connect(func(_p, _t, _f, _tk, _r): _construir_edificios())
	# A diferencia de Historial/Copa, aquí no hace falta un
	# _aplicar_textos_estaticos() aparte: toda la pestaña se reconstruye
	# desde cero en _construir_edificios(), así que basta con volver a
	# llamarla cuando cambia el idioma para que todo salga ya traducido.
	GameManager.idioma_cambiado.connect(func(_i): _construir_edificios())
	_construir_edificios()

func _construir_edificios() -> void:
	_edificios_sucios = true
	if not is_visible_in_tree() or _edificios_diferidos:
		return
	_edificios_diferidos = true
	_reconstruir_edificios.call_deferred()


func _on_visibilidad_cambiada() -> void:
	if not is_visible_in_tree():
		return
	if _edificios_sucios and not _edificios_diferidos:
		_edificios_diferidos = true
		_reconstruir_edificios.call_deferred()
	else:
		_actualizar_botones()


func _reconstruir_edificios() -> void:
	_edificios_diferidos = false
	if not _edificios_sucios or not is_visible_in_tree():
		return
	_edificios_sucios = false
	_campus.refrescar(_datos_campus())
	_campus.set_obras(_datos_obras())
	_campus.set_seleccion(_seleccionado)
	_actualizar_cabecera_huecos()
	_construir_panel_seleccion()


# El jugador toca un edificio del campus: se muestra su panel.
func _on_edificio_elegido(id: String) -> void:
	_seleccionado = id
	_campus.set_seleccion(id)
	_construir_panel_seleccion()


# Datos que necesita el dibujo del campus, por id.
func _datos_campus() -> Dictionary:
	var datos: Dictionary = {}
	for id in CLAVES_NOMBRE_EDIFICIO:
		var d: Dictionary = _datos_edificio(id)
		datos[id] = {
			"nivel": d["nivel"], "tope": d["tope"], "desbloqueado": d["desbloqueado"],
			"nombre": tr(CLAVES_NOMBRE_EDIFICIO[id]),
		}
	return datos


# Obras en marcha para el dibujo del campus: id -> {progreso, texto de cuenta atrás}.
func _datos_obras() -> Dictionary:
	var datos: Dictionary = {}
	for o in GameManager.obras_en_curso:
		var id: String = String(o["id"])
		var restante: int = GameManager.obra_segundos_restantes(id)
		var dur: float = maxf(1.0, float(o.get("dur", 1.0)))
		datos[id] = {
			"progreso": clampf(1.0 - float(restante) / dur, 0.0, 1.0),
			"texto": Utilidades.formatear_cuenta_atras(restante),
		}
	return datos


func _actualizar_cabecera_huecos() -> void:
	_lbl_huecos.visible = GameManager.OBRAS_ACTIVAS
	_lbl_huecos.text = tr("ESTADIO_OBRAS_HUECOS").format({
		"n": GameManager.obras_en_curso.size(), "max": GameManager.OBRA_HUECOS
	})


# Cada segundo (solo con la pestaña a la vista y obras en marcha): cuenta atrás
# del campus y de la tarjeta "en obras". No reconstruye nada.
func _on_reloj_obras() -> void:
	if not is_visible_in_tree() or GameManager.obras_en_curso.is_empty():
		return
	_campus.set_obras(_datos_obras())
	_actualizar_obra_ui()


# Nivel, tope, coste y estado de un edificio. Es la única tabla de "qué es cada
# edificio": la usan el campus, el panel y la activación del botón.
func _datos_edificio(id: String) -> Dictionary:
	var d: Dictionary = {"es_token": false, "desbloqueado": true, "coste_tokens": 0,
		"tope": GameManager.NIVEL_MAXIMO_EDIFICIO}
	match id:
		"gradas_norte":
			d["nivel"] = GameManager.gradas_norte_nivel
			d["coste"] = GameManager.coste_gradas_norte()
			d["tope"]  = GameManager.NIVEL_MAXIMO_GRADAS_FONDO
		"gradas_sur":
			d["nivel"] = GameManager.gradas_sur_nivel
			d["coste"] = GameManager.coste_gradas_sur()
			d["tope"]  = GameManager.NIVEL_MAXIMO_GRADAS_FONDO
		"gradas_este":
			d["nivel"] = GameManager.gradas_este_nivel
			d["coste"] = GameManager.coste_gradas_este()
			d["tope"]  = GameManager.NIVEL_MAXIMO_GRADAS_LATERAL
		"gradas_oeste":
			d["nivel"] = GameManager.gradas_oeste_nivel
			d["coste"] = GameManager.coste_gradas_oeste()
			d["tope"]  = GameManager.NIVEL_MAXIMO_GRADAS_LATERAL
		"tienda":
			d["nivel"] = GameManager.tienda_nivel
			d["coste"] = GameManager.coste_tienda()
		"cafeteria":
			d["nivel"] = GameManager.cafeteria_nivel
			d["coste"] = GameManager.coste_cafeteria()
		"sala_prensa":
			d["nivel"] = GameManager.sala_prensa_nivel
			d["coste"] = GameManager.coste_sala_prensa()
		"palco_vip":
			d["nivel"] = GameManager.palco_vip_nivel
			d["coste"] = GameManager.coste_palco_vip()
			d["es_token"] = true
			d["desbloqueado"] = GameManager.palco_vip_desbloqueado
			d["coste_tokens"] = GameManager.COSTE_TOKEN_PALCO_VIP
		"academia":
			d["nivel"] = GameManager.academia_nivel
			d["coste"] = GameManager.coste_academia()
			d["es_token"] = true
			d["desbloqueado"] = GameManager.academia_desbloqueada
			d["coste_tokens"] = GameManager.COSTE_TOKEN_ACADEMIA
		"entrenador":
			d["nivel"] = GameManager.entrenador_nivel
			d["coste"] = GameManager.coste_entrenador()
			d["desbloqueado"] = GameManager.entrenador_desbloqueado
		_:
			d["nivel"] = 0
			d["coste"] = 0
	return d


# Rehace el panel del edificio elegido con las mismas tarjetas de siempre.
func _construir_panel_seleccion() -> void:
	for hijo in _zona_panel.get_children():
		_zona_panel.remove_child(hijo)
		hijo.queue_free()
	_boton_seleccion = null
	_obra_id = ""
	_obra_barra = null
	_obra_lbl = null
	_obra_btn_tokens = null
	_obra_btn_video = null

	# Edificio en obras: en vez de la tarjeta de mejora, su cuenta atrás.
	if GameManager.obra_en_curso(_seleccionado):
		_tarjeta_obra(_seleccionado)
		Ui.hacer_labels_flexibles(_zona_panel)
		return

	match _seleccionado:
		"gradas_norte":
			_tarjeta_fichas(ICONO_GRADAS, tr("ESTADIO_NOMBRE_GRADAS_NORTE"), GameManager.gradas_norte_nivel,
				GameManager.gradas_norte_nivel * GameManager.BONUS_GRADAS,
				GameManager.coste_gradas_norte(), "gradas_norte", GameManager.NIVEL_MAXIMO_GRADAS_FONDO)
		"gradas_sur":
			_tarjeta_fichas(ICONO_GRADAS, tr("ESTADIO_NOMBRE_GRADAS_SUR"), GameManager.gradas_sur_nivel,
				GameManager.gradas_sur_nivel * GameManager.BONUS_GRADAS,
				GameManager.coste_gradas_sur(), "gradas_sur", GameManager.NIVEL_MAXIMO_GRADAS_FONDO)
		"gradas_este":
			_tarjeta_fichas(ICONO_GRADAS, tr("ESTADIO_NOMBRE_GRADAS_ESTE"), GameManager.gradas_este_nivel,
				GameManager.gradas_este_nivel * GameManager.BONUS_GRADAS,
				GameManager.coste_gradas_este(), "gradas_este", GameManager.NIVEL_MAXIMO_GRADAS_LATERAL)
		"gradas_oeste":
			_tarjeta_fichas(ICONO_GRADAS, tr("ESTADIO_NOMBRE_GRADAS_OESTE"), GameManager.gradas_oeste_nivel,
				GameManager.gradas_oeste_nivel * GameManager.BONUS_GRADAS,
				GameManager.coste_gradas_oeste(), "gradas_oeste", GameManager.NIVEL_MAXIMO_GRADAS_LATERAL)
		"tienda":
			_tarjeta_fichas("res://assets/images/icons_tienda.png", tr("ESTADIO_NOMBRE_TIENDA"), GameManager.tienda_nivel,
				GameManager.tienda_nivel * GameManager.BONUS_TIENDA,
				GameManager.coste_tienda(), "tienda")
		"cafeteria":
			_tarjeta_fichas("res://assets/images/icons_cafeteria.png", tr("ESTADIO_NOMBRE_CAFETERIA"), GameManager.cafeteria_nivel,
				GameManager.cafeteria_nivel * GameManager.BONUS_CAFETERIA,
				GameManager.coste_cafeteria(), "cafeteria")
		"sala_prensa":
			_tarjeta_fichas("res://assets/images/icons_sala_prensa.png", tr("ESTADIO_NOMBRE_SALA_PRENSA"), GameManager.sala_prensa_nivel,
				GameManager.sala_prensa_nivel * GameManager.BONUS_SALA_PRENSA,
				GameManager.coste_sala_prensa(), "sala_prensa")
		"palco_vip":
			_tarjeta_token("res://assets/images/icons_palco_vip.png", tr("ESTADIO_NOMBRE_PALCO_VIP"),
				GameManager.palco_vip_desbloqueado,
				GameManager.palco_vip_nivel,
				GameManager.palco_vip_nivel * GameManager.BONUS_PALCO_VIP,
				GameManager.coste_palco_vip(),
				GameManager.COSTE_TOKEN_PALCO_VIP, "palco_vip")
		"academia":
			_tarjeta_token("res://assets/images/icons_academia.png", tr("ESTADIO_NOMBRE_ACADEMIA"),
				GameManager.academia_desbloqueada,
				GameManager.academia_nivel,
				GameManager.academia_nivel * GameManager.BONUS_ACADEMIA,
				GameManager.coste_academia(),
				GameManager.COSTE_TOKEN_ACADEMIA, "academia")
		"entrenador":
			_tarjeta_entrenador()
	Ui.hacer_labels_flexibles(_zona_panel)
	_actualizar_botones()


# "⏱ Obra: 2 min": lo que tardará la mejora al nivel siguiente.
func _añadir_linea_duracion(vbox: VBoxContainer, nivel_actual: int) -> void:
	if not GameManager.OBRAS_ACTIVAS:
		return
	var lbl := Label.new()
	lbl.text = tr("ESTADIO_OBRA_DURACION").format({"t": Utilidades.formatear_espera(GameManager.obra_segundos_para_nivel(nivel_actual + 1))})
	lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
	vbox.add_child(lbl)


func _crear_icono(ruta: String) -> TextureRect:
	var icon = TextureRect.new()
	icon.texture             = load(ruta)
	icon.custom_minimum_size = Vector2(Ui.ICONO_FILA, Ui.ICONO_FILA)
	icon.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode          = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical  = Control.SIZE_SHRINK_CENTER
	return icon


# Icono de token reutilizable (el mismo que se usa en "Desbloquear" y en
# la notificación de hito). Con expand_mode = EXPAND_IGNORE_SIZE para que
# el tamaño se respete siempre, tocara asset que tocara.
func _crear_icono_token(tamano: Vector2) -> TextureRect:
	var icon = TextureRect.new()
	icon.texture             = load("res://assets/images/coin_gold.png")
	icon.custom_minimum_size = tamano
	icon.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


func _tarjeta_fichas(icono_ruta: String, nombre: String, nivel: int, produccion: float, coste: int, id: String, tope: int = GameManager.NIVEL_MAXIMO_EDIFICIO) -> void:
	var panel = Ui.crear_panel_tarjeta()
	var hbox  = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)

	hbox.add_child(_crear_icono(icono_ruta))

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var al_maximo: bool = GameManager.esta_nivel_maximo(nivel, tope)

	var titulo = Label.new()
	if al_maximo:
		titulo.text = tr("ESTADIO_NIVEL_MAXIMO_FORMATO").format({"nombre": nombre})
	else:
		titulo.text = tr("ESTADIO_NIVEL_FORMATO").format({"nombre": nombre, "nivel": nivel})
	vbox.add_child(titulo)

	var info = Label.new()
	if al_maximo:
		# ── Al llegar al tope, ya no tiene sentido mostrar un precio ────────
		info.text = "+%.1f/s" % produccion
	else:
		info.text = "+%.1f/s  |  💵 %s" % [produccion, Utilidades.formatear_numero(coste)]
	info.add_theme_color_override("font_color", Ui.COLOR_TEXTO_OK)
	vbox.add_child(info)
	if not al_maximo:
		_añadir_linea_duracion(vbox, nivel)

	var btn = Button.new()
	btn.custom_minimum_size = Vector2(Ui.ANCHO_BOTON_MEDIO, 0)
	if al_maximo:
		# Clave compartida con PlantillaTab (por eso lleva prefijo COMUN_).
		btn.text     = tr("COMUN_BOTON_NIVEL_MAXIMO")
		btn.disabled = true
	else:
		btn.text     = tr("COMUN_MEJORAR")
		btn.disabled = not GameManager.puede_pagar_con_relleno(coste)
		btn.pressed.connect(_on_mejorar.bind(id))

	hbox.add_child(vbox)
	hbox.add_child(btn)
	panel.add_child(hbox)
	_boton_seleccion = btn
	_zona_panel.add_child(panel)


func _tarjeta_token(icono_ruta: String, nombre: String, desbloqueado: bool, nivel: int,
					produccion: float, coste_fichas: int,
					coste_tokens: int, id: String) -> void:
	var panel = Ui.crear_panel_tarjeta()
	var hbox  = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)

	var icon = _crear_icono(icono_ruta)
	if not desbloqueado:
		icon.modulate = Color(0.6, 0.6, 0.6)
	hbox.add_child(icon)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var titulo = Label.new()
	var btn    = Button.new()
	btn.custom_minimum_size = Vector2(Ui.ANCHO_BOTON_MEDIO, 0)

	if desbloqueado:
		var al_maximo: bool = GameManager.esta_nivel_maximo(nivel)

		if al_maximo:
			titulo.text = tr("ESTADIO_NIVEL_MAXIMO_FORMATO").format({"nombre": nombre})
		else:
			titulo.text = tr("ESTADIO_NIVEL_FORMATO").format({"nombre": nombre, "nivel": nivel})

		var info = Label.new()
		if al_maximo:
			info.text = "+%.1f/s" % produccion
		else:
			info.text = "+%.1f/s  |  💵 %s" % [produccion, Utilidades.formatear_numero(coste_fichas)]
		info.add_theme_color_override("font_color", Ui.COLOR_TEXTO_OK)
		vbox.add_child(titulo)
		vbox.add_child(info)
		if not al_maximo:
			_añadir_linea_duracion(vbox, nivel)

		if al_maximo:
			btn.text     = tr("COMUN_BOTON_NIVEL_MAXIMO")
			btn.disabled = true
		else:
			btn.text     = tr("COMUN_MEJORAR")
			btn.disabled = not GameManager.puede_pagar_con_relleno(coste_fichas)
			btn.pressed.connect(_on_mejorar.bind(id))
	else:
		titulo.text = "🔒 %s" % nombre
		titulo.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		vbox.add_child(titulo)

		var info_hbox = HBoxContainer.new()
		info_hbox.add_theme_constant_override("separation", 6)

		var info_lbl = Label.new()
		info_lbl.text = tr("ESTADIO_DESBLOQUEAR_TOKENS").format({"n": coste_tokens})
		info_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		info_hbox.add_child(info_lbl)

		info_hbox.add_child(_crear_icono_token(Vector2(Ui.ICONO_TOKEN, Ui.ICONO_TOKEN)))

		vbox.add_child(info_hbox)
		btn.text     = tr("COMUN_DESBLOQUEAR")
		btn.disabled = GameManager.tokens < coste_tokens
		btn.pressed.connect(_on_desbloquear.bind(id))

	hbox.add_child(vbox)
	hbox.add_child(btn)
	panel.add_child(hbox)
	_boton_seleccion = btn
	_zona_panel.add_child(panel)


# Tarjeta especial del Entrenador — 3 estados posibles:
#  1) Bloqueado por división: todavía no has llegado a Regional III.
#     Se muestra gris con el requisito, sin ningún botón pulsable.
#  2) Desbloqueable: ya llegaste a la división, pero no lo has pagado
#     todavía. Botón "Desbloquear" con coste en fichas + tokens (la primera
#     vez en toda la partida; en los ciclos siguientes es gratis).
#  3) Normal: ya desbloqueado, tarjeta de mejora como cualquier otra.
func _tarjeta_entrenador() -> void:
	if GameManager.entrenador_desbloqueado:
		_tarjeta_fichas("res://assets/images/icons_entrenador.png", tr("ESTADIO_NOMBRE_ENTRENADOR"),
			GameManager.entrenador_nivel,
			GameManager.entrenador_nivel * GameManager.ENTRENADOR_BONUS_PRODUCCION_POR_NIVEL * 100.0,
			GameManager.coste_entrenador(), "entrenador")
		return

	var panel = Ui.crear_panel_tarjeta()
	var hbox  = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)

	var icon = _crear_icono("res://assets/images/icons_entrenador.png")
	icon.modulate = Color(0.6, 0.6, 0.6)
	hbox.add_child(icon)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var btn = Button.new()
	btn.custom_minimum_size = Vector2(Ui.ANCHO_BOTON_MEDIO, 0)

	if not GameManager.entrenador_desbloqueable_por_division():
		# Estado 1: bloqueado por progreso, no por precio. Sin botón —
		# no hay nada que pulsar todavía, solo mostramos el requisito.
		var titulo = Label.new()
		titulo.text = "🔒 %s" % tr("ESTADIO_NOMBRE_ENTRENADOR")
		titulo.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		vbox.add_child(titulo)

		# El nombre de la división sale de nombre_division_por_nivel(), que
		# ya decide por idioma (nombre real en es, "Tier N" en en/pt_BR) —
		# así este requisito no se queda con "Regional III" fijo si el
		# jugador está jugando en inglés o portugués.
		var info = Label.new()
		info.text = tr("ESTADIO_ENTRENADOR_REQUISITO").format({
			"division": GameManager.nombre_division_por_nivel(GameManager.DIVISION_DESBLOQUEO_ENTRENADOR)
		})
		info.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		vbox.add_child(info)

		btn.text     = tr("ESTADIO_BOTON_BLOQUEADO")
		btn.disabled = true
	else:
		# Estado 2: ya puedes desbloquearlo, pagando fichas + tokens a la vez.
		var titulo = Label.new()
		titulo.text = "🔒 %s" % tr("ESTADIO_NOMBRE_ENTRENADOR")
		titulo.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		vbox.add_child(titulo)

		var info_hbox = HBoxContainer.new()
		info_hbox.add_theme_constant_override("separation", 6)

		var es_gratis: bool = GameManager.entrenador_desbloqueo_es_gratis()
		var info_lbl = Label.new()
		if es_gratis:
			info_lbl.text = tr("ESTADIO_ENTRENADOR_DESBLOQUEAR_GRATIS")
		else:
			info_lbl.text = tr("ESTADIO_ENTRENADOR_DESBLOQUEAR_COSTE").format({
				"fichas": Utilidades.formatear_numero(GameManager.COSTE_FICHAS_DESBLOQUEO_ENTRENADOR),
				"tokens": GameManager.COSTE_TOKEN_DESBLOQUEO_ENTRENADOR
			})
		info_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		info_hbox.add_child(info_lbl)
		if not es_gratis:
			info_hbox.add_child(_crear_icono_token(Vector2(Ui.ICONO_TOKEN_PEQUENO, Ui.ICONO_TOKEN_PEQUENO)))

		vbox.add_child(info_hbox)

		btn.text     = tr("COMUN_DESBLOQUEAR")
		btn.disabled = not es_gratis and not GameManager.puede_pagar_con_relleno(
			GameManager.COSTE_FICHAS_DESBLOQUEO_ENTRENADOR,
			GameManager.COSTE_TOKEN_DESBLOQUEO_ENTRENADOR
		)
		btn.pressed.connect(_on_desbloquear_entrenador)

	hbox.add_child(vbox)
	hbox.add_child(btn)
	panel.add_child(hbox)
	_boton_seleccion = btn
	_zona_panel.add_child(panel)


# Tarjeta del edificio EN OBRAS: título (nivel ➜ nivel+1), barra, cuenta atrás y
# los dos botones para acelerar (tokens = terminar del todo; vídeo = quita minutos).
func _tarjeta_obra(id: String) -> void:
	var nivel: int = GameManager._nivel_edificio(id)
	var panel = Ui.crear_panel_tarjeta()
	var todo := VBoxContainer.new()
	todo.add_theme_constant_override("separation", 8)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	fila.add_child(_crear_icono(ICONOS_EDIFICIO.get(id, ICONO_GRADAS)))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var titulo := Label.new()
	titulo.text = tr("ESTADIO_OBRA_TITULO").format({
		"nombre": tr(CLAVES_NOMBRE_EDIFICIO.get(id, "")), "de": nivel, "a": nivel + 1
	})
	col.add_child(titulo)
	_obra_barra = Ui.crear_barra_progreso()
	col.add_child(_obra_barra)
	_obra_lbl = Label.new()
	_obra_lbl.add_theme_color_override("font_color", Color("#F4A100"))
	col.add_child(_obra_lbl)
	fila.add_child(col)
	todo.add_child(fila)

	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	_obra_btn_tokens = Button.new()
	_obra_btn_tokens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_obra_btn_tokens.pressed.connect(_on_terminar_obra_tokens.bind(id))
	botones.add_child(_obra_btn_tokens)
	_obra_btn_video = Button.new()
	_obra_btn_video.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_obra_btn_video.pressed.connect(_on_acelerar_obra_video.bind(id))
	botones.add_child(_obra_btn_video)
	todo.add_child(botones)

	panel.add_child(todo)
	_zona_panel.add_child(panel)
	_obra_id = id
	_actualizar_obra_ui()


# Barra, cuenta atrás y estado de los dos botones de la tarjeta "en obras".
func _actualizar_obra_ui() -> void:
	if _obra_id == "" or _obra_barra == null or not is_instance_valid(_obra_barra):
		return
	var o: Dictionary = GameManager.obra_de(_obra_id)
	if o.is_empty():
		return
	var restante: int = GameManager.obra_segundos_restantes(_obra_id)
	_obra_barra.value = clampf(1.0 - float(restante) / maxf(1.0, float(o.get("dur", 1.0))), 0.0, 1.0)
	_obra_lbl.text = tr("ESTADIO_OBRA_EN_CURSO").format({"t": Utilidades.formatear_cuenta_atras(restante)})

	var coste: int = GameManager.tokens_para_acelerar(restante)
	if coste == 0:
		_obra_btn_tokens.text = tr("COMUN_TERMINAR_YA")
	else:
		_obra_btn_tokens.text = tr("COMUN_TERMINAR_TOKEN_UNO" if coste == 1 else "COMUN_TERMINAR_TOKENS").format({"n": coste})
	_obra_btn_tokens.disabled = GameManager.tokens < coste

	# Los vídeos de obras tienen su propio contador (aparte de los del Club).
	if GameManager.puede_ver_video_acelerar(GameManager.VIDEO_OBRAS):
		_obra_btn_video.text = tr("COMUN_VIDEO_QUITA").format({"min": int(GameManager.VIDEO_ACELERAR_SEGUNDOS / 60.0)})
		_obra_btn_video.disabled = false
	elif GameManager.videos_acelerar_vistos_hoy(GameManager.VIDEO_OBRAS) >= GameManager.videos_acelerar_maximo(GameManager.VIDEO_OBRAS):
		_obra_btn_video.text = tr("COMUN_VIDEO_SIN_HOY")
		_obra_btn_video.disabled = true
	else:
		_obra_btn_video.text = tr("COMUN_VIDEO_EN").format({"t": Utilidades.formatear_ms(GameManager.segundos_para_siguiente_video_acelerar(GameManager.VIDEO_OBRAS))})
		_obra_btn_video.disabled = true


# Terminar con tokens: gratis si quedan ≤ 60 s; si no, pide confirmación.
func _on_terminar_obra_tokens(id: String) -> void:
	var coste: int = GameManager.tokens_para_acelerar(GameManager.obra_segundos_restantes(id))
	if coste == 0:
		GameManager.acelerar_obra_con_tokens(id)
		return
	Ui.confirmar_gasto_tokens(self, tr(CLAVES_NOMBRE_EDIFICIO.get(id, "")), coste,
		func(): GameManager.acelerar_obra_con_tokens(id))


# Mientras no haya AdMob (Fase 5), el vídeo se da por visto, como en el Club.
func _on_acelerar_obra_video(id: String) -> void:
	GameManager.acelerar_obra_con_video(id)


# Solo hay un botón de mejora a la vez (el del edificio elegido): se activa o
# desactiva según las fichas y los tokens que haya en cada momento.
func _actualizar_botones() -> void:
	# Tarjeta "en obras": se refresca su propia cuenta atrás y botones.
	if _obra_btn_tokens != null and is_instance_valid(_obra_btn_tokens):
		_actualizar_obra_ui()
		return
	if _boton_seleccion == null or not is_instance_valid(_boton_seleccion):
		return
	# Si es un botón de MEJORAR (no de desbloquear), con las 3 obras ocupadas
	# pasa a decir "Sin huecos".
	var d: Dictionary = _datos_edificio(_seleccionado)
	if d["desbloqueado"] and not GameManager.esta_nivel_maximo(d["nivel"], d["tope"]):
		_boton_seleccion.text = tr("ESTADIO_SIN_HUECOS") if _sin_huecos() else tr("COMUN_MEJORAR")
	_boton_seleccion.disabled = _boton_desactivado(_seleccionado)


func _sin_huecos() -> bool:
	return GameManager.OBRAS_ACTIVAS and GameManager.obras_huecos_libres() == 0


func _boton_desactivado(id: String) -> bool:
	var d: Dictionary = _datos_edificio(id)
	# El Entrenador tiene 3 estados (bloqueado por división / desbloqueable
	# pagando fichas + tokens a la vez / mejora normal).
	if id == "entrenador":
		if GameManager.entrenador_desbloqueado:
			return GameManager.esta_nivel_maximo(GameManager.entrenador_nivel) or _sin_huecos() \
				or not GameManager.puede_pagar_con_relleno(GameManager.coste_entrenador())
		if not GameManager.entrenador_desbloqueable_por_division():
			return true
		return not GameManager.entrenador_desbloqueo_es_gratis() and not GameManager.puede_pagar_con_relleno(
			GameManager.COSTE_FICHAS_DESBLOQUEO_ENTRENADOR,
			GameManager.COSTE_TOKEN_DESBLOQUEO_ENTRENADOR
		)
	if d["es_token"] and not d["desbloqueado"]:
		return GameManager.tokens < d["coste_tokens"]
	if GameManager.esta_nivel_maximo(d["nivel"], d["tope"]) or _sin_huecos():
		return true
	return not GameManager.puede_pagar_con_relleno(d["coste"])


# Si tienes las fichas, mejora directamente. Si faltan pero llegan los tokens,
# avisa de cuánto costaría completarlas y deja elegir entre esperar o pagar.
func _on_mejorar(id: String) -> void:
	var coste: int = GameManager._coste_edificio(id)
	if coste < 0:
		return
	if GameManager.fichas >= coste:
		GameManager.mejorar_edificio_con_relleno(id)
		return
	_mostrar_aviso_relleno(
		tr(CLAVES_NOMBRE_EDIFICIO.get(id, "")),
		GameManager.fichas_que_faltan(coste),
		GameManager.tokens_relleno(coste),
		func(): GameManager.mejorar_edificio_con_relleno(id)
	)


# Igual para el desbloqueo del Entrenador: el total incluye su token de siempre.
func _on_desbloquear_entrenador() -> void:
	# Gratis (ya pagado en un ciclo anterior): se desbloquea sin aviso de relleno.
	if GameManager.entrenador_desbloqueo_es_gratis():
		GameManager.desbloquear_entrenador()
		return
	var coste: float = GameManager.COSTE_FICHAS_DESBLOQUEO_ENTRENADOR
	if GameManager.fichas >= coste:
		GameManager.desbloquear_entrenador_con_relleno()
		return
	_mostrar_aviso_relleno(
		tr("ESTADIO_NOMBRE_ENTRENADOR"),
		GameManager.fichas_que_faltan(coste),
		GameManager.tokens_relleno(coste) + GameManager.COSTE_TOKEN_DESBLOQUEO_ENTRENADOR,
		func(): GameManager.desbloquear_entrenador_con_relleno()
	)


# Aviso de confirmación del relleno. "tokens_total" es lo que se cobrará en
# tokens en total. El diálogo es modal, así que su texto se compone al pulsar.
func _mostrar_aviso_relleno(nombre_edificio: String, faltan: float, tokens_total: int, accion: Callable) -> void:
	var dialogo := ConfirmationDialog.new()
	dialogo.title       = tr("ESTADIO_RELLENO_TITULO")
	dialogo.dialog_text = "%s\n\n%s" % [
		tr("ESTADIO_RELLENO_PREGUNTA").format({
			"faltan":   Utilidades.formatear_numero(faltan),
			"edificio": nombre_edificio
		}),
		tr("ESTADIO_RELLENO_OFERTA_UNO" if tokens_total == 1 else "ESTADIO_RELLENO_OFERTA").format({"n": tokens_total})
	]
	Ui.preparar_dialogo_texto(dialogo, get_viewport().get_visible_rect().size.x)
	dialogo.get_ok_button().text     = tr("ESTADIO_RELLENO_PAGAR_UNO" if tokens_total == 1 else "ESTADIO_RELLENO_PAGAR").format({"n": tokens_total})
	dialogo.get_cancel_button().text = tr("ESTADIO_RELLENO_ESPERAR")
	dialogo.confirmed.connect(func():
		accion.call()
		dialogo.queue_free()
	)
	dialogo.canceled.connect(dialogo.queue_free)
	add_child(dialogo)
	dialogo.popup_centered()


func _on_desbloquear(id: String) -> void:
	match id:
		"palco_vip": GameManager.desbloquear_palco_vip()
		"academia":  GameManager.desbloquear_academia()


# ─────────────────────────────────────────────────────────────────────────
#  Aviso visual al alcanzar un hito de tokens (nivel 10/20/30/40/50)
# ─────────────────────────────────────────────────────────────────────────
func _on_hito_edificio_alcanzado(edificio: String, nivel: int, tokens_ganados: int) -> void:
	_mostrar_notificacion_hito(edificio, nivel, tokens_ganados)

# "edificio" llega como CLAVE de traducción (ej. "ESTADIO_NOMBRE_PALCO_VIP"),
# no como texto ya traducido — se traduce aquí, al pintar, no en
# GameManager.gd al emitirla (ver nota junto a _comprobar_hito_tokens()).
func _mostrar_notificacion_hito(edificio: String, nivel: int, tokens_ganados: int) -> void:
	# Si ya hay una notificación en pantalla (poco probable, pero por si acaso),
	# la quitamos antes de mostrar la nueva.
	if notificacion_actual != null and is_instance_valid(notificacion_actual):
		notificacion_actual.queue_free()

	var panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.35, 0.16, 0.95)  # Verde oscuro de la paleta del proyecto
	style.set_corner_radius_all(8)
	style.content_margin_left   = 12
	style.content_margin_right  = 12
	style.content_margin_top    = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)

	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)

	var lbl = Label.new()
	lbl.text = tr("ESTADIO_HITO_NOTIFICACION").format({
		"edificio": tr(edificio),
		"nivel":    nivel,
		"tokens":   tokens_ganados
	})
	lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(lbl)

	hbox.add_child(_crear_icono_token(Vector2(Ui.ICONO_TOKEN, Ui.ICONO_TOKEN)))

	panel.add_child(hbox)
	edificios_container.add_child(panel)
	edificios_container.move_child(panel, 0)
	notificacion_actual = panel

	# ── Fundido de entrada, pausa, fundido de salida y autodestrucción ──────
	panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.25)
	tween.tween_interval(2.0)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	tween.finished.connect(func():
		if is_instance_valid(panel):
			panel.queue_free()
		notificacion_actual = null
		)
