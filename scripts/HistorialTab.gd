extends Control

# ─────────────────────────────────────────
#  HISTORIAL — dos vistas: "Temporada" e "Histórico"
# ─────────────────────────────────────────
# Rediseño (Fase 5). Todo se construye por código, como el resto de pestañas.
# La escena trae el diseño antiguo (labels con %nombres): _ready() lo retira.
#
#  - Temporada: cómo quedaste en la ÚLTIMA temporada terminada (trofeo si
#    ganaste la liga, posición si no, y resultado de Copa), más una tarjeta
#    compacta con la temporada en curso. El resumen lo guarda GameManager en
#    "ultima_temporada" justo al acabar la liga.
#  - Histórico: trofeos, V/E/D totales y la tabla de marcas de por vida.
#  Se cambia de vista con dos botones (deslizar choca con el scroll táctil).
#
# La celebración al ganar la liga (confeti y trofeo) NO está aquí: vive en el
# popup de fin de temporada de LigaTab (ver Confeti.gd). Esta pestaña solo
# enseña el trofeo ya conseguido.

const RUTA_TROFEO: String = "res://assets/images/trophy.png"
const LADO_TROFEO_GRANDE: int = 96
const LADO_TROFEO_PEQUENO: int = 72

# Un trofeo "no conseguido" se dibuja como silueta apagada.
const COLOR_TROFEO_APAGADO: Color = Color(0.45, 0.5, 0.55, 0.40)
const COLOR_VICTORIA: Color = Color("#2FA85A")
const COLOR_EMPATE: Color   = Color("#E0B83A")
const COLOR_DERROTA: Color  = Color("#D4533B")

const RESULTADOS_CAMPEON: Array = ["campeon", "campeon_tope"]

enum Vista { TEMPORADA, HISTORICO }

var _vista: int = Vista.TEMPORADA

var _contenido: VBoxContainer
var _scroll: ScrollContainer
var _btn_temporada: Button
var _btn_historico: Button


func _ready() -> void:
	# Fuera el diseño antiguo de la escena (ya no se usa ninguno de sus nodos).
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()

	_construir_esqueleto()

	GameManager.partido_jugado.connect(_on_partido_jugado)
	GameManager.temporada_finalizada.connect(_on_temporada_finalizada)
	GameManager.prestigio_realizado.connect(_on_prestigio_realizado)
	GameManager.copa_partido_jugado.connect(_on_copa_partido_jugado)
	GameManager.idioma_cambiado.connect(_on_idioma_cambiado)
	visibility_changed.connect(_on_visibilidad_cambiada)

	_reconstruir()


# Por compatibilidad con quien la llamara antes.
func actualizar_ui() -> void:
	_reconstruir()


# ─────────────────────────────────────────
#  ESQUELETO: selector de vista + scroll
# ─────────────────────────────────────────
func _construir_esqueleto() -> void:
	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 0)
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Selector fuera del scroll: así sus botones nunca compiten con el arrastre.
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", Ui.MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_right", Ui.MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_top", Ui.MARGEN_PANTALLA)
	margen.add_theme_constant_override("margin_bottom", 0)
	raiz.add_child(margen)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", Ui.SEPARACION)
	margen.add_child(fila)

	var grupo := ButtonGroup.new()
	_btn_temporada = _crear_boton_vista(grupo)
	_btn_historico = _crear_boton_vista(grupo)
	_btn_temporada.pressed.connect(_cambiar_vista.bind(Vista.TEMPORADA))
	_btn_historico.pressed.connect(_cambiar_vista.bind(Vista.HISTORICO))
	fila.add_child(_btn_temporada)
	fila.add_child(_btn_historico)

	_contenido = Ui.crear_pantalla_scroll(raiz, Ui.SEPARACION)
	_scroll = _contenido.get_parent().get_parent() as ScrollContainer


