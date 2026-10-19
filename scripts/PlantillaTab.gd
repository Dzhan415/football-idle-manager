extends PanelContainer

# ─────────────────────────────────────────
#  ESTILO (mismos colores/fuentes que el resto del juego)
# ─────────────────────────────────────────
const COLOR_VERDE_OSCURO := Color("#0F4A24")
const COLOR_DORADO       := Color("#F4C430")
const COLOR_BLANCO       := Color("#FFFFFF")

const FUENTE_TITULO := preload("res://assets/fonts/Oswald-Bold.ttf")

const MARGEN_LATERAL: int  = 18
const MARGEN_VERTICAL: int = 12

# Mismos colores exactos que MercadoTab.gd usa para la rareza en el
# Mercado Premium — así un jugador Estrella se ve igual de "Estrella" en
# las dos pestañas, sin inventar una paleta nueva que no encaje.
const COLOR_RAREZA_NORMAL    := Color(1, 1, 1, 0.5)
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

# Bloque "Fichajes — cooldown de venta" (post-v0.8.0): mismo patrón que
# botones_entrenar, pero para refrescar el texto/estado del botón
# "Vender" mientras dura el cooldown de 12h, sin reconstruir toda la lista.
var botones_vender: Array = []
var timer_vender: Timer


func _ready() -> void:
	# Toda la UI se construye por código, igual que en ClubTab.gd.
	for hijo in get_children():
		hijo.queue_free()

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_left", MARGEN_LATERAL)
	margen.add_theme_constant_override("margin_right", MARGEN_LATERAL)
	margen.add_theme_constant_override("margin_top", MARGEN_VERTICAL)
	margen.add_theme_constant_override("margin_bottom", MARGEN_VERTICAL)
	scroll.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 14)
	margen.add_child(vbox)

	# El texto del título lo pone _aplicar_textos_estaticos().
	titulo_label = _crear_label("", 22, COLOR_DORADO, true)
	vbox.add_child(titulo_label)

	overall_label = _crear_label("", 14, COLOR_BLANCO, false)
	overall_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(overall_label)

	aviso_label = _crear_label("", 13, COLOR_DORADO, false)
	aviso_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	aviso_label.visible       = false
	vbox.add_child(aviso_label)

	jugadores_container = VBoxContainer.new()
	jugadores_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jugadores_container.add_theme_constant_override("separation", 10)
	vbox.add_child(jugadores_container)

	# Cooldown de venta medido en horas: no hace falta refrescar cada
	# segundo (como el countdown de vídeos, que sí es en minutos). Cada
	# 30s es de sobra para que el texto "Xh Xm" se sienta al día.
	timer_vender = Timer.new()
	timer_vender.wait_time = 30.0
	timer_vender.autostart = true
	timer_vender.timeout.connect(_actualizar_botones_vender)
	add_child(timer_vender)

	GameManager.plantilla_actualizada.connect(_construir_lista)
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
	for child in jugadores_container.get_children():
		child.queue_free()
	botones_entrenar.clear()
	botones_vender.clear()

	if GameManager.plantilla.is_empty():
		var contenedor_vacio := VBoxContainer.new()
		contenedor_vacio.alignment             = BoxContainer.ALIGNMENT_CENTER
		contenedor_vacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor_vacio.add_theme_constant_override("separation", 12)

		if ResourceLoader.exists(RUTA_ICONO_GENERICO):
			var icon := TextureRect.new()
			icon.texture               = load(RUTA_ICONO_GENERICO)
			icon.custom_minimum_size   = Vector2(64, 64)
			icon.stretch_mode          = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.expand_mode           = TextureRect.EXPAND_IGNORE_SIZE
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			contenedor_vacio.add_child(icon)

		var lbl := _crear_label(tr("PLANTILLA_VACIA_TITULO"), 16, Color(1, 1, 1, 0.7), false)
		lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor_vacio.add_child(lbl)

		var sub_lbl := _crear_label(tr("PLANTILLA_VACIA_SUBTITULO"), 13, Color(1, 1, 1, 0.5), false)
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
	var panel := PanelContainer.new()
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 10)
	margen.add_theme_constant_override("margin_right", 10)
	margen.add_theme_constant_override("margin_top", 8)
	margen.add_theme_constant_override("margin_bottom", 8)
	margen.add_child(tarjeta)
	panel.add_child(margen)
	return panel


# El identificador de rareza ("Normal"/"Destacado"/"Estrella") es el valor
# guardado en el save: aquí solo se usa para elegir color. El nombre que se
# MUESTRA sale de GameManager.nombre_rareza(), que lo traduce al pintar.
func _color_rareza(rareza: String) -> Color:
	match rareza:
		"Estrella":  return COLOR_RAREZA_ESTRELLA
		"Destacado": return COLOR_RAREZA_DESTACADO
		_:           return COLOR_RAREZA_NORMAL


