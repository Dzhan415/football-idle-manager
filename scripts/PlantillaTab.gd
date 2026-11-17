extends PanelContainer

# ─────────────────────────────────────────
#  ESTILO (mismos colores/fuentes que el resto del juego)
# ─────────────────────────────────────────
# Colores y fuentes compartidos: ver Ui.gd.
const COLOR_VERDE_OSCURO := Ui.COLOR_VERDE_OSCURO
const COLOR_DORADO       := Ui.COLOR_DORADO
const COLOR_BLANCO       := Ui.COLOR_BLANCO

# Mismos colores exactos que MercadoTab.gd usa para la rareza en el
# Mercado Premium — así un jugador Estrella se ve igual de "Estrella" en
# las dos pestañas, sin inventar una paleta nueva que no encaje.
const COLOR_RAREZA_NORMAL    := Ui.COLOR_TEXTO_SUAVE
const COLOR_RAREZA_DESTACADO := Color(0.4, 0.8, 1.0)
const COLOR_RAREZA_ESTRELLA  := Color(1.0, 0.84, 0.0)

# Icono genérico reutilizado (ball.png, ya existe en el proyecto), teñido
# por color de rareza. Decisión de diseño: no hay arte por jugador, no es
# viable con jugadores ilimitados en Plantilla.
const RUTA_ICONO_GENERICO: String = "res://assets/images/ball.png"

# LOCALIZACIÓN — Antes era una variable local de _ready(); ahora se guarda
# para poder repintarle el texto al cambiar de idioma.
var titulo_label: Label
var overall_label: Label
# Aviso informativo de tope (Mercado al máximo / overall al tope). Texto y
# condiciones en GameManager.aviso_tope_overall(); oculto si no hay aviso.
var aviso_label: Label
var jugadores_container: VBoxContainer

# [{ "boton": Button, "indice": int }] — para actualizar el estado
# "disabled" del botón Entrenar en cada cambio de fichas, sin reconstruir
# toda la lista (mismo patrón que _actualizar_botones() en EstadioTab).
var botones_entrenar: Array = []

# La lista se reconstruye entera: solo una vez por frame y solo si la pestaña
# se ve (si cambia estando oculta, se hace al volver a mostrarla).
var _lista_sucia: bool = false
var _lista_diferida: bool = false

# Bloque "Fichajes — cooldown de venta" (post-v0.8.0): mismo patrón que
# botones_entrenar, pero para refrescar el texto/estado del botón
# "Vender" mientras dura el cooldown de 12h, sin reconstruir toda la lista.
var botones_vender: Array = []
var timer_vender: Timer

# Entrenamientos con tiempo: contador "💪 Entrenamientos: 2/3" y las tarjetas de
# jugadores que están entrenando (se refrescan cada segundo, sin reconstruir).
var huecos_label: Label
var entrenando_ui: Array = []


func _ready() -> void:
	# Toda la UI se construye por código, igual que en ClubTab.gd.
	for hijo in get_children():
		hijo.queue_free()

	var vbox: VBoxContainer = Ui.crear_pantalla_scroll(self, 14)

	# El texto del título lo pone _aplicar_textos_estaticos().
	titulo_label = _crear_label("", Ui.FUENTE_TITULO, COLOR_DORADO, true)
	vbox.add_child(titulo_label)

	overall_label = _crear_label("", Ui.FUENTE_PEQUENA, COLOR_BLANCO, false)
	overall_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(overall_label)

	aviso_label = _crear_label("", Ui.FUENTE_PEQUENA, COLOR_DORADO, false)
	aviso_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	aviso_label.visible       = false
	vbox.add_child(aviso_label)

	huecos_label = _crear_label("", Ui.FUENTE_PEQUENA, Ui.COLOR_TEXTO_SUAVE, false)
	huecos_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(huecos_label)

	jugadores_container = VBoxContainer.new()
	jugadores_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jugadores_container.add_theme_constant_override("separation", Ui.SEPARACION)
	vbox.add_child(jugadores_container)

	# Cooldown de venta medido en horas: no hace falta refrescar cada
	# segundo (como el countdown de vídeos, que sí es en minutos). Cada
	# 30s es de sobra para que el texto "Xh Xm" se sienta al día.
	timer_vender = Timer.new()
	timer_vender.wait_time = 30.0
	timer_vender.autostart = true
	timer_vender.timeout.connect(_actualizar_botones_vender)
	add_child(timer_vender)

	# Cuenta atrás de los entrenamientos: cada segundo, solo a la vista.
	var reloj_entrenamientos := Timer.new()
	reloj_entrenamientos.wait_time = 1.0
	reloj_entrenamientos.autostart = true
	reloj_entrenamientos.timeout.connect(_on_reloj_entrenamientos)
	add_child(reloj_entrenamientos)
	GameManager.entrenamientos_actualizados.connect(_construir_lista)
	GameManager.plantilla_actualizada.connect(_construir_lista)
	visibility_changed.connect(_on_visibilidad_cambiada)
	GameManager.overall_actualizado.connect(func(_o): _actualizar_overall_label())
	# Al acabar la temporada puede cambiar la condición de prestigio del aviso.
	GameManager.temporada_finalizada.connect(func(_p, _t, _f, _k, _r): _actualizar_overall_label())
	GameManager.fichas_actualizadas.connect(func(_f): _actualizar_botones_entrenar())
	# LOCALIZACIÓN — cambio de idioma en caliente.
	GameManager.idioma_cambiado.connect(func(_i): _aplicar_textos_estaticos())

	_aplicar_textos_estaticos()