func _crear_boton_vista(grupo: ButtonGroup) -> Button:
	var boton := Button.new()
	boton.toggle_mode = true
	boton.button_group = grupo
	boton.focus_mode = Control.FOCUS_NONE
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.custom_minimum_size = Vector2(0, Ui.ALTO_BOTON)
	boton.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
	var normal := Ui.crear_estilo(Color(0, 0, 0, 0.35), 12, Color(1, 1, 1, 0.12), 1, 12, 8)
	var activo := Ui.crear_estilo(Ui.COLOR_VERDE, 12, Ui.COLOR_DORADO, 2, 12, 8)
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", normal)
	boton.add_theme_stylebox_override("pressed", activo)
	boton.add_theme_stylebox_override("hover_pressed", activo)
	boton.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return boton


func _cambiar_vista(vista: int) -> void:
	_vista = vista
	_reconstruir()
	_scroll.scroll_vertical = 0


# ─────────────────────────────────────────
#  RECONSTRUCCIÓN (barata: unas decenas de nodos)
# ─────────────────────────────────────────
func _reconstruir() -> void:
	for hijo in _contenido.get_children():
		_contenido.remove_child(hijo)
		hijo.queue_free()

	_btn_temporada.text = tr("HISTORIAL_VISTA_TEMPORADA")
	_btn_historico.text = tr("HISTORIAL_VISTA_HISTORICO")
	_btn_temporada.set_pressed_no_signal(_vista == Vista.TEMPORADA)
	_btn_historico.set_pressed_no_signal(_vista == Vista.HISTORICO)

	if _vista == Vista.TEMPORADA:
		_construir_vista_temporada()
	else:
		_construir_vista_historico()


# ─────────────────────────────────────────
#  VISTA "TEMPORADA"
# ─────────────────────────────────────────
func _construir_vista_temporada() -> void:
	var resumen: Dictionary = GameManager.ultima_temporada
	var tarjeta := _nueva_tarjeta(tr("HISTORIAL_ULTIMA_TEMPORADA"))

	if resumen.is_empty():
		tarjeta.add_child(Ui.crear_label(tr("HISTORIAL_ULTIMA_VACIA"),
			Ui.FUENTE_CUERPO, Ui.COLOR_TEXTO_SUAVE, false, true))
	else:
		# El JSON devuelve los números como float: int() en todo.
		var numero: int      = int(resumen.get("temporada", 0))
		var division: int    = int(resumen.get("division", 1))
		var posicion: int    = int(resumen.get("posicion", 1))
		var total: int       = int(resumen.get("total", 1))
		var resultado: String = str(resumen.get("resultado", "permanencia"))
		var campeon: bool    = RESULTADOS_CAMPEON.has(resultado)

		var subtitulo := "%s · %s" % [
			tr("HISTORIAL_TEMPORADA_FORMATO").format({"n": numero}),
			GameManager.nombre_division_por_nivel(division)]
		tarjeta.add_child(Ui.crear_label(subtitulo, Ui.FUENTE_CUERPO, Ui.COLOR_TEXTO_SUAVE))

		# Dos pods: Liga y Copa.
		var pods := _nueva_fila_pods()
		var pie_liga: String = tr("HISTORIAL_CAMPEON") if campeon else \
			tr("HISTORIAL_POSICION").format({"n": posicion, "total": total})
		_anadir_pod(pods, tr("HISTORIAL_SUBTITULO_LIGA"), LADO_TROFEO_GRANDE,
			campeon, pie_liga, "")
		_anadir_pod_copa(pods, resumen)
		tarjeta.add_child(pods)

		var clave_resultado: String = "HISTORIAL_RESULTADO_" + resultado.to_upper()
		var texto_resultado: String = tr(clave_resultado)
		if texto_resultado != clave_resultado:
			var lbl := Ui.crear_label(texto_resultado, Ui.FUENTE_CUERPO,
				Ui.COLOR_DORADO if campeon else Ui.COLOR_TEXTO_SUAVE)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tarjeta.add_child(lbl)

		tarjeta.add_child(_crear_fila_vde(int(resumen.get("ganados", 0)),
			int(resumen.get("empatados", 0)), int(resumen.get("perdidos", 0))))
		tarjeta.add_child(_crear_fila(tr("HISTORIAL_LABEL_PUNTOS"), str(int(resumen.get("puntos", 0)))))
		tarjeta.add_child(_crear_fila(tr("HISTORIAL_LABEL_GF"), str(int(resumen.get("gf", 0)))))
		tarjeta.add_child(_crear_fila(tr("HISTORIAL_LABEL_GC"), str(int(resumen.get("gc", 0)))))

	# Temporada en curso, compacta.
	var actual := _nueva_tarjeta(tr("HISTORIAL_TITULO_TEMPORADA"))
	actual.add_child(_crear_fila(tr("HISTORIAL_LABEL_TEMPORADA"),
		"%s · %s" % [tr("HISTORIAL_TEMPORADA_FORMATO").format({"n": GameManager.temporada}),
			GameManager.get_nombre_division()]))
	actual.add_child(_crear_fila_vde(GameManager.partidos_ganados,
		GameManager.partidos_empatados, GameManager.partidos_perdidos))
	actual.add_child(_crear_fila(tr("HISTORIAL_LABEL_PUNTOS"), str(GameManager.puntos)))
	actual.add_child(_crear_fila(tr("HISTORIAL_LABEL_GF"), str(GameManager.goles_favor)))
	actual.add_child(_crear_fila(tr("HISTORIAL_LABEL_GC"), str(GameManager.goles_contra)))
	actual.add_child(_crear_fila(tr("HISTORIAL_LABEL_RACHA_IMBATIBILIDAD"), str(GameManager.racha_actual)))
	actual.add_child(_crear_fila(tr("HISTORIAL_LABEL_COPA_RONDA_ACTUAL"), _texto_copa_en_curso()))