func _crear_tarjeta_jugador(jugador: Dictionary, indice: int) -> HBoxContainer:
	var tarjeta := HBoxContainer.new()
	tarjeta.add_theme_constant_override("separation", 10)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var rareza: String = jugador.get("rareza", "Normal")
	var color: Color   = _color_rareza(rareza)

	# Icono genérico + color de rareza (ver nota de diseño arriba)
	var icon := TextureRect.new()
	if ResourceLoader.exists(RUTA_ICONO_GENERICO):
		icon.texture = load(RUTA_ICONO_GENERICO)
	icon.modulate             = color
	icon.custom_minimum_size  = Vector2(40, 40)
	icon.stretch_mode         = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode          = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical  = Control.SIZE_SHRINK_CENTER
	tarjeta.add_child(icon)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var fila_nombre := HBoxContainer.new()
	fila_nombre.add_theme_constant_override("separation", 6)

	var nombre_lbl := Label.new()
	nombre_lbl.text                  = jugador["nombre"]
	nombre_lbl.clip_text             = true
	nombre_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nombre_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_nombre.add_child(nombre_lbl)

	var rareza_lbl := Label.new()
	rareza_lbl.text = GameManager.nombre_rareza(rareza)
	rareza_lbl.add_theme_font_size_override("font_size", 11)
	rareza_lbl.add_theme_color_override("font_color", color)
	fila_nombre.add_child(rareza_lbl)

	vbox.add_child(fila_nombre)

	var overall_lbl := Label.new()
	overall_lbl.text = "OVR %d" % int(jugador["overall"])
	overall_lbl.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
	overall_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(overall_lbl)

	var nivel_ent: int = jugador.get("nivel_entrenamiento", 0)
	var bono_ovr: float = GameManager.bono_entrenamiento_jugador(jugador)
	var bono_texto: String = "%.1f" % bono_ovr
	var entrenamiento_lbl := Label.new()
	entrenamiento_lbl.add_theme_font_size_override("font_size", 12)
	entrenamiento_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	if nivel_ent >= GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		entrenamiento_lbl.text = tr("PLANTILLA_ENTRENAMIENTO_MAX").format({"bono": bono_texto})
	else:
		entrenamiento_lbl.text = tr("PLANTILLA_ENTRENAMIENTO_NIVEL").format({
			"n":    nivel_ent,
			"max":  GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR,
			"bono": bono_texto
		})
	vbox.add_child(entrenamiento_lbl)

	tarjeta.add_child(vbox)

	# ── Botón Entrenar ───────────────────────────────────────────────────
	var btn_entrenar := Button.new()
	btn_entrenar.custom_minimum_size = Vector2(100, 40)
	if nivel_ent >= GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
		# Clave compartida con EstadioTab ("NV. MÁX"), por eso lleva prefijo
		# COMUN_ y no se duplica el texto.
		btn_entrenar.text     = tr("COMUN_BOTON_NIVEL_MAXIMO")
		btn_entrenar.disabled = true
	else:
		var coste: int = GameManager.coste_entrenamiento_jugador(indice)
		# El salto de línea va en código, no dentro de la celda del CSV.
		btn_entrenar.text     = tr("PLANTILLA_BOTON_ENTRENAR") + "\n💵 " + Utilidades.formatear_numero(coste)
		btn_entrenar.disabled = GameManager.fichas < coste
		btn_entrenar.pressed.connect(_on_entrenar_pressed.bind(indice))
		botones_entrenar.append({"boton": btn_entrenar, "indice": indice})
	tarjeta.add_child(btn_entrenar)

	# ── Botón Vender ─────────────────────────────────────────────────────
	# Bloque "Fichajes — cooldown de venta" (post-v0.8.0): no se puede
	# vender hasta 12h después de fichar (COOLDOWN_VENTA_JUGADOR_SEGUNDOS),
	# para que fichar-vender-repetir deje de ser un grind gratis del
	# hito de fichajes. Mientras dura, el botón queda deshabilitado y
	# muestra cuánto falta, en vez de no hacer nada al pulsarlo.
	var btn_vender := Button.new()
	btn_vender.custom_minimum_size = Vector2(80, 40)
	_actualizar_texto_boton_vender(btn_vender, indice)
	btn_vender.pressed.connect(_confirmar_venta.bind(indice))
	tarjeta.add_child(btn_vender)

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
	for item in botones_entrenar:
		var indice: int = item["indice"]
		if indice < 0 or indice >= GameManager.plantilla.size():
			continue
		var jugador: Dictionary = GameManager.plantilla[indice]
		if jugador.get("nivel_entrenamiento", 0) >= GameManager.NIVEL_MAXIMO_ENTRENAMIENTO_JUGADOR:
			continue
		var coste: int = GameManager.coste_entrenamiento_jugador(indice)
		item["boton"].disabled = GameManager.fichas < coste


# Texto/estado del botón Vender según el cooldown de 12h. Se reutiliza
# tanto al crear la tarjeta como al refrescar por el timer periódico.
# El "(11h 32m)" no se traduce: h y m valen igual en los tres idiomas.
func _actualizar_texto_boton_vender(boton: Button, indice: int) -> void:
	if GameManager.puede_vender_jugador(indice):
		boton.text     = tr("PLANTILLA_BOTON_VENDER")
		boton.disabled = false
	else:
		var segundos: int = GameManager.segundos_para_poder_vender(indice)
		boton.text     = tr("PLANTILLA_BOTON_VENDER") + "\n(" + Utilidades.formatear_hm(segundos) + ")"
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
