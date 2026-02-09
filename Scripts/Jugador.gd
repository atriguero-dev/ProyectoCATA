extends CharacterBody2D

var direccion

const SPEED = 300.0

func _physics_process(delta: float) -> void:
	movimiento()

	move_and_collide(velocity * delta)
	
func movimiento() -> void:
	direccion = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direccion * SPEED
