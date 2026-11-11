# scripts/ClubTab.gd
extends PanelContainer

# ─────────────────────────────────────────
#  ESTILO (mismos colores/fuentes que el resto del juego)
# ─────────────────────────────────────────
# Los colores, fuentes y tamaños viven ahora en Ui.gd (compartidos con el
# resto de pestañas). Se dejan estos alias para no tocar todo el archivo.
const COLOR_VERDE         := Ui.COLOR_VERDE
const COLOR_VERDE_OSCURO  := Ui.COLOR_VERDE_OSCURO
const COLOR_BLANCO        := Ui.COLOR_BLANCO
const COLOR_DORADO        := Ui.COLOR_DORADO

# Ancho máximo (px) del icono de token dentro de los botones.
const TAMANO_ICONO_BOTON: int = Ui.ICONO_TOKEN_PEQUENO

# Referencias a nodos que necesitamos actualizar después de construir la UI
var nombre_label: Label
var btn_cambiar_nombre: Button

var racha_login_label: Label

var video_progreso_label: Label
var video_especial_label: Label
var btn_ver_video: Button
var timer_video: Timer
var boost_info_label: Label
var btn_boost: Button
var timer_boost: Timer
var _dialogo_boost: ConfirmationDialog = null

var banner_reclamar: Label
var logros_container: VBoxContainer

# La lista de logros (~50 filas, ~350 nodos) es lo más caro de esta pestaña.
# Solo se reconstruye cuando la pestaña se ve; si algo cambia mientras está
# oculta, se anota aquí y se hace al volver a mostrarla. Además, varias
# señales en el mismo frame se juntan en una sola reconstrucción.
var _logros_pendientes: bool = false
var _logros_diferido: bool = false

var legado_nivel_label: Label
var legado_stats_label: Label
var btn_prestigiar: Button


func _ready() -> void:
	_construir_ui()
	visibility_changed.connect(_on_visibilidad_cambiada)

	# Señales de GameManager que hacen que la pantalla se actualice sola.
	# Se conectan UNA sola vez aquí (no dentro de _construir_ui()), porque
	# _construir_ui() se vuelve a llamar en cada cambio de idioma y las
	# conexiones se duplicarían.
	GameManager.club_nombre_actualizado.connect(_on_club_nombre_actualizado)
	GameManager.racha_login_actualizada.connect(_on_racha_login_actualizada)
	GameManager.video_visto.connect(_on_video_visto)
	GameManager.boost_actualizado.connect(_actualizar_estado_boost)
	GameManager.tokens_actualizados.connect(func(_t): _actualizar_estado_boost())
	GameManager.logro_disponible.connect(_on_logro_disponible)
	GameManager.logro_alcanzado.connect(_on_logro_alcanzado)
	GameManager.estadio_mejorado.connect(_on_cambio_generico)
	GameManager.partido_jugado.connect(_on_cambio_generico_dict)
	GameManager.temporada_finalizada.connect(_on_cambio_generico_temporada)
	GameManager.mercado_actualizado.connect(_refrescar_logros)
	GameManager.mercado_premium_actualizado.connect(_refrescar_logros)
	GameManager.prestigio_realizado.connect(_on_prestigio_realizado)
	# LOCALIZACIÓN — esta pestaña tiene ~15 textos estáticos repartidos en
	# 6 funciones _construir_*(), así que en vez de guardar una referencia a
	# cada uno y repintarlos a mano, se reconstruye entera (mismo enfoque que
	# EstadioTab).
	GameManager.idioma_cambiado.connect(func(_i): _construir_ui())


