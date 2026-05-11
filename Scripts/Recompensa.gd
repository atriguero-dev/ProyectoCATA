class_name Recompensa
extends Area2D

const MONEDAS: Dictionary = {
	"": [0, 5],
	"Cobre": [10, 55],
	"Plata": [30, 25],
	"Platino": [70, 10],
	"Oro":   [90, 5]
}

var _tipo: String
var _sprite: AnimatedSprite2D
var aumentoRecompensa: float = 1.0

func _ready() -> void:
	# Si está vacío, significa que es un drop natural, así que tiramos los dados.
	if _tipo == null or _tipo == "":
		_tipo = _rollTipo()
		
	if _tipo != "":
		_preajusteRecompensa()
		_generarMoneda()
	else:
		queue_free()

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
	_iniciarTemporizador()

func _iniciarTemporizador() -> void:
	var tiempoTotal: float = 25.0
	var tiempoAviso: float = 5.0

	get_tree().create_timer(tiempoTotal - tiempoAviso, false).timeout.connect(_iniciarParpadeo)
	get_tree().create_timer(tiempoTotal, false).timeout.connect(queue_free)

func _iniciarParpadeo() -> void:
	var tween = create_tween().set_loops()
	tween.tween_property(self, "modulate", Color(modulate.r, modulate.g, modulate.b, 0.0), 0.2)
	tween.tween_property(self, "modulate", Color(modulate.r, modulate.g, modulate.b, 1.0), 0.2)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Jugador"):
		if body._tiempoRecompensa <= 0.0:
			if body.has_method("recibirExperiencia"):
				body.recibirExperiencia(MONEDAS[_tipo][0] * aumentoRecompensa)
				Acciones.aplicarEfecto(Acciones.EFECTOS.get("RecogerMoneda"))
				body._tiempoRecompensa = body.cooldownRecompensa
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
