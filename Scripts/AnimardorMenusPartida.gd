extends Control
class_name AnimadorMenu

# --- Variables Exportadas ---
@export var tiempo_animacion: float = 0.25


# --- Ciclo de Vida ---

"""
Esta función se ejecuta al inicializar el panel del menú en la escena.
Ajusta dinámicamente el punto de pivote al centro exacto del Control,
lo que garantiza que las animaciones de escalado crezcan o se encojan desde el centro
y no desde la esquina superior izquierda (que es el comportamiento por defecto en Godot).
"""
func _ready() -> void:
	# Nos aseguramos de que el punto de origen de la escala sea el centro
	pivot_offset = size / 2.0


# --- Animaciones ---

"""
Inicia la animación de apertura del menú.
Hace visible el panel instantáneamente, lo achica ligeramente y lo vuelve totalmente transparente,
para luego usar un Tween que lo lleva a su tamaño y opacidad normales de forma progresiva.
"""
func abrir() -> void:
	show() 
	scale = Vector2(0.8, 0.8)
	
	# modulate.a controla exclusivamente el canal Alfa (Transparencia)
	modulate.a = 0.0
	
	# Transición 'BACK' crea un ligero efecto elástico o de rebote al final de la animación
	var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Permite que la animación visual se reproduzca incluso si el juego principal está pausado
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	
	# Ejecuta ambas propiedades (tamaño y opacidad) exactamente al mismo tiempo
	tween.parallel().tween_property(self, "scale", Vector2(1.0, 1.0), tiempo_animacion)
	tween.parallel().tween_property(self, "modulate:a", 1.0, tiempo_animacion)

"""
Inicia la animación de cierre del menú.
Utiliza un Tween inverso para encoger el panel y desvanecer su opacidad simultáneamente.
Espera asíncronamente a que el efecto visual termine por completo antes de ocultar el nodo real.
"""
func cerrar() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	# Permite que la animación visual se reproduzca incluso si el juego principal está pausado
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	
	tween.parallel().tween_property(self, "scale", Vector2(0.8, 0.8), tiempo_animacion)
	tween.parallel().tween_property(self, "modulate:a", 0.0, tiempo_animacion)
	
	# Espera asíncrona: pausa esta función hasta que el Tween acabe para no hacer desaparecer el menú de golpe
	await tween.finished
	hide()