# Construye (o reconstruye) toda la pestaña desde cero. Se llama en _ready()
# y cada vez que cambia el idioma.
func _construir_ui() -> void:
	# Limpiamos cualquier hijo anterior (la escena original, o la UI de la
	# construcción previa, timer del vídeo incluido).
	for hijo in get_children():
		hijo.queue_free()

	# ScrollContainer > margen > VBox (patrón compartido: ver Ui.gd).
	var vbox: VBoxContainer = Ui.crear_pantalla_scroll(self, 16)

	# La antigua sección "Personalización del estadio" (nombre, bandera y
	# césped) se ha retirado de esta pestaña: no se usaba. Los datos y las
	# funciones siguen en GameManager por si algún día se recupera.
	_construir_cabecera(vbox)
	_construir_separador(vbox)
	_construir_boton_ficha(vbox)
	_construir_separador(vbox)
	_construir_racha_login(vbox)
	_construir_separador(vbox)
	_construir_seccion_video(vbox)
	_construir_seccion_boost(vbox)
	_construir_separador(vbox)
	_construir_legado_club(vbox)
	_construir_separador(vbox)

	var titulo_logros := _crear_label(tr("CLUB_LOGROS_TITULO"), Ui.FUENTE_TITULO, COLOR_DORADO, true)
	vbox.add_child(titulo_logros)

	banner_reclamar = _crear_label("", Ui.FUENTE_PEQUENA, COLOR_DORADO, false)
	banner_reclamar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(banner_reclamar)

	logros_container = VBoxContainer.new()
	logros_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logros_container.add_theme_constant_override("separation", 14)
	vbox.add_child(logros_container)
	_refrescar_logros()


func _construir_separador(parent: VBoxContainer) -> void:
	var linea := ColorRect.new()
	linea.color = COLOR_VERDE_OSCURO
	linea.custom_minimum_size = Vector2(0, 2)
	parent.add_child(linea)


# ─────────────────────────────────────────
#  CABECERA: nombre + botones
# ─────────────────────────────────────────
func _construir_cabecera(parent: VBoxContainer) -> void:
	var contenedor := VBoxContainer.new()
	contenedor.alignment = BoxContainer.ALIGNMENT_CENTER
	contenedor.add_theme_constant_override("separation", 8)
	parent.add_child(contenedor)

	# nombre_club_mostrado() devuelve el nombre que puso el jugador, o el
	# "Tu Club" traducido si todavía no lo ha cambiado nunca.
	nombre_label = _crear_label(GameManager.nombre_club_mostrado(), Ui.FUENTE_TITULO_GRANDE, COLOR_BLANCO, true)
	nombre_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenedor.add_child(nombre_label)

	var fila_botones := HBoxContainer.new()
	fila_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_botones.add_theme_constant_override("separation", 10)
	contenedor.add_child(fila_botones)

	btn_cambiar_nombre = Button.new()
	btn_cambiar_nombre.pressed.connect(_abrir_dialogo_nombre)
	fila_botones.add_child(btn_cambiar_nombre)

	_actualizar_textos_botones()


func _actualizar_textos_botones() -> void:
	if GameManager.nombre_cambiado_gratis:
		btn_cambiar_nombre.text = tr("CLUB_BOTON_CAMBIAR_NOMBRE_PAGO").format({"n": GameManager.COSTE_TOKEN_CAMBIO_NOMBRE})
		_marcar_boton_con_token(btn_cambiar_nombre)
	else:
		btn_cambiar_nombre.text = tr("CLUB_BOTON_CAMBIAR_NOMBRE_GRATIS")


# Los Button no admiten texturas incrustadas en medio del texto, así que
# el token se muestra como icono a la izquierda del botón (boton.icon),
# igual que un botón normal con icono. Sustituye al emoji 🪙 que llevaba
# el texto antes.
func _marcar_boton_con_token(boton: Button) -> void:
	if ResourceLoader.exists(Ui.RUTA_TOKEN):
		boton.icon = load(Ui.RUTA_TOKEN)
		boton.expand_icon = false
		# Limita el ancho del icono (el alto se ajusta solo al mantener la
		# proporción). Sin esto sale a su tamaño original, demasiado grande.
		boton.add_theme_constant_override("icon_max_width", TAMANO_ICONO_BOTON)


func _abrir_dialogo_nombre() -> void:
	var dialogo := ConfirmationDialog.new()
	dialogo.title = tr("CLUB_DIALOGO_NOMBRE_TITULO")

	var line_edit := LineEdit.new()
	line_edit.text = GameManager.nombre_club_mostrado()
	line_edit.max_length = 24
	line_edit.custom_minimum_size = Vector2(300, 0)
	dialogo.add_child(line_edit)

	dialogo.get_ok_button().text = tr("COMUN_GUARDAR")
	dialogo.confirmed.connect(func():
		GameManager.cambiar_nombre_club(line_edit.text)
	)
	add_child(dialogo)
	dialogo.popup_centered()
	line_edit.grab_focus()


func _on_club_nombre_actualizado(_nuevo_nombre: String) -> void:
	nombre_label.text = GameManager.nombre_club_mostrado()
	_actualizar_textos_botones()


