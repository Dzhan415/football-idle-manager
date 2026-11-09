extends PanelContainer

@onready var edificios_container: VBoxContainer = $VBoxContainer

# Control de la notificación de hito, para poder reemplazarla si llegan
# dos hitos muy seguidos (poco probable, pero por seguridad).
var notificacion_actual: PanelContainer = null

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
	visibility_changed.connect(_on_visibilidad_cambiada)

	GameManager.fichas_actualizadas.connect(func(_x): _actualizar_botones())
	GameManager.tokens_actualizados.connect(func(_t): _actualizar_botones())
	GameManager.estadio_mejorado.connect(func(_e, _n): _construir_edificios())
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
	for child in edificios_container.get_children():
		edificios_container.remove_child(child)
		child.queue_free()
	notificacion_actual = null

	_tarjeta_fichas("res://assets/images/icons_gradas.png", tr("ESTADIO_NOMBRE_GRADAS_NORTE"), GameManager.gradas_norte_nivel,
		GameManager.gradas_norte_nivel * GameManager.BONUS_GRADAS,
		GameManager.coste_gradas_norte(), "gradas_norte", GameManager.NIVEL_MAXIMO_GRADAS_FONDO)

	_tarjeta_fichas("res://assets/images/icons_gradas.png", tr("ESTADIO_NOMBRE_GRADAS_SUR"), GameManager.gradas_sur_nivel,
		GameManager.gradas_sur_nivel * GameManager.BONUS_GRADAS,
		GameManager.coste_gradas_sur(), "gradas_sur", GameManager.NIVEL_MAXIMO_GRADAS_FONDO)

	_tarjeta_fichas("res://assets/images/icons_gradas.png", tr("ESTADIO_NOMBRE_GRADAS_ESTE"), GameManager.gradas_este_nivel,
		GameManager.gradas_este_nivel * GameManager.BONUS_GRADAS,
		GameManager.coste_gradas_este(), "gradas_este", GameManager.NIVEL_MAXIMO_GRADAS_LATERAL)

	_tarjeta_fichas("res://assets/images/icons_gradas.png", tr("ESTADIO_NOMBRE_GRADAS_OESTE"), GameManager.gradas_oeste_nivel,
		GameManager.gradas_oeste_nivel * GameManager.BONUS_GRADAS,
		GameManager.coste_gradas_oeste(), "gradas_oeste", GameManager.NIVEL_MAXIMO_GRADAS_LATERAL)

	_tarjeta_fichas("res://assets/images/icons_tienda.png", tr("ESTADIO_NOMBRE_TIENDA"), GameManager.tienda_nivel,
		GameManager.tienda_nivel * GameManager.BONUS_TIENDA,
		GameManager.coste_tienda(), "tienda")

	_tarjeta_fichas("res://assets/images/icons_cafeteria.png", tr("ESTADIO_NOMBRE_CAFETERIA"), GameManager.cafeteria_nivel,
		GameManager.cafeteria_nivel * GameManager.BONUS_CAFETERIA,
		GameManager.coste_cafeteria(), "cafeteria")

	_tarjeta_fichas("res://assets/images/icons_sala_prensa.png", tr("ESTADIO_NOMBRE_SALA_PRENSA"), GameManager.sala_prensa_nivel,
		GameManager.sala_prensa_nivel * GameManager.BONUS_SALA_PRENSA,
		GameManager.coste_sala_prensa(), "sala_prensa")

	_tarjeta_token("res://assets/images/icons_palco_vip.png", tr("ESTADIO_NOMBRE_PALCO_VIP"),
		GameManager.palco_vip_desbloqueado,
		GameManager.palco_vip_nivel,
		GameManager.palco_vip_nivel * GameManager.BONUS_PALCO_VIP,
		GameManager.coste_palco_vip(),
		GameManager.COSTE_TOKEN_PALCO_VIP, "palco_vip")

	_tarjeta_token("res://assets/images/icons_academia.png", tr("ESTADIO_NOMBRE_ACADEMIA"),
		GameManager.academia_desbloqueada,
		GameManager.academia_nivel,
		GameManager.academia_nivel * GameManager.BONUS_ACADEMIA,
		GameManager.coste_academia(),
		GameManager.COSTE_TOKEN_ACADEMIA, "academia")

	_tarjeta_entrenador()
	Ui.hacer_labels_flexibles(edificios_container)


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
	edificios_container.add_child(panel)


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
	edificios_container.add_child(panel)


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
	edificios_container.add_child(panel)