# Pod de Copa según cómo terminó la última temporada.
func _anadir_pod_copa(pods: HBoxContainer, resumen: Dictionary) -> void:
	var estado: String = str(resumen.get("copa_estado", "no_jugada"))
	var campeona: bool = estado == "campeon"
	var pie: String
	match estado:
		"campeon":
			pie = tr("HISTORIAL_CAMPEON")
		"eliminado", "sin_decidir":
			pie = _texto_ronda_copa(resumen)
			if estado == "eliminado" and pie != "":
				pie = tr("HISTORIAL_COPA_ELIMINADO").format({"ronda": pie})
		_:
			pie = tr("HISTORIAL_COPA_NO_JUGADA")
	_anadir_pod(pods, tr("HISTORIAL_SUBTITULO_COPA"), LADO_TROFEO_GRANDE,
		campeona, pie, "")


# Nombre traducido de la ronda guardada en el resumen ("" si no es válida).
func _texto_ronda_copa(resumen: Dictionary) -> String:
	var ronda: int  = int(resumen.get("copa_ronda", 0))
	var rondas: int = int(resumen.get("copa_rondas_totales", 0))
	if rondas <= 0 or ronda < 0 or ronda >= rondas:
		return ""
	return GameManager.nombre_ronda_copa(ronda, rondas)


# Estado de la Copa de la temporada EN CURSO (mismos casos que antes).
func _texto_copa_en_curso() -> String:
	if GameManager.nivel_prestigio < 1:
		return tr("HISTORIAL_COPA_BLOQUEADA_CORTO")
	if GameManager.copa_rondas_totales <= 0:
		return tr("HISTORIAL_COPA_GENERANDO")
	var nombre_ronda: String = GameManager.nombre_ronda_copa(
		GameManager.copa_ronda_actual, GameManager.copa_rondas_totales)
	if GameManager.copa_decidida:
		return tr("HISTORIAL_COPA_RONDA_DECIDIDA").format({"ronda": nombre_ronda})
	return nombre_ronda