# ─────────────────────────────────────────
#  RACHA DE LOGIN
# ─────────────────────────────────────────
func _construir_racha_login(parent: VBoxContainer) -> void:
	racha_login_label = _crear_label("", Ui.FUENTE_CUERPO, COLOR_BLANCO, false)
	racha_login_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	racha_login_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(racha_login_label)
	_actualizar_racha_login_label()

func _actualizar_racha_login_label() -> void:
	racha_login_label.text = tr("CLUB_RACHA_LOGIN").format({
		"actual": GameManager.racha_login_actual,
		"maxima": GameManager.racha_login_maxima,
		"unidad_actual": _unidad_dias(GameManager.racha_login_actual),
		"unidad_maxima": _unidad_dias(GameManager.racha_login_maxima)
	})

# 1 -> "día/day/dia"; cualquier otro número -> "días/days/dias".
func _unidad_dias(n: int) -> String:
	return tr("CLUB_UNIDAD_DIA") if n == 1 else tr("CLUB_UNIDAD_DIAS")
func _on_racha_login_actualizada(_actual: int, _maxima: int) -> void:
	_actualizar_racha_login_label()
	_refrescar_logros()

# ─────────────────────────────────────────
#  VÍDEO RECOMPENSADO
# ─────────────────────────────────────────
func _construir_seccion_video(parent: VBoxContainer) -> void:
	video_progreso_label = _crear_label("", Ui.FUENTE_CUERPO, COLOR_BLANCO, false)
	video_progreso_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(video_progreso_label)

	video_especial_label = _crear_label("", Ui.FUENTE_PEQUENA, COLOR_DORADO, false)
	video_especial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	video_especial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(video_especial_label)

	btn_ver_video = Button.new()
	btn_ver_video.pressed.connect(_on_pulsar_ver_video)
	parent.add_child(btn_ver_video)

	# El Timer cuelga de esta pestaña (add_child(self)), así que
	# _construir_ui() lo destruye junto al resto y crea uno nuevo.
	timer_video = Timer.new()
	timer_video.wait_time = 1.0
	timer_video.autostart = true
	timer_video.timeout.connect(_actualizar_estado_video)
	add_child(timer_video)

	_actualizar_video_progreso_label()
	_actualizar_estado_video()


# Bloque "Lotes de fichas" — ya no muestra el histórico de por vida
# (videos_vistos_total se eliminó: no tiene ningún hito ni logro que lo
# consulte), solo el contador diario, que es el único dato relevante
# para el jugador ahora mismo.
func _actualizar_video_progreso_label() -> void:
	video_progreso_label.text = tr("CLUB_VIDEOS_HOY").format({
		"n":   GameManager.videos_vistos_hoy,
		"max": GameManager.VIDEOS_MAXIMOS_DIA
	})
	# Progreso hacia el vídeo especial del ciclo.
	# "mult" = cuántas veces más da el especial que un vídeo normal (45/15 = 3).
	var mult: int = roundi(GameManager.VIDEO_ESPECIAL_RECOMPENSA_MINUTOS / GameManager.VIDEO_RECOMPENSA_MINUTOS)
	if GameManager.es_siguiente_video_especial():
		video_especial_label.text = tr("CLUB_VIDEO_ESPECIAL_PROXIMO").format({"mult": mult})
	else:
		video_especial_label.text = tr("CLUB_VIDEO_ESPECIAL_PROGRESO").format({
			"n":    GameManager.videos_ciclo_especial,
			"max":  GameManager.VIDEOS_POR_CICLO_ESPECIAL,
			"mult": mult
		})


# Bloque "Lotes de fichas" — al llegar al tope diario, en vez de un
# bloqueo mudo ("Máximo diario alcanzado") se informa cuánto falta para
# el reset de medianoche, usando segundos_para_reset_diario().
# Los formatos de tiempo ("2h 05m", "03:24") no se traducen: valen igual
# en los tres idiomas. Se traduce la frase que los rodea.
func _actualizar_estado_video() -> void:
	if GameManager.puede_ver_video():
		btn_ver_video.disabled = false
		var clave_boton: String = "CLUB_BOTON_VER_VIDEO_ESPECIAL" if GameManager.es_siguiente_video_especial() else "CLUB_BOTON_VER_VIDEO"
		btn_ver_video.text = tr(clave_boton).format({"min": int(GameManager.minutos_proximo_video())})
	else:
		btn_ver_video.disabled = true
		if GameManager.videos_vistos_hoy >= GameManager.VIDEOS_MAXIMOS_DIA:
			var segundos: int = GameManager.segundos_para_reset_diario()
			var tiempo: String = Utilidades.formatear_hm(segundos)
			btn_ver_video.text = tr("CLUB_VIDEO_VUELVE_EN").format({"tiempo": tiempo})
		else:
			var segundos: int = GameManager.segundos_para_siguiente_video()
			var tiempo: String = Utilidades.formatear_ms(segundos)
			btn_ver_video.text = tr("CLUB_VIDEO_DISPONIBLE_EN").format({"tiempo": tiempo})


