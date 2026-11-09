extends PanelContainer

@onready var vbox: VBoxContainer         = $VBoxContainer
@onready var titulo_label: Label         = $VBoxContainer/TituloLabel
@onready var idioma_label: Label         = $VBoxContainer/IdiomaLabel
@onready var idioma_option: OptionButton = $VBoxContainer/IdiomaOptionButton

# Índice del OptionButton -> código de locale de Godot. Mismo orden en
# el que se añaden los items en _ready().
const CODIGOS_IDIOMA: Array[String] = ["es", "en", "pt_BR"]

func _ready() -> void:
	# Margen y scroll (antes el contenido tocaba los bordes de la pantalla).
	Ui.mover_a_scroll(vbox, self)
	vbox.add_theme_constant_override("separation", Ui.SEPARACION)
	titulo_label.add_theme_font_override("font", Ui.FUENTE_TITULOS)
	titulo_label.add_theme_font_size_override("font_size", Ui.FUENTE_TITULO)
	titulo_label.add_theme_color_override("font_color", Ui.COLOR_DORADO)
	idioma_label.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)

	_aplicar_textos_estaticos()

	# Los nombres de idioma NUNCA se traducen: cada uno se muestra
	# siempre en su propio idioma, para que alguien que no entienda el
	# idioma actual pueda reconocer el suyo igualmente.
	idioma_option.add_item("Español")
	idioma_option.add_item("English")
	idioma_option.add_item("Português (Brasil)")

	var indice_actual: int = CODIGOS_IDIOMA.find(GameManager.idioma_actual())
	idioma_option.select(indice_actual if indice_actual != -1 else 0)

	idioma_option.item_selected.connect(_on_idioma_seleccionado)
	GameManager.idioma_cambiado.connect(_on_idioma_cambiado)

func _aplicar_textos_estaticos() -> void:
	titulo_label.text = tr("AJUSTES_TITULO")
	idioma_label.text = tr("AJUSTES_IDIOMA_LABEL")

func _on_idioma_seleccionado(indice: int) -> void:
	if indice < 0 or indice >= CODIGOS_IDIOMA.size():
		return
	GameManager.cambiar_idioma(CODIGOS_IDIOMA[indice])

# Se dispara con CUALQUIER cambio de idioma, incluido el que acabamos de
# provocar nosotros mismos arriba — así esta pestaña queda ya traducida
# al momento, igual que todas las demás cuando les toque conectarse a
# esta misma señal.
func _on_idioma_cambiado(_nuevo_idioma: String) -> void:
	_aplicar_textos_estaticos()
