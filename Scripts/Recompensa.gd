class_name Recompensa
extends CharacterBody2D

signal recompensa_recogida(cantidad_experiencia)

const CANTIDAD_EXPERIENCIA: int = 10 # Cantidad de experiencia que otorga esta recompensa

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Configura la capa de colisión para que solo detecte al jugador
	collision_layer = 0 # No colisiona con nada por defecto
	collision_mask = 1 # Colisiona con la capa 1 (asumiendo que el jugador está en la capa 1)
	add_to_group("Recompensa")

	# Crear un CollisionShape2D para la recompensa
	var colision = CollisionShape2D.new()
	var forma = CircleShape2D.new()
	forma.radius = 8 # Tamaño de la forma de colisión
	colision.shape = forma
	add_child(colision)

	# Crea un Sprite2D simple para la recompensa
	var sprite = Sprite2D.new()
	sprite.texture = load("res://Imagenes/Iconos/Moneda.png") # Asume que tienes una imagen de moneda
	sprite.scale = Vector2(0.5, 0.5)
	add_child(sprite)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Jugador"):
		recompensa_recogida.emit(CANTIDAD_EXPERIENCIA)
		queue_free()
