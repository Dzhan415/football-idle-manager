@tool
extends EditorScript

# Genera assets/theme/tema_juego.tres a partir de Ui.crear_tema().
# Úsalo cada vez que cambies colores/tamaños del tema en Ui.gd:
#   1. Abre este archivo en el editor de scripts de Godot.
#   2. File → Run  (Ctrl+Mayús+X).
# El tema se aplica a todo el juego desde Project Settings → GUI → Theme →
# Custom (ya configurado en project.godot).

const RUTA_SALIDA: String = "res://assets/theme/tema_juego.tres"

func _run() -> void:
	var tema: Theme = Ui.crear_tema()
	var error: int = ResourceSaver.save(tema, RUTA_SALIDA)
	if error == OK:
		print("Tema guardado en ", RUTA_SALIDA)
	else:
		push_error("No se pudo guardar el tema (error %d)" % error)