# LOCALIZACIÓN — Repinta el título (lo único estático) y reconstruye la
# lista entera, que ya llama a _actualizar_overall_label() al final (tanto
# en la rama de lista vacía como en la normal), así que el desglose de
# overall y el aviso de tope también se repintan en el idioma nuevo.
func _aplicar_textos_estaticos() -> void:
	titulo_label.text = tr("PLANTILLA_TITULO")
	_construir_lista()


# ─────────────────────────────────────────
#  CABECERA: desglose de overall_total()
# ─────────────────────────────────────────
func _actualizar_overall_label() -> void:
	var bono_entrenador: int = 0
	if GameManager.entrenador_desbloqueado:
		bono_entrenador = int(GameManager.entrenador_nivel * GameManager.ENTRENADOR_BONUS_OVR_POR_NIVEL)
	var bono_entrenamiento: int = int(GameManager._bono_entrenamiento_total())

	overall_label.text = tr("PLANTILLA_OVERALL_DESGLOSE").format({
		"total":             GameManager.overall_total(),
		"mercado":           GameManager.overall_equipo,
		"mercado_max":       GameManager._tope_overall_equipo_actual(),
		"entrenador":        bono_entrenador,
		"entrenador_max":    GameManager.entrenador_bono_maximo(),
		"entrenamiento":     bono_entrenamiento,
		"entrenamiento_max": GameManager.entrenamiento_bono_maximo(),
		"tope":              GameManager._tope_overall_actual()
	})

	var aviso: String  = GameManager.aviso_tope_overall()
	aviso_label.text    = aviso
	aviso_label.visible = aviso != ""


# ─────────────────────────────────────────
#  LISTA DE JUGADORES
# ─────────────────────────────────────────
func _construir_lista() -> void:
	_lista_sucia = true
	if not is_visible_in_tree() or _lista_diferida:
		return
	_lista_diferida = true
	_reconstruir_lista.call_deferred()


func _on_visibilidad_cambiada() -> void:
	if not is_visible_in_tree():
		return
	if _lista_sucia and not _lista_diferida:
		_lista_diferida = true
		_reconstruir_lista.call_deferred()
	_actualizar_botones_entrenar()


func _reconstruir_lista() -> void:
	_lista_diferida = false
	if not _lista_sucia or not is_visible_in_tree():
		return
	_lista_sucia = false
	for child in jugadores_container.get_children():
		jugadores_container.remove_child(child)
		child.queue_free()
	botones_entrenar.clear()
	botones_vender.clear()
	entrenando_ui.clear()
	_actualizar_cabecera_huecos()

	if GameManager.plantilla.is_empty():
		var contenedor_vacio := VBoxContainer.new()
		contenedor_vacio.alignment             = BoxContainer.ALIGNMENT_CENTER
		contenedor_vacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor_vacio.add_theme_constant_override("separation", 12)

		if ResourceLoader.exists(RUTA_ICONO_GENERICO):
			var icon := TextureRect.new()
			icon.texture               = load(RUTA_ICONO_GENERICO)
			icon.custom_minimum_size   = Vector2(72, 72)
			icon.stretch_mode          = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.expand_mode           = TextureRect.EXPAND_IGNORE_SIZE
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			contenedor_vacio.add_child(icon)

		var lbl := _crear_label(tr("PLANTILLA_VACIA_TITULO"), Ui.FUENTE_CUERPO, Ui.COLOR_TEXTO_SUAVE, false)
		lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor_vacio.add_child(lbl)

		var sub_lbl := _crear_label(tr("PLANTILLA_VACIA_SUBTITULO"), Ui.FUENTE_PEQUENA, Ui.COLOR_TEXTO_TENUE, false)
		sub_lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor_vacio.add_child(sub_lbl)

		jugadores_container.add_child(contenedor_vacio)
		_actualizar_overall_label()
		return

	for i in GameManager.plantilla.size():
		jugadores_container.add_child(_envolver_tarjeta(_crear_tarjeta_jugador(GameManager.plantilla[i], i)))

	_actualizar_overall_label()