# ─────────────────────────────────────────
#  VISTA "HISTÓRICO"
# ─────────────────────────────────────────
func _construir_vista_historico() -> void:
	var cabecera := _nueva_tarjeta()

	var pods := _nueva_fila_pods()
	_anadir_pod(pods, tr("HISTORIAL_SUBTITULO_LIGA"), LADO_TROFEO_PEQUENO,
		GameManager.trofeos > 0, "", str(GameManager.trofeos))
	if GameManager.nivel_prestigio < 1:
		_anadir_pod(pods, tr("HISTORIAL_SUBTITULO_COPA"), LADO_TROFEO_PEQUENO,
			false, tr("HISTORIAL_COPA_BLOQUEADA_CORTO"), "")
	else:
		_anadir_pod(pods, tr("HISTORIAL_SUBTITULO_COPA"), LADO_TROFEO_PEQUENO,
			GameManager.copa_trofeos_totales > 0, "", str(GameManager.copa_trofeos_totales))
	cabecera.add_child(pods)

	cabecera.add_child(_crear_fila_vde(GameManager.partidos_ganados_totales,
		GameManager.partidos_empatados_totales, GameManager.partidos_perdidos_totales))

	var liga := _nueva_tarjeta(tr("HISTORIAL_SUBTITULO_LIGA"))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_PARTIDOS_TOTALES"), str(GameManager.partidos_totales)))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_GF"), str(GameManager.goles_favor_totales)))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_GC"), str(GameManager.goles_contra_totales)))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_RACHA_VICTORIAS"), str(GameManager.racha_victorias_maxima)))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_RACHA_IMBATIBILIDAD"), str(GameManager.racha_maxima)))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_MAYOR_VICTORIA"), _texto_mayor_victoria()))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_ASCENSOS"), str(GameManager.ascensos_totales)))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_DESCENSOS"), str(GameManager.descensos_totales)))
	liga.add_child(_crear_fila(tr("HISTORIAL_LABEL_MEJOR_DIVISION"),
		GameManager.nombre_division_por_nivel(GameManager.mejor_division_alcanzada)))

	var copa := _nueva_tarjeta(tr("HISTORIAL_SUBTITULO_COPA"))
	if GameManager.nivel_prestigio < 1:
		copa.add_child(Ui.crear_label(tr("HISTORIAL_COPA_BLOQUEADA"),
			Ui.FUENTE_CUERPO, Ui.COLOR_TEXTO_SUAVE, false, true))
	else:
		copa.add_child(_crear_fila(tr("HISTORIAL_LABEL_COPA_TROFEOS"), str(GameManager.copa_trofeos_totales)))
		copa.add_child(_crear_fila(tr("HISTORIAL_LABEL_COPA_PARTIDOS_TOTALES"), str(GameManager.copa_partidos_totales)))
		copa.add_child(_crear_fila(tr("HISTORIAL_LABEL_COPA_RONDAS_GANADAS_TOT"), str(GameManager.copa_rondas_ganadas_totales)))
		copa.add_child(_crear_fila(tr("HISTORIAL_LABEL_COPA_RONDAS_PERDIDAS_TOT"), str(GameManager.copa_rondas_perdidas_totales)))
		copa.add_child(_crear_fila(tr("HISTORIAL_LABEL_COPA_GF_TOTALES"), str(GameManager.copa_goles_favor_totales)))
		copa.add_child(_crear_fila(tr("HISTORIAL_LABEL_COPA_GC_TOTALES"), str(GameManager.copa_goles_contra_totales)))


func _texto_mayor_victoria() -> String:
	var mv: Dictionary = GameManager.mayor_victoria
	if mv.is_empty():
		return "—"
	return "%s (%d-%d)" % [str(mv.get("rival", "")), int(mv.get("gf", 0)), int(mv.get("gc", 0))]


# ─────────────────────────────────────────
#  PIEZAS DE INTERFAZ
# ─────────────────────────────────────────
# Tarjeta con título opcional. Devuelve el VBox donde se añade el contenido.
func _nueva_tarjeta(titulo: String = "") -> VBoxContainer:
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", Ui.SEPARACION)
	if titulo != "":
		vbox.add_child(Ui.crear_label(titulo, Ui.FUENTE_SUBTITULO, Ui.COLOR_DORADO, true))
	_contenido.add_child(Ui.envolver_tarjeta(vbox))
	return vbox