func _on_pulsar_ver_video() -> void:
	# NOTA: hasta que integremos AdMob en la Fase 5, esto simula que el
	# vídeo se ha visto entero y da la recompensa directamente.
	GameManager.ver_video_recompensado()


func _on_video_visto(_fichas_ganadas: float) -> void:
	_actualizar_video_progreso_label()
	_actualizar_estado_video()


# ─────────────────────────────────────────
#  BOOST ×2 DE PRODUCCIÓN (Fase 5)
# ─────────────────────────────────────────
func _construir_seccion_boost(parent: VBoxContainer) -> void:
	boost_info_label = _crear_label(tr("CLUB_BOOST_INFO"), Ui.FUENTE_PEQUENA, Ui.COLOR_TEXTO_SUAVE, false)
	boost_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boost_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(boost_info_label)

	btn_boost = Button.new()
	btn_boost.pressed.connect(_on_pulsar_boost)
	parent.add_child(btn_boost)

	timer_boost = Timer.new()
	timer_boost.wait_time = 1.0
	timer_boost.autostart = true
	timer_boost.timeout.connect(_actualizar_estado_boost)
	add_child(timer_boost)

	_actualizar_estado_boost()


func _actualizar_estado_boost() -> void:
	if not is_instance_valid(btn_boost):
		return
	if GameManager.boost_activo():
		var s: int = GameManager.boost_segundos_restantes
		btn_boost.disabled = true
		btn_boost.icon = null
		btn_boost.text = tr("CLUB_BOOST_ACTIVO").format({"tiempo": Utilidades.formatear_ms(s)})
	else:
		btn_boost.text = tr("CLUB_BOOST_BOTON").format({"n": GameManager.BOOST_COSTE_TOKENS})
		btn_boost.disabled = GameManager.tokens < GameManager.BOOST_COSTE_TOKENS
		_marcar_boton_con_token(btn_boost)


# Antes de gastar los tokens se pide confirmación (si no, el botón compraba
# al instante y sin ningún aviso). El texto se compone al pulsar, con claves
# cortas unidas por saltos de línea (mismo criterio que el popup de prestigio).
func _on_pulsar_boost() -> void:
	if is_instance_valid(_dialogo_boost) or GameManager.boost_activo():
		return
	var dialogo := ConfirmationDialog.new()
	dialogo.dialog_text = "%s\n\n%s\n\n%s" % [
		tr("CLUB_BOOST_CONFIRMAR_1").format({"n": GameManager.BOOST_COSTE_TOKENS}),
		tr("CLUB_BOOST_CONFIRMAR_2").format({"resto": GameManager.tokens - GameManager.BOOST_COSTE_TOKENS}),
		tr("CLUB_BOOST_CONFIRMAR_3"),
	]
	Ui.preparar_dialogo_texto(dialogo, get_viewport().get_visible_rect().size.x)
	dialogo.confirmed.connect(func():
		_dialogo_boost = null
		dialogo.queue_free()
		GameManager.comprar_boost()
		_actualizar_estado_boost())
	dialogo.canceled.connect(func():
		_dialogo_boost = null
		dialogo.queue_free())
	_dialogo_boost = dialogo
	add_child(dialogo)
	dialogo.popup_centered()