func _envolver_tarjeta(tarjeta: Control) -> PanelContainer:
	return Ui.envolver_tarjeta(tarjeta)


# El identificador de rareza ("Normal"/"Destacado"/"Estrella") es el valor
# guardado en el save: aquí solo se usa para elegir color. El nombre que se
# MUESTRA sale de GameManager.nombre_rareza(), que lo traduce al pintar.
func _color_rareza(rareza: String) -> Color:
	match rareza:
		"Estrella":  return COLOR_RAREZA_ESTRELLA
		"Destacado": return COLOR_RAREZA_DESTACADO
		_:           return COLOR_RAREZA_NORMAL


func _crear_tarjeta_jugador(jugador: Dictionary, indice: int) -> VBoxContainer:
	# Dos filas (antes todo iba en una y el texto de entrenamiento no cabía):
	#   [icono] nombre ............ rareza
	#           OVR 47
	#           Entrenamiento Nv. 0/10 (+0.0 OVR)
	#   [   Entrenar 💵 300   ] [   Vender (11h 59m)   ]
	var tarjeta := VBoxContainer.new()
	tarjeta.add_theme_constant_override("separation", Ui.SEPARACION)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var rareza: String = jugador.get("rareza", "Normal")
	var color: Color   = _color_rareza(rareza)

	var fila_info := HBoxContainer.new()
	fila_info.add_theme_constant_override("separation", 12)
	tarjeta.add_child(fila_info)

	# Icono genérico + color de rareza (ver nota de diseño arriba)
	var icon := TextureRect.new()
	if ResourceLoader.exists(RUTA_ICONO_GENERICO):
		icon.texture = load(RUTA_ICONO_GENERICO)
	icon.modulate             = color
	icon.custom_minimum_size  = Vector2(Ui.ICONO_FILA, Ui.ICONO_FILA)
	icon.stretch_mode         = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode          = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical  = Control.SIZE_SHRINK_CENTER
	fila_info.add_child(icon)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_info.add_child(vbox)

	var fila_nombre := HBoxContainer.new()
	fila_nombre.add_theme_constant_override("separation", 8)

	var nombre_lbl := Label.new()
	nombre_lbl.text                  = jugador["nombre"]
	nombre_lbl.clip_text             = true
	nombre_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nombre_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_nombre.add_child(nombre_lbl)

	var rareza_lbl := Label.new()
	rareza_lbl.text = GameManager.nombre_rareza(rareza)
	rareza_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	rareza_lbl.add_theme_color_override("font_color", color)
	fila_nombre.add_child(rareza_lbl)

	vbox.add_child(fila_nombre)

	var overall_lbl := Label.new()
	overall_lbl.text = "OVR %d" % int(jugador["overall"])
	overall_lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_OK)
	overall_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	vbox.add_child(overall_lbl)

	var nivel_ent: int = jugador.get("nivel_entrenamiento", 0)
	var bono_ovr: float = GameManager.bono_entrenamiento_jugador(jugador)
	var bono_texto: String = "%.1f" % bono_ovr
	var entrenamiento_lbl := Label.new()
	entrenamiento_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	entrenamiento_lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
	entrenamiento_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if nivel_ent >= GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		entrenamiento_lbl.text = tr("PLANTILLA_ENTRENAMIENTO_MAX").format({"bono": bono_texto})
	else:
		entrenamiento_lbl.text = tr("PLANTILLA_ENTRENAMIENTO_NIVEL").format({
			"n":    nivel_ent,
			"max":  GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR,
			"bono": bono_texto
		})
	vbox.add_child(entrenamiento_lbl)

	# Entrenando ahora mismo: cuenta atrás y botones para acelerar. No hay fila
	# de Entrenar/Vender (no se puede vender mientras entrena).
	if GameManager.jugador_entrenando(indice):
		_completar_tarjeta_entrenando(tarjeta, vbox, entrenamiento_lbl, indice, nivel_ent)
		return tarjeta
	if GameManager.ENTRENAMIENTOS_ACTIVOS and nivel_ent < GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		var duracion_lbl := Label.new()
		duracion_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
		duracion_lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		duracion_lbl.text = tr("PLANTILLA_ENTRENAMIENTO_DURACION").format({"t": Utilidades.formatear_espera(GameManager.entrenamiento_segundos(jugador, nivel_ent + 1))})
		vbox.add_child(duracion_lbl)

	# ── Botones, en su propia fila y a todo el ancho ─────────────────────
	var fila_botones := HBoxContainer.new()
	fila_botones.add_theme_constant_override("separation", Ui.SEPARACION)
	tarjeta.add_child(fila_botones)

	var btn_entrenar := Button.new()
	btn_entrenar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if nivel_ent >= GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		# Clave compartida con EstadioTab ("NV. MÁX"), por eso lleva prefijo
		# COMUN_ y no se duplica el texto.
		btn_entrenar.text     = tr("COMUN_BOTON_NIVEL_MAXIMO")
		btn_entrenar.disabled = true
	else:
		var coste: int = GameManager.coste_entrenamiento_jugador(indice)
		# Una sola línea ahora que el botón tiene todo el ancho de media fila.
		btn_entrenar.text     = _texto_boton_entrenar(coste)
		btn_entrenar.disabled = GameManager.fichas < coste or _sin_huecos_entrenar()
		if _sin_huecos_entrenar():
			btn_entrenar.text = tr("PLANTILLA_SIN_HUECOS")
		btn_entrenar.pressed.connect(_on_entrenar_pressed.bind(indice))
		botones_entrenar.append({"boton": btn_entrenar, "indice": indice})
	fila_botones.add_child(btn_entrenar)

	# ── Botón Vender ─────────────────────────────────────────────────────
	# Bloque "Fichajes — cooldown de venta" (post-v0.8.0): no se puede
	# vender hasta 12h después de fichar (COOLDOWN_VENTA_JUGADOR_SEGUNDOS),
	# para que fichar-vender-repetir deje de ser un grind gratis del
	# hito de fichajes. Mientras dura, el botón queda deshabilitado y
	# muestra cuánto falta, en vez de no hacer nada al pulsarlo.
	var btn_vender := Button.new()
	btn_vender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actualizar_texto_boton_vender(btn_vender, indice)
	btn_vender.pressed.connect(_confirmar_venta.bind(indice))
	fila_botones.add_child(btn_vender)

	botones_vender.append({"boton": btn_vender, "indice": indice})

	return tarjeta


