class_name Recompensa
extends Area2D

const CANTIDAD_EXPERIENCIA: int = 10

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 0
	collision_layer = 3
	collision_mask = 1
	add_to_group("Recompensa")
	
	# CollisionShape2D
	var colision = CollisionShape2D.new()
	var forma = CircleShape2D.new()
	forma.radius = 8
	colision.shape = forma
	add_child(colision)
	
	# Sprite
	var sprite = Sprite2D.new()
	sprite.texture = load("res://Imagenes/Sprites/Recompensas/Moneda.jpeg")
	sprite.scale = Vector2(0.5, 0.5)
	add_child(sprite)
	
	# Conectar la señal del Area2D
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Jugador"):
		if body.has_method("recibirExperiencia"):
			body.recibirExperiencia(CANTIDAD_EXPERIENCIA)
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("RecogerMoneda"))
			queue_free()
