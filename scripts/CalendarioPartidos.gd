class_name CalendarioPartidos
extends PanelContainer

# ─────────────────────────────────────────────────────────────────────────────
#  CalendarioPartidos — tira con todos los partidos de la temporada.
# ─────────────────────────────────────────────────────────────────────────────
# Una casilla por turno del calendario (calendario_temporada de GameManager):
#   FORMA = tipo de partido:  círculo = Liga (L)    cuadrado redondeado = Copa (C)
#   COLOR = resultado (resultados_calendario de GameManager), con una marca para
#           que se lea también sin distinguir colores:
#           verde ✓ = ganado    amarillo – = empatado    rojo ✗ = perdido
#   · el que toca: aro blanco con la letra L/C
#   · pendiente: solo el contorno gris con la letra L/C
# Debajo, una línea con el próximo partido ("Próximo: Liga · jornada 3/5 · vs X").
#
# Es solo una VISTA: no conoce GameManager. Partidos.gd le pasa los datos con
# mostrar(). Va dentro de Partidos, encima de las páginas de Liga y Copa, y se
# ve en las dos.

const COLOR_GANADO: Color = Color("#2E9A4E")
const COLOR_EMPATADO: Color = Color("#F4C430")
const COLOR_PERDIDO: Color = Color("#E5484D")
const COLOR_MARCA: Color = Color("#0B2A14")
const COLOR_PENDIENTE: Color = Color(1, 1, 1, 0.6)
const COLOR_CENTRO_ACTUAL: Color = Color("#123D22")

var _chips: Chips
var _texto: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Ui.crear_estilo(Color(0, 0, 0, 0.30), 10, Color(0, 0, 0, 0), 0, 8, 8))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	_chips = Chips.new()
	vbox.add_child(_chips)

	_texto = Label.new()
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	_texto.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
	vbox.add_child(_texto)


# turnos: lista de "L" / "C"; indice: cuántos turnos llevas jugados; resultados:
# "G" / "E" / "P" de cada turno jugado; texto: el aviso del próximo partido.
func mostrar(turnos: Array, indice: int, resultados: Array, texto: String) -> void:
	visible = not turnos.is_empty()
	_chips.poner(turnos, indice, resultados)
	_texto.text = texto


# Las casillas, dibujadas a mano (_draw) y repartidas en las filas que hagan
# falta según el ancho (con ida y vuelta pueden ser más de 40).
class Chips extends Control:
	const DIAMETRO: float = 20.0
	const HUECO: float = 5.0

	const MEDIO_CUADRADO: float = 9.0

	var _turnos: Array = []
	var _indice: int = 0
	var _resultados: Array = []
	var _caja := StyleBoxFlat.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_caja.set_corner_radius_all(5)

	func poner(turnos: Array, indice: int, resultados: Array) -> void:
		_turnos = turnos
		_indice = indice
		_resultados = resultados
		_ajustar_alto()
		queue_redraw()

	func _notification(que: int) -> void:
		if que == NOTIFICATION_RESIZED:
			_ajustar_alto()
			queue_redraw()

	func _por_fila() -> int:
		return maxi(1, int((size.x + HUECO) / (DIAMETRO + HUECO)))

	# El alto depende del ancho: se calcula al cambiar el tamaño.
	func _ajustar_alto() -> void:
		if size.x <= 0.0 or _turnos.is_empty():
			custom_minimum_size.y = 0.0
			return
		var filas: int = int(ceil(float(_turnos.size()) / float(_por_fila())))
		var alto: float = float(filas) * (DIAMETRO + HUECO) - HUECO + 6.0
		if absf(custom_minimum_size.y - alto) > 0.5:
			custom_minimum_size.y = alto

	func _draw() -> void:
		if _turnos.is_empty() or size.x <= 0.0:
			return
		var fuente: Font = get_theme_default_font()
		var por_fila: int = _por_fila()
		var ancho_fila: float = float(mini(por_fila, _turnos.size())) * (DIAMETRO + HUECO) - HUECO
		var x0: float = (size.x - ancho_fila) * 0.5
		for i in range(_turnos.size()):
			var fila: int = i / por_fila
			var col: int = i % por_fila
			var c := Vector2(x0 + float(col) * (DIAMETRO + HUECO) + DIAMETRO * 0.5, 3.0 + float(fila) * (DIAMETRO + HUECO) + DIAMETRO * 0.5)
			var es_copa: bool = String(_turnos[i]) == "C"
			var letra: String = "C" if es_copa else "L"
			if i < _indice:
				# Jugado: relleno del color del resultado y su marca.
				var res: String = String(_resultados[i]) if i < _resultados.size() else "G"
				_relleno(c, es_copa, 0.0, _color_resultado(res))
				_marca(c, res)
			elif i == _indice:
				# El que toca: aro blanco con halo y la letra.
				_relleno(c, es_copa, 3.5, Color(1, 1, 1, 0.22))
				_relleno(c, es_copa, 1.0, Color.WHITE)
				_relleno(c, es_copa, -1.5, COLOR_CENTRO_ACTUAL)
				_letra(fuente, c, letra, Color.WHITE)
			else:
				# Pendiente: contorno gris con la letra.
				_contorno(c, es_copa, COLOR_PENDIENTE, 1.6)
				_letra(fuente, c, letra, COLOR_PENDIENTE)

	func _color_resultado(res: String) -> Color:
		match res:
			"E":
				return COLOR_EMPATADO
			"P":
				return COLOR_PERDIDO
		return COLOR_GANADO

	# Forma rellena: círculo (Liga) o cuadrado redondeado (Copa).
	func _relleno(c: Vector2, es_copa: bool, extra: float, color: Color) -> void:
		if es_copa:
			var m: float = MEDIO_CUADRADO + extra
			_caja.draw_center = true
			_caja.set_border_width_all(0)
			_caja.bg_color = color
			draw_style_box(_caja, Rect2(c - Vector2(m, m), Vector2(m, m) * 2.0))
		else:
			draw_circle(c, DIAMETRO * 0.5 + extra, color)

	# Solo el contorno de la forma.
	func _contorno(c: Vector2, es_copa: bool, color: Color, ancho: float) -> void:
		if es_copa:
			var m: float = MEDIO_CUADRADO
			_caja.draw_center = false
			_caja.set_border_width_all(int(ceil(ancho)))
			_caja.border_color = color
			draw_style_box(_caja, Rect2(c - Vector2(m, m), Vector2(m, m) * 2.0))
		else:
			draw_arc(c, DIAMETRO * 0.5 - 1.0, 0.0, TAU, 20, color, ancho)

	# ✓ ganado, – empatado, ✗ perdido.
	func _marca(c: Vector2, res: String) -> void:
		match res:
			"E":
				draw_line(c + Vector2(-4.5, 0.0), c + Vector2(4.5, 0.0), COLOR_MARCA, 2.2)
			"P":
				draw_line(c + Vector2(-3.8, -3.8), c + Vector2(3.8, 3.8), COLOR_MARCA, 2.2)
				draw_line(c + Vector2(-3.8, 3.8), c + Vector2(3.8, -3.8), COLOR_MARCA, 2.2)
			_:
				draw_polyline(PackedVector2Array([c + Vector2(-4.5, 0.5), c + Vector2(-1.5, 3.5), c + Vector2(4.5, -3.5)]), COLOR_MARCA, 2.2)

	func _letra(fuente: Font, c: Vector2, letra: String, color: Color) -> void:
		var tam: int = 12
		var ancho: float = fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(fuente, Vector2(c.x - ancho * 0.5, c.y + 4.4), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