# ─────────────────────────────────────────
#  LEGADO DEL CLUB (Prestigio — Bloque 2)
# ─────────────────────────────────────────
func _construir_legado_club(parent: VBoxContainer) -> void:
	var titulo := _crear_label(tr("CLUB_LEGADO_TITULO"), Ui.FUENTE_TITULO, COLOR_DORADO, true)
	parent.add_child(titulo)

	legado_nivel_label = _crear_label("", Ui.FUENTE_CUERPO, COLOR_BLANCO, false)
	legado_nivel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(legado_nivel_label)

	# NOTA: aquí antes había una línea con trofeos/ascensos/temporada,
	# pero es pura redundancia con la pestaña Historial (que ya lo
	# muestra con más detalle: descensos, mejor división, racha máxima...).
	# Se sustituye por un puntero corto en vez de mantener el mismo dato
	# en dos sitios que se puedan desincronizar entre sí.
	legado_stats_label = _crear_label(tr("CLUB_LEGADO_PUNTERO_HISTORIAL"), Ui.FUENTE_PEQUENA, Ui.COLOR_TEXTO_SUAVE, false)
	legado_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	parent.add_child(legado_stats_label)

	btn_prestigiar = Button.new()
	btn_prestigiar.pressed.connect(_abrir_dialogo_prestigio)
	parent.add_child(btn_prestigiar)

	_actualizar_legado_club()


func _actualizar_legado_club() -> void:
	var porcentaje_bonus: int = int(GameManager.nivel_prestigio * GameManager.PRESTIGIO_BONUS_PRODUCCION_POR_NIVEL * 100)
	legado_nivel_label.text = tr("CLUB_LEGADO_NIVEL").format({
		"n":   GameManager.nivel_prestigio,
		"pct": porcentaje_bonus
	})

	if GameManager.puede_prestigiar():
		btn_prestigiar.disabled = false
		btn_prestigiar.text = tr("CLUB_BOTON_PRESTIGIAR")
	else:
		btn_prestigiar.disabled = true
		# La división final se nombra con nombre_division_por_nivel(): en
		# español sale "Primera División · I" y en inglés/portugués "Tier 1".
		btn_prestigiar.text = tr("CLUB_BOTON_PRESTIGIAR_BLOQUEADO").format({
			"division": GameManager.nombre_division_por_nivel(GameManager.NIVEL_DIVISION_MAXIMO)
		})


# El diálogo es modal (no se puede cambiar de idioma con él abierto), así
# que su texto se compone aquí, al pulsar, con 4 claves cortas unidas por
# saltos de línea en vez de una sola clave con "\n" dentro de la celda.
func _abrir_dialogo_prestigio() -> void:
	var porcentaje: int = int(GameManager.PRESTIGIO_BONUS_PRODUCCION_POR_NIVEL * 100)

	var dialogo := ConfirmationDialog.new()
	dialogo.title = tr("CLUB_PRESTIGIO_TITULO")
	dialogo.dialog_text = "%s\n\n%s\n\n%s\n\n%s" % [
		tr("CLUB_PRESTIGIO_REINICIA"),
		tr("CLUB_PRESTIGIO_MANTIENE"),
		tr("CLUB_PRESTIGIO_GANAS").format({"pct": porcentaje, "tokens": GameManager.TOKENS_POR_PRESTIGIO}),
		tr("CLUB_PRESTIGIO_IRREVERSIBLE")
	]
	dialogo.get_ok_button().text = tr("CLUB_PRESTIGIO_OK")
	# Texto en líneas y ancho según la pantalla: sin esto el popup se ensanchaba
	# más que el móvil y el botón de confirmar quedaba fuera de pantalla.
	Ui.preparar_dialogo_texto(dialogo, get_viewport().get_visible_rect().size.x)
	dialogo.confirmed.connect(func():
		GameManager.prestigiar()
	)
	add_child(dialogo)
	dialogo.popup_centered()


func _on_prestigio_realizado(_nuevo_nivel: int) -> void:
	_actualizar_legado_club()
	_refrescar_logros()


# ─────────────────────────────────────────
#  LOGROS
# ─────────────────────────────────────────
func _actualizar_banner_reclamar() -> void:
	var pendientes: int = GameManager.contar_logros_disponibles()
	if pendientes <= 0:
		banner_reclamar.text = ""
	elif pendientes == 1:
		banner_reclamar.text = tr("CLUB_BANNER_UNA")
	else:
		banner_reclamar.text = tr("CLUB_BANNER_VARIAS").format({"n": pendientes})


func _refrescar_logros() -> void:
	# El aviso de "logros por reclamar" es barato: se actualiza siempre.
	_actualizar_banner_reclamar()
	if not is_visible_in_tree():
		_logros_pendientes = true
		return
	_logros_pendientes = false
	if _logros_diferido:
		return
	_logros_diferido = true
	_reconstruir_logros.call_deferred()


