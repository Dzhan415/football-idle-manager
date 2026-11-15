class_name CalendarioPartidos
extends PanelContainer

# ─────────────────────────────────────────────────────────────────────────────
#  CalendarioPartidos — tira con todos los partidos de la temporada.
# ─────────────────────────────────────────────────────────────────────────────
# Una casilla por turno del calendario (calendario_temporada de GameManager):
#   L = partido de Liga (verde)    C = partido de Copa (dorado)
#   · jugado: casilla rellena con una marca ✓
#   · el que toca: casilla con aro blanco
#   · pendiente: solo el contorno
# Debajo, una línea con el próximo partido ("Próximo: Liga · jornada 3/5 · vs X").
#
# Es solo una VISTA: no conoce GameManager. Partidos.gd le pasa los datos con
# mostrar(). Va dentro de Partidos, encima de las páginas de Liga y Copa, y se
# ve en las dos.

const COLOR_LIGA: Color = Color("#2E9A4E")
const COLOR_COPA: Color = Color("#F4C430")
const COLOR_MARCA: Color = Color("#0B2A14")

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


# turnos: lista de "L" / "C"; indice: cuántos turnos llevas jugados; texto: el
# aviso del próximo partido.
func mostrar(turnos: Array, indice: int, texto: String) -> void:
	visible = not turnos.is_empty()
	_chips.poner(turnos, indice)
	_texto.text = texto


# Las casillas, dibujadas a mano (_draw) y repartidas en las filas que hagan
# falta según el ancho (con ida y vuelta pueden ser más de 40).
class Chips extends Control:
	const DIAMETRO: float = 20.0
	const HUECO: float = 5.0

	var _turnos: Array = []
	var _indice: int = 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func poner(turnos: Array, indice: int) -> void:
		_turnos = turnos
		_indice = indice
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
			var color: Color = COLOR_COPA if es_copa else COLOR_LIGA
			var letra: String = "C" if es_copa else "L"
			var r: float = DIAMETRO * 0.5
			if i < _indice:
				# Jugado: relleno y marca ✓
				draw_circle(c, r, color)
				draw_polyline(PackedVector2Array([c + Vector2(-4.5, 0.5), c + Vector2(-1.5, 3.5), c + Vector2(4.5, -3.5)]), COLOR_MARCA, 2.2)
			elif i == _indice:
				# El que toca: aro blanco con halo, relleno y letra.
				draw_circle(c, r + 3.5, Color(1, 1, 1, 0.22))
				draw_circle(c, r + 1.0, Color.WHITE)
				draw_circle(c, r - 1.5, color)
				_letra(fuente, c, letra, COLOR_MARCA)
			else:
				# Pendiente: contorno.
				draw_arc(c, r - 1.0, 0.0, TAU, 20, Color(color.r, color.g, color.b, 0.9), 1.6)
				_letra(fuente, c, letra, Color(color.r, color.g, color.b, 0.95))

	func _letra(fuente: Font, c: Vector2, letra: String, color: Color) -> void:
		var tam: int = 12
		var ancho: float = fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(fuente, Vector2(c.x - ancho * 0.5, c.y + 4.4), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