func _on_entrenar_pressed(indice: int) -> void:
	GameManager.entrenar_jugador(indice)


# Reembolso del 50% de "precio_pagado" y aviso de que se pierde el
# entrenamiento invertido — el jugador tiene que verlo ANTES de confirmar,
# no descubrirlo después.
func _confirmar_venta(indice: int) -> void:
	if indice < 0 or indice >= GameManager.plantilla.size():
		return
	if not GameManager.puede_vender_jugador(indice):
		return  # por seguridad; el botón ya debería estar deshabilitado
	var jugador: Dictionary = GameManager.plantilla[indice]
	var reembolso: float    = jugador.get("precio_pagado", 0.0) * GameManager.PORCENTAJE_REEMBOLSO_VENTA
	# El porcentaje sale de la constante, para que el texto no se desincronice
	# si algún día cambia PORCENTAJE_REEMBOLSO_VENTA.
	var porcentaje: int = int(round(GameManager.PORCENTAJE_REEMBOLSO_VENTA * 100.0))

	var dialogo := ConfirmationDialog.new()
	dialogo.title       = tr("PLANTILLA_VENTA_TITULO")
	# 3 claves cortas unidas aquí con saltos de línea (en vez de una sola
	# clave con "\n" dentro de la celda del CSV).
	dialogo.dialog_text = "%s\n\n%s\n%s" % [
		tr("PLANTILLA_VENTA_PREGUNTA").format({"nombre": jugador["nombre"]}),
		tr("PLANTILLA_VENTA_REEMBOLSO").format({
			"reembolso": Utilidades.formatear_numero(reembolso),
			"pct":       porcentaje
		}),
		tr("PLANTILLA_VENTA_PERDIDA")
	]
	dialogo.get_ok_button().text = tr("PLANTILLA_BOTON_VENDER")
	Ui.preparar_dialogo_texto(dialogo, get_viewport().get_visible_rect().size.x)
	dialogo.confirmed.connect(func():
		GameManager.vender_jugador(indice)
	)
	add_child(dialogo)
	dialogo.popup_centered()