func _on_visibilidad_cambiada() -> void:
	if is_visible_in_tree() and _logros_pendientes:
		_refrescar_logros()


func _reconstruir_logros() -> void:
	_logros_diferido = false
	if not is_instance_valid(logros_container):
		return

	for hijo in logros_container.get_children():
		logros_container.remove_child(hijo)
		hijo.queue_free()

	# "categoria" tiene que coincidir con las claves que entiende
	# GameManager._obtener_tablas_categoria(), porque es lo que le
	# pasamos a reclamar_logro() cuando se pulsa el botón. Esa clave es un
	# identificador: NO se traduce. Lo que se muestra (titulo, unidad y el
	# nombre del grupo) sí se traduce, al construir este array.
	#
	# Bloque Logros revisado: se retiran "Fichas históricas" y "Vídeos
	# vistos" (dependían de contadores puramente pasivos/publicitarios,
	# sin decisión real del jugador). "Estadio" y "Edificios al tope a la
	# vez" se fusionan en una sola categoría ("Progreso de Estadio"). Se
	# añade "Ojeador de Estrellas" en Plantilla.
	var categorias: Array = [
		{"nombre": tr("CLUB_LOGRO_CAT_CLUB"), "subs": [
			{"titulo": tr("CLUB_LOGRO_ASCENSOS"), "categoria": "ascensos", "hitos": GameManager.HITOS_ASCENSOS,
			 "disponibles": GameManager.hitos_ascensos_disponibles, "reclamados": GameManager.hitos_ascensos_reclamados,
			 "actual": GameManager.ascensos_totales, "unidad": tr("CLUB_UNIDAD_ASCENSOS")},
			{"titulo": tr("CLUB_LOGRO_TROFEOS"), "categoria": "trofeos", "hitos": GameManager.HITOS_TROFEOS,
			 "disponibles": GameManager.hitos_trofeos_disponibles, "reclamados": GameManager.hitos_trofeos_reclamados,
			 "actual": GameManager.trofeos, "unidad": tr("CLUB_UNIDAD_TROFEOS")},
			{"titulo": tr("CLUB_LOGRO_COPA_TROFEOS"), "categoria": "copa_trofeos", "hitos": GameManager.HITOS_COPA_TROFEOS,
			 "disponibles": GameManager.hitos_copa_trofeos_disponibles, "reclamados": GameManager.hitos_copa_trofeos_reclamados,
			 "actual": GameManager.copa_trofeos_totales, "unidad": tr("CLUB_UNIDAD_COPAS")},
			{"titulo": tr("CLUB_LOGRO_PRESTIGIO"), "categoria": "prestigio", "hitos": GameManager.HITOS_PRESTIGIO,
			 "disponibles": GameManager.hitos_prestigio_disponibles, "reclamados": GameManager.hitos_prestigio_reclamados,
			 "actual": GameManager.nivel_prestigio, "unidad": tr("CLUB_UNIDAD_PRESTIGIOS")}
		]},
		{"nombre": tr("CLUB_LOGRO_CAT_PLANTILLA"), "subs": [
			{"titulo": tr("CLUB_LOGRO_FICHAJES"), "categoria": "fichajes", "hitos": GameManager.HITOS_FICHAJES,
			 "disponibles": GameManager.hitos_fichajes_disponibles, "reclamados": GameManager.hitos_fichajes_reclamados,
			 "actual": GameManager.jugadores_fichados_total, "unidad": tr("CLUB_UNIDAD_JUGADORES")},
			{"titulo": tr("CLUB_LOGRO_OJEADOR"), "categoria": "ojeador_estrellas", "hitos": GameManager.HITOS_OJEADOR_ESTRELLAS,
			 "disponibles": GameManager.hitos_ojeador_estrellas_disponibles, "reclamados": GameManager.hitos_ojeador_estrellas_reclamados,
			 "actual": GameManager.jugadores_estrella_fichados_total, "unidad": tr("CLUB_UNIDAD_ESTRELLAS")}
		]},
		{"nombre": tr("CLUB_LOGRO_CAT_COMPETICION"), "subs": [
			{"titulo": tr("CLUB_LOGRO_PARTIDOS"), "categoria": "partidos", "hitos": GameManager.HITOS_PARTIDOS,
			 "disponibles": GameManager.hitos_partidos_disponibles, "reclamados": GameManager.hitos_partidos_reclamados,
			 "actual": GameManager.partidos_totales, "unidad": tr("CLUB_UNIDAD_PARTIDOS")},
			{"titulo": tr("CLUB_LOGRO_RACHA"), "categoria": "racha", "hitos": GameManager.HITOS_RACHA_VICTORIAS,
			 "disponibles": GameManager.hitos_racha_disponibles, "reclamados": GameManager.hitos_racha_reclamados,
			 "actual": GameManager.racha_maxima, "unidad": tr("CLUB_UNIDAD_VICTORIAS_SEGUIDAS")},
			{"titulo": tr("CLUB_LOGRO_RACHA_COPA"), "categoria": "racha_copa", "hitos": GameManager.HITOS_RACHA_COPA,
			 "disponibles": GameManager.hitos_racha_copa_disponibles, "reclamados": GameManager.hitos_racha_copa_reclamados,
			 "actual": GameManager.copa_racha_finales_maxima, "unidad": tr("CLUB_UNIDAD_FINALES_SEGUIDAS")}
		]},
		{"nombre": tr("CLUB_LOGRO_CAT_FIDELIDAD"), "subs": [
			{"titulo": tr("CLUB_LOGRO_LOGIN"), "categoria": "login", "hitos": GameManager.HITOS_LOGIN,
			 "disponibles": GameManager.hitos_login_disponibles, "reclamados": GameManager.hitos_login_reclamados,
			 "actual": GameManager.racha_login_maxima, "unidad": tr("CLUB_UNIDAD_DIAS")}
		]},
		{"nombre": tr("CLUB_LOGRO_CAT_ESTADIO"), "subs": [
			{"titulo": tr("CLUB_LOGRO_ESTADIO"), "categoria": "estadio_progreso", "hitos": GameManager.HITOS_ESTADIO_PROGRESO,
			 "disponibles": GameManager.hitos_estadio_progreso_disponibles, "reclamados": GameManager.hitos_estadio_progreso_reclamados,
			 "actual": GameManager._suma_niveles_estadio(), "unidad": tr("CLUB_UNIDAD_NIVELES")}
		]}
	]

	for categoria_grupo in categorias:
		var titulo_cat := _crear_label(categoria_grupo["nombre"], Ui.FUENTE_SUBTITULO, COLOR_DORADO, true)
		logros_container.add_child(titulo_cat)

		for sub in categoria_grupo["subs"]:
			var titulo_sub := _crear_label(sub["titulo"], Ui.FUENTE_CUERPO, COLOR_BLANCO, false)
			logros_container.add_child(titulo_sub)

			for i in sub["hitos"].size():
				var fila := _crear_fila_logro(
					sub["categoria"], i, sub["hitos"][i], sub["actual"],
					sub["disponibles"][i], sub["reclamados"][i], sub["unidad"]
				)
				logros_container.add_child(fila)