# Fila "etiqueta ........ valor". Las dos mitades se parten en líneas si no
# caben (pt_BR es más largo), con reparto 3:2 a favor de la etiqueta.
func _crear_fila(etiqueta: String, valor: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	var izquierda := Ui.crear_label(etiqueta, Ui.FUENTE_CUERPO, Ui.COLOR_TEXTO_SUAVE, false, true)
	izquierda.size_flags_stretch_ratio = 3.0
	var derecha := Ui.crear_label(valor, Ui.FUENTE_CUERPO, Ui.COLOR_BLANCO, false, true)
	derecha.size_flags_stretch_ratio = 2.0
	derecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(izquierda)
	fila.add_child(derecha)
	return fila


# Tres columnas: número grande, raya de color y nombre (victorias / empates /
# derrotas), como en las capturas de referencia.
func _crear_fila_vde(victorias: int, empates: int, derrotas: int) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	var datos: Array = [
		[victorias, COLOR_VICTORIA, "HISTORIAL_VICTORIAS"],
		[empates,   COLOR_EMPATE,   "HISTORIAL_EMPATES"],
		[derrotas,  COLOR_DERROTA,  "HISTORIAL_DERROTAS"],
	]
	for dato in datos:
		var columna := VBoxContainer.new()
		columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columna.add_theme_constant_override("separation", 4)

		var numero := Ui.crear_label(str(dato[0]), Ui.FUENTE_TITULO_GRANDE, Ui.COLOR_BLANCO, true)
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		columna.add_child(numero)

		var raya := ColorRect.new()
		raya.color = dato[1]
		raya.custom_minimum_size = Vector2(0, 3)
		raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
		columna.add_child(raya)

		var nombre := Ui.crear_label(tr(dato[2]), Ui.FUENTE_PEQUENA, Ui.COLOR_TEXTO_SUAVE, false, true)
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		columna.add_child(nombre)
		fila.add_child(columna)
	return fila


func _nueva_fila_pods() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", Ui.SEPARACION)
	return fila


# Pod con título, trofeo (a color si "encendido", silueta si no) y, opcional,
# un número al lado y un texto debajo.
func _anadir_pod(fila: HBoxContainer, titulo: String, lado: int, encendido: bool,
		pie: String, numero: String) -> void:
	var pod := VBoxContainer.new()
	pod.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pod.add_theme_constant_override("separation", 6)

	var lbl_titulo := Ui.crear_label(titulo, Ui.FUENTE_PEQUENA, Ui.COLOR_TEXTO_SUAVE)
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pod.add_child(lbl_titulo)

	var centro := HBoxContainer.new()
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_theme_constant_override("separation", 10)
	var icono := Ui.crear_icono_ruta(RUTA_TROFEO, lado)
	icono.modulate = Color.WHITE if encendido else COLOR_TROFEO_APAGADO
	centro.add_child(icono)
	if numero != "":
		centro.add_child(Ui.crear_label(numero, Ui.FUENTE_TITULO_GRANDE, Ui.COLOR_BLANCO, true))
	pod.add_child(centro)

	if pie != "":
		var lbl_pie := Ui.crear_label(pie, Ui.FUENTE_CUERPO,
			Ui.COLOR_DORADO if encendido else Ui.COLOR_TEXTO_SUAVE, false, true)
		lbl_pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pod.add_child(lbl_pie)

	fila.add_child(pod)


# ─────────────────────────────────────────
#  SEÑALES
# ─────────────────────────────────────────
# Al volver a la pestaña se repinta (por si cambió algo mientras estaba oculta).
func _on_visibilidad_cambiada() -> void:
	if not is_visible_in_tree():
		return
	_reconstruir()
	_scroll.scroll_vertical = 0


func _refrescar_si_visible() -> void:
	if is_visible_in_tree():
		_reconstruir()


func _on_partido_jugado(_datos: Dictionary) -> void:
	_refrescar_si_visible()


func _on_temporada_finalizada(_pos: int, _total: int, _fichas: float, _tokens: int, _resultado: String) -> void:
	_refrescar_si_visible()


func _on_prestigio_realizado(_nuevo_nivel: int) -> void:
	_refrescar_si_visible()


func _on_copa_partido_jugado(_resultado: Dictionary) -> void:
	_refrescar_si_visible()


# Cualquier cambio de idioma (incluido el del propio jugador) repinta al momento.
func _on_idioma_cambiado(_nuevo_idioma: String) -> void:
	_reconstruir()
