class_name Recompensa
extends Area2D

const MONEDAS: Dictionary = {
	"Cobre": [10, 50],
	"Plata": [30, 35],
	"Platino": [70, 10],
	"Oro":   [90, 5]
}

var _tipo: String
var _sprite: AnimatedSprite2D

func _ready() -> void:
	_tipo = _rollTipo()
	_preajusteRecompensa()
	_generarMoneda()

func _preajusteRecompensa() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 0
	collision_layer = 3
	collision_mask = 1
	add_to_group("Recompensa")

func _generarMoneda() -> void:
	var colision := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 8
	colision.shape = forma
	add_child(colision)

	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://Imagenes/Sprites/Recompensas/AnimacionRecompensa.tres")
	_sprite.play("Recompensa_" + _tipo)
	scale = Vector2(1.5, 1.5)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Jugador"):
		if body.has_method("recibirExperiencia"):
			body.recibirExperiencia(MONEDAS[_tipo][0])
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("RecogerMoneda"))
			queue_free()

static func _rollTipo() -> String:
	var total: int = 0
	for datos in MONEDAS.values():
		total += datos[1]
	var roll: float = randf() * total
	var cumulative: int = 0
	var result: String = MONEDAS.keys()[0]
	var found: bool = false
	var i: int = 0
	while i < MONEDAS.size() and not found:
		cumulative += MONEDAS.values()[i][1]
		if roll < cumulative:
			result = MONEDAS.keys()[i]
			found = true
		i += 1
	return result