# Igual que _actualizar_botones() en EstadioTab: recalcula solo el estado
# "disabled" de Entrenar en cada cambio de fichas, sin reconstruir toda
# la lista (evitar el parpadeo y el coste de rehacer todas las tarjetas
# cada vez que sube 1 ficha por el idle tick).
func _actualizar_botones_entrenar() -> void:
	if not is_visible_in_tree():
		return
	for item in botones_entrenar:
		var indice: int = item["indice"]
		if indice < 0 or indice >= GameManager.plantilla.size():
			continue
		var jugador: Dictionary = GameManager.plantilla[indice]
		if jugador.get("nivel_entrenamiento", 0) >= GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
			continue
		var coste: int = GameManager.coste_entrenamiento_jugador(indice)
		var sin_huecos: bool = _sin_huecos_entrenar()
		item["boton"].text     = tr("PLANTILLA_SIN_HUECOS") if sin_huecos else _texto_boton_entrenar(coste)
		item["boton"].disabled = sin_huecos or GameManager.fichas < coste


# Texto/estado del botón Vender según el cooldown de 12h. Se reutiliza
# tanto al crear la tarjeta como al refrescar por el timer periódico.
# El "(11h 32m)" no se traduce: h y m valen igual en los tres idiomas.
func _actualizar_texto_boton_vender(boton: Button, indice: int) -> void:
	if GameManager.puede_vender_jugador(indice):
		boton.text     = tr("PLANTILLA_BOTON_VENDER")
		boton.disabled = false
	else:
		var segundos: int = GameManager.segundos_para_poder_vender(indice)
		boton.text     = tr("PLANTILLA_BOTON_VENDER") + " (" + Utilidades.formatear_hm(segundos) + ")"
		boton.disabled = true


# Llamado por timer_vender cada 30s: refresca solo el texto/estado de los
# botones Vender ya existentes, sin reconstruir la lista entera (mismo
# patrón que _actualizar_botones_entrenar()).
func _actualizar_botones_vender() -> void:
	for item in botones_vender:
		var indice: int = item["indice"]
		if indice < 0 or indice >= GameManager.plantilla.size():
			continue
		_actualizar_texto_boton_vender(item["boton"], indice)


func _texto_boton_entrenar(coste: int) -> String:
	return tr("PLANTILLA_BOTON_ENTRENAR") + "  💵 " + Utilidades.formatear_numero(coste)


func _sin_huecos_entrenar() -> bool:
	return GameManager.ENTRENAMIENTOS_ACTIVOS and GameManager.entrenamientos_huecos_libres() == 0


func _actualizar_cabecera_huecos() -> void:
	huecos_label.visible = GameManager.ENTRENAMIENTOS_ACTIVOS and not GameManager.plantilla.is_empty()
	huecos_label.text = tr("PLANTILLA_ENTRENAMIENTOS_HUECOS").format({
		"n": GameManager.entrenamientos_en_curso.size(), "max": GameManager.ENTRENAMIENTO_HUECOS
	})


# Tarjeta de un jugador que está entrenando: barra, cuenta atrás y los botones
# para acelerar (tokens = terminar del todo; vídeo = quita minutos).
func _completar_tarjeta_entrenando(tarjeta: VBoxContainer, vbox: VBoxContainer, lbl: Label, indice: int, nivel_ent: int) -> void:
	lbl.add_theme_color_override("font_color", Color("#F4A100"))
	var barra: ProgressBar = Ui.crear_barra_progreso()
	vbox.add_child(barra)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", Ui.SEPARACION)
	tarjeta.add_child(fila)
	var btn_tokens := Button.new()
	btn_tokens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tokens.pressed.connect(_on_terminar_entrenamiento_tokens.bind(int(GameManager.plantilla[indice]["uid"])))
	fila.add_child(btn_tokens)
	var btn_video := Button.new()
	btn_video.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_video.pressed.connect(_on_acelerar_entrenamiento_video.bind(int(GameManager.plantilla[indice]["uid"])))
	fila.add_child(btn_video)

	var item: Dictionary = {"uid": int(GameManager.plantilla[indice]["uid"]), "nivel": nivel_ent,
		"lbl": lbl, "barra": barra, "btn_tokens": btn_tokens, "btn_video": btn_video}
	entrenando_ui.append(item)
	_actualizar_entrenando_item(item)