func _actualizar_botones() -> void:
	# ── Filtramos solo los paneles que son tarjetas de edificio de verdad
	# (3 hijos: icono, vbox, botón). Así, si hay una notificación de hito
	# visible arriba, no la confundimos con una tarjeta.
	var tarjetas: Array = []
	for p in edificios_container.get_children():
		var hbox = p.get_child(0)
		if hbox.get_child_count() == 3:
			tarjetas.append(p)

	var datos: Array = [
		{"nivel": GameManager.gradas_norte_nivel, "coste": GameManager.coste_gradas_norte(),
			"es_token": false, "tope": GameManager.NIVEL_MAXIMO_GRADAS_FONDO},
		{"nivel": GameManager.gradas_sur_nivel,   "coste": GameManager.coste_gradas_sur(),
			"es_token": false, "tope": GameManager.NIVEL_MAXIMO_GRADAS_FONDO},
		{"nivel": GameManager.gradas_este_nivel,  "coste": GameManager.coste_gradas_este(),
			"es_token": false, "tope": GameManager.NIVEL_MAXIMO_GRADAS_LATERAL},
		{"nivel": GameManager.gradas_oeste_nivel, "coste": GameManager.coste_gradas_oeste(),
			"es_token": false, "tope": GameManager.NIVEL_MAXIMO_GRADAS_LATERAL},
		{"nivel": GameManager.tienda_nivel,      "coste": GameManager.coste_tienda(),      "es_token": false},
		{"nivel": GameManager.cafeteria_nivel,   "coste": GameManager.coste_cafeteria(),   "es_token": false},
		{"nivel": GameManager.sala_prensa_nivel, "coste": GameManager.coste_sala_prensa(), "es_token": false},
		{"nivel": GameManager.palco_vip_nivel,   "coste": GameManager.coste_palco_vip(),
			"es_token": true, "desbloqueado": GameManager.palco_vip_desbloqueado,
			"coste_tokens": GameManager.COSTE_TOKEN_PALCO_VIP},
		{"nivel": GameManager.academia_nivel,    "coste": GameManager.coste_academia(),
			"es_token": true, "desbloqueado": GameManager.academia_desbloqueada,
			"coste_tokens": GameManager.COSTE_TOKEN_ACADEMIA},
	]

	for i in min(tarjetas.size(), datos.size()):
		var btn = tarjetas[i].get_child(0).get_child(2)
		if not btn is Button:
			continue
		var d = datos[i]
		var tope: int = d.get("tope", GameManager.NIVEL_MAXIMO_EDIFICIO)
		if d["es_token"] and not d["desbloqueado"]:
			btn.disabled = GameManager.tokens < d["coste_tokens"]
		elif GameManager.esta_nivel_maximo(d["nivel"], tope):
			btn.disabled = true
		else:
			btn.disabled = not GameManager.puede_pagar_con_relleno(d["coste"])

	_actualizar_boton_entrenador()


# El Entrenador queda FUERA del bucle genérico de arriba porque tiene 3
# estados posibles en vez de 2 (bloqueado por división / desbloqueable
# pagando fichas+tokens / mejora normal), y el de "desbloqueable" necesita
# comprobar DOS monedas a la vez. Se actualiza aquí en cada cambio de
# fichas o tokens (antes solo se actualizaba reconstruyendo la tarjeta
# entera, y se quedaba con el botón "congelado" con el estado de cuando
# se construyó — este era el bug).
func _actualizar_boton_entrenador() -> void:
	var hijos: Array = edificios_container.get_children()
	if hijos.is_empty():
		return
	var panel = hijos[hijos.size() - 1]
	var hbox  = panel.get_child(0)
	if hbox.get_child_count() != 3:
		return
	var btn = hbox.get_child(2)
	if not btn is Button:
		return

	if GameManager.entrenador_desbloqueado:
		btn.disabled = (
			GameManager.esta_nivel_maximo(GameManager.entrenador_nivel)
			or not GameManager.puede_pagar_con_relleno(GameManager.coste_entrenador())
		)
	elif not GameManager.entrenador_desbloqueable_por_division():
		btn.disabled = true
	else:
		btn.disabled = not GameManager.entrenador_desbloqueo_es_gratis() and not GameManager.puede_pagar_con_relleno(
			GameManager.COSTE_FICHAS_DESBLOQUEO_ENTRENADOR,
			GameManager.COSTE_TOKEN_DESBLOQUEO_ENTRENADOR
		)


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