func _crear_fila_logro(categoria: String, indice: int, hito: Dictionary, actual: int, disponible: bool, reclamado: bool, unidad: String) -> Control:
	# Dos líneas (antes todo iba en una y la fila "0/300 ascensos", con premio
	# doble, desplazaba la barra):
	#   [ 3/10 ascensos ........ +5K 💵 +2 🪙  [Reclamar] ]
	#   [ ████████░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ ]
	var fila := VBoxContainer.new()
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_theme_constant_override("separation", 6)

	var linea := HBoxContainer.new()
	linea.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linea.add_theme_constant_override("separation", 10)
	fila.add_child(linea)

	# "3/10 ascensos": números + unidad ya traducida (la unidad llega
	# traducida desde _reconstruir_logros()).
	var texto_progreso := "%d/%d %s" % [min(actual, hito["cantidad"]), hito["cantidad"], unidad]
	var label_progreso := _crear_label(texto_progreso, Ui.FUENTE_PEQUENA, COLOR_BLANCO, false)
	label_progreso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_progreso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label_progreso.clip_text = true
	label_progreso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	linea.add_child(label_progreso)

	var premio_hbox := HBoxContainer.new()
	premio_hbox.add_theme_constant_override("separation", 4)
	premio_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label_premio := _crear_label(_texto_premio(hito), Ui.FUENTE_PEQUENA, COLOR_DORADO if reclamado else COLOR_BLANCO, false)
	premio_hbox.add_child(label_premio)
	if hito.get("tokens", 0) > 0:
		premio_hbox.add_child(_crear_icono_token_logro())
	linea.add_child(premio_hbox)

	# Tres estados: bloqueado (nada), disponible (botón), reclamado (check).
	if reclamado:
		var check := _crear_label("✅", Ui.FUENTE_CUERPO, COLOR_DORADO, false)
		check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linea.add_child(check)
	elif disponible:
		var boton := Button.new()
		boton.theme_type_variation = &"BotonCompacto"
		boton.text = tr("CLUB_BOTON_RECLAMAR")
		boton.pressed.connect(func():
			GameManager.reclamar_logro(categoria, indice)
		)
		linea.add_child(boton)

	var barra := ProgressBar.new()
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.min_value = 0
	barra.max_value = hito["cantidad"]
	barra.value      = min(actual, hito["cantidad"])
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, 14)

	# Borde sutil: sin esto, el fondo de la barra (verde muy oscuro) se
	# confunde con el fondo de la pantalla, y una barra casi vacía parece
	# que "no está ahí" en vez de "le falta por rellenar".
	var fondo := Ui.crear_estilo(Color(0.02, 0.09, 0.05, 0.9), 7, Ui.COLOR_VERDE_CLARO, 1)
	var relleno := Ui.crear_estilo(COLOR_DORADO if reclamado else Ui.COLOR_VERDE_CLARO, 7)
	barra.add_theme_stylebox_override("background", fondo)
	barra.add_theme_stylebox_override("fill", relleno)
	fila.add_child(barra)

	return fila