func _actualizar_entrenando_item(item: Dictionary) -> void:
	var indice: int = GameManager.indice_jugador_por_uid(item["uid"])
	if indice < 0 or not is_instance_valid(item["lbl"]):
		return
	var e: Dictionary = GameManager.entrenamiento_de(item["uid"])
	if e.is_empty():
		return
	var restante: int = GameManager.entrenamiento_segundos_restantes(indice)
	item["barra"].value = clampf(1.0 - float(restante) / maxf(1.0, float(e.get("dur", 1.0))), 0.0, 1.0)
	item["lbl"].text = tr("PLANTILLA_ENTRENANDO").format({
		"de": item["nivel"], "a": int(item["nivel"]) + 1, "t": Utilidades.formatear_cuenta_atras(restante)
	})
	var coste: int = GameManager.tokens_para_acelerar(restante)
	if coste == 0:
		item["btn_tokens"].text = tr("COMUN_TERMINAR_YA")
	else:
		item["btn_tokens"].text = tr("COMUN_TERMINAR_TOKEN_UNO" if coste == 1 else "COMUN_TERMINAR_TOKENS").format({"n": coste})
	item["btn_tokens"].disabled = GameManager.tokens < coste

	# Los vídeos de entrenamiento tienen su propio contador (aparte de Club y obras).
	if GameManager.puede_ver_video_acelerar(GameManager.VIDEO_ENTRENAMIENTOS):
		item["btn_video"].text = tr("COMUN_VIDEO_QUITA").format({"min": int(GameManager.VIDEO_ACELERAR_SEGUNDOS / 60.0)})
		item["btn_video"].disabled = false
	elif GameManager.videos_acelerar_vistos_hoy(GameManager.VIDEO_ENTRENAMIENTOS) >= GameManager.videos_acelerar_maximo(GameManager.VIDEO_ENTRENAMIENTOS):
		item["btn_video"].text = tr("COMUN_VIDEO_SIN_HOY")
		item["btn_video"].disabled = true
	else:
		item["btn_video"].text = tr("COMUN_VIDEO_EN").format({"t": Utilidades.formatear_ms(GameManager.segundos_para_siguiente_video_acelerar(GameManager.VIDEO_ENTRENAMIENTOS))})
		item["btn_video"].disabled = true


# Cada segundo (solo a la vista y con entrenamientos en marcha).
func _on_reloj_entrenamientos() -> void:
	if not is_visible_in_tree() or entrenando_ui.is_empty():
		return
	for item in entrenando_ui:
		_actualizar_entrenando_item(item)


# Se identifica al jugador por su uid (la posición cambia si se vende otro).
func _on_terminar_entrenamiento_tokens(uid: int) -> void:
	var indice: int = GameManager.indice_jugador_por_uid(uid)
	if indice < 0:
		return
	var coste: int = GameManager.tokens_para_acelerar(GameManager.entrenamiento_segundos_restantes(indice))
	if coste == 0:
		GameManager.acelerar_entrenamiento_con_tokens(indice)
		return
	Ui.confirmar_gasto_tokens(self, String(GameManager.plantilla[indice]["nombre"]), coste, func():
		var i: int = GameManager.indice_jugador_por_uid(uid)
		if i >= 0:
			GameManager.acelerar_entrenamiento_con_tokens(i)
	)


# Mientras no haya AdMob (Fase 5), el vídeo se da por visto, como en el Club.
func _on_acelerar_entrenamiento_video(uid: int) -> void:
	var indice: int = GameManager.indice_jugador_por_uid(uid)
	if indice >= 0:
		GameManager.acelerar_entrenamiento_con_video(indice)


# ─────────────────────────────────────────
#  UTILIDAD: crear Label con estilo consistente
# ─────────────────────────────────────────
func _crear_label(texto: String, tamano: int, color: Color, usar_titulo: bool) -> Label:
	return Ui.crear_label(texto, tamano, color, usar_titulo)
