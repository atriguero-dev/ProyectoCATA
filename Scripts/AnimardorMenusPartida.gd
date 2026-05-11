extends Control
class_name AnimadorMenu

@export var tiempo_animacion: float = 0.25

func _ready() -> void:
	# Nos aseguramos de que el punto de origen de la escala sea el centro
	pivot_offset = size / 2.0

func abrir() -> void:
	show() 
	scale = Vector2(0.8, 0.8)
	modulate.a = 0.0
	
	var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	
	tween.parallel().tween_property(self, "scale", Vector2(1.0, 1.0), tiempo_animacion)
	tween.parallel().tween_property(self, "modulate:a", 1.0, tiempo_animacion)

func cerrar() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	
	tween.parallel().tween_property(self, "scale", Vector2(0.8, 0.8), tiempo_animacion)
	tween.parallel().tween_property(self, "modulate:a", 0.0, tiempo_animacion)
	
	await tween.finished
	hide()
