extends Node
# ─────────────────────────────────────────────────────────────────────────────
#  Compras — capa de compras de la Tienda (Fase 5, tarea C)
# ─────────────────────────────────────────────────────────────────────────────
# Autoload. Es el ÚNICO sitio que habla con "el sistema de pago". Ahora mismo
# el pago es SIMULADO (siempre sale bien, al instante), pero el resto del
# juego ya funciona como funcionará con Google Play:
#
#     Compras.comprar("lote_mediano")
#         -> comprueba que se puede comprar (GameManager.producto_disponible)
#         -> cobra          (simulado; luego, GodotGooglePlayBilling)
#         -> entrega        (GameManager.conceder_producto)
#         -> avisa          (señal compra_completada o compra_fallida)
#
# La pestaña Tienda solo llama a comprar() y escucha las dos señales. Cuando
# llegue Google Play, se cambia SOLO _cobrar() y se pone SIMULADO a false.

signal compra_completada(id_producto: String, resultado: Dictionary)
signal compra_fallida(id_producto: String, motivo: String)

# true = pago de mentira (pruebas en PC). Con Google Play real irá a false.
const SIMULADO: bool = true

# Productos que se darán de alta en Google Play Console (mismos ids que
# GameManager.datos_producto). El lote gratis de bienvenida no está aquí:
# no se paga.
const PRODUCTOS: Array[String] = [
	"lote_pequeno", "lote_mediano", "lote_grande", "pack_inicio",
	"oferta_presentacion", "oferta_ascenso", "oferta_prestigio", "oferta_hito",
]

# PRECIOS PROVISIONALES, solo para ver bien las tarjetas mientras no hay
# Google Play. Los precios reales se fijan al final (y con Play vendrán ya
# formateados por la tienda según el país del jugador).
const PRECIOS_SIMULADOS: Dictionary = {
	"lote_pequeno":        "0,99 €",
	"lote_mediano":        "2,99 €",
	"lote_grande":         "6,99 €",
	"pack_inicio":         "1,99 €",
	"oferta_presentacion": "2,99 €",
	"oferta_ascenso":      "2,99 €",
	"oferta_prestigio":    "6,99 €",
	"oferta_hito":         "0,99 €",
}


# Texto del precio para pintarlo en el botón. "" si el producto no existe.
func precio_de(id_producto: String) -> String:
	if SIMULADO:
		return PRECIOS_SIMULADOS.get(id_producto, "")
	return ""   # con Google Play: el precio que devuelva la tienda


# Empieza una compra. El resultado llega por las señales de arriba.
func comprar(id_producto: String) -> void:
	if not PRODUCTOS.has(id_producto):
		compra_fallida.emit(id_producto, "producto_desconocido")
		return
	if not GameManager.producto_disponible(id_producto):
		compra_fallida.emit(id_producto, "no_disponible")
		return
	_cobrar(id_producto)


# Aquí está el cobro. Simulado: sale bien siempre, y lo hacemos en diferido
# (un instante después) para que se comporte igual que un pago real, que
# nunca es instantáneo.
func _cobrar(id_producto: String) -> void:
	if SIMULADO:
		_pago_correcto.call_deferred(id_producto)
	else:
		compra_fallida.emit(id_producto, "sin_google_play")   # pendiente


func _pago_correcto(id_producto: String) -> void:
	# Entregamos DESPUÉS de cobrar. Con Google Play real aquí, tras entregar,
	# también habrá que "consumir" la compra para poder volver a comprarla.
	var resultado: Dictionary = GameManager.conceder_producto(id_producto)
	if resultado.get("exito", false):
		compra_completada.emit(id_producto, resultado)
	else:
		compra_fallida.emit(id_producto, "no_entregado")