# Textos cortos con icono, al estilo de otros juegos idle: el icono hace
# el trabajo de decir "qué es" y el número el de decir "cuánto". Sin
# frases largas, que no caben bien en una fila pequeña. No lleva palabras,
# así que no se traduce ("+5K 💵", "+2h 💵", "+30min 💵").
func _texto_premio(hito: Dictionary) -> String:
	var partes: Array = []
	if hito.get("fichas", 0.0) > 0.0:
		partes.append("+%s 💵" % Utilidades.formatear_numero(hito["fichas"]))
	if hito.get("horas", 0.0) > 0.0:
		var horas: float = hito["horas"]
		if horas < 1.0:
			partes.append("+%dmin 💵" % int(round(horas * 60.0)))
		else:
			partes.append("+%dh 💵" % int(round(horas)))
	if hito.get("tokens", 0) > 0:
		partes.append("+%d" % hito["tokens"])

	if partes.is_empty():
		return "—"
	var resultado: String = partes[0]
	for i in range(1, partes.size()):
		resultado += "  " + partes[i]
	return resultado


# Icono de token reutilizable para la fila de logros (sustituye al 🪙).
# Independiente del que ya existe en EstadioTab/MercadoTab porque cada
# escena crea sus propios nodos, no se pueden compartir instancias.
func _crear_icono_token_logro() -> TextureRect:
	return Ui.crear_icono_token(Ui.ICONO_TOKEN_PEQUENO)


func _on_logro_disponible(_categoria: String, _indice: int, _cantidad: int) -> void:
	_refrescar_logros()

func _on_logro_alcanzado(_categoria: String, _cantidad: int, _fichas: float, _tokens: int) -> void:
	_refrescar_logros()

func _on_cambio_generico(_arg1 = null, _arg2 = null) -> void:
	_refrescar_logros()

func _on_cambio_generico_dict(_resultado: Dictionary) -> void:
	_refrescar_logros()

func _on_cambio_generico_temporada(_posicion, _total, _fichas_bonus, _tokens_ganados, _resultado) -> void:
	_refrescar_logros()
	_actualizar_legado_club()


# ─────────────────────────────────────────
#  BOTÓN "+1 FICHA" (el que ya existía)
# ─────────────────────────────────────────
func _construir_boton_ficha(parent: VBoxContainer) -> void:
	var boton := Button.new()
	boton.text = tr("CLUB_BOTON_FICHA")
	boton.pressed.connect(func(): GameManager.añadir_fichas(1.0))
	parent.add_child(boton)

# ─────────────────────────────────────────
#  UTILIDAD: crear Label con estilo consistente
# ─────────────────────────────────────────
func _crear_label(texto: String, tamano: int, color: Color, usar_titulo: bool) -> Label:
	return Ui.crear_label(texto, tamano, color, usar_titulo)
