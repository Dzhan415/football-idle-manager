class_name Escudos
extends RefCounted

# ─────────────────────────────────────────────────────────────────────────────
#  Escudos — dónde está el escudo del club y qué se dibuja si todavía no existe.
# ─────────────────────────────────────────────────────────────────────────────
# El campo del Estadio (CampusEstadio.gd) dibuja el escudo en el círculo central.
# Mientras NO exista el archivo, se dibuja un PLACEHOLDER (un escudo genérico con
# la inicial del club). Para poner el escudo real basta con copiar el PNG a
# ESCUDO_CLUB: se usa solo, sin tocar código.
#
# Cómo debe ser el PNG (para que se vea bien tan pequeño, ~26 px en el campo):
#   · Fondo TRANSPARENTE (sin fondo blanco ni sombras sueltas).
#   · Cuadrado, p. ej. 256 × 256 px, con el escudo centrado y ~8 % de margen.
#   · Formas gruesas y pocos detalles finos: el texto pequeño no se leerá.
#   · Colores que contrasten con el verde del césped.
const ESCUDO_CLUB: String = "res://assets/escudos/escudo_club.png"

const COLOR_PLACEHOLDER_FONDO: Color = Color("#1B2F5C")
const COLOR_PLACEHOLDER_BORDE: Color = Color("#F4C430")


# El escudo real, o null si todavía no se ha añadido el archivo.
static func cargar_escudo_club() -> Texture2D:
	if ResourceLoader.exists(ESCUDO_CLUB):
		return load(ESCUDO_CLUB) as Texture2D
	return null


# Primera letra del nombre del club, para el placeholder.
static func inicial_de(nombre: String) -> String:
	var limpio: String = nombre.strip_edges()
	if limpio.is_empty():
		return "?"
	return limpio.substr(0, 1).to_upper()


# Escudo genérico (forma de escudo + inicial). "lienzo" es el nodo que está
# dibujando en su _draw(); "radio" es la mitad del ancho aproximado.
static func dibujar_placeholder(lienzo: CanvasItem, centro: Vector2, radio: float, inicial: String, fuente: Font) -> void:
	var r: float = radio
	var forma := PackedVector2Array([
		centro + Vector2(-r * 0.85, -r),
		centro + Vector2(r * 0.85, -r),
		centro + Vector2(r * 0.85, r * 0.15),
		centro + Vector2(r * 0.45, r * 0.7),
		centro + Vector2(0, r * 1.05),
		centro + Vector2(-r * 0.45, r * 0.7),
		centro + Vector2(-r * 0.85, r * 0.15),
	])
	lienzo.draw_colored_polygon(forma, COLOR_PLACEHOLDER_FONDO)
	var contorno := forma.duplicate()
	contorno.append(forma[0])
	lienzo.draw_polyline(contorno, COLOR_PLACEHOLDER_BORDE, 1.6)
	var tam: int = int(r * 1.2)
	var ancho: float = fuente.get_string_size(inicial, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	lienzo.draw_string(fuente, Vector2(centro.x - ancho * 0.5, centro.y + r * 0.35), inicial,
		HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)
