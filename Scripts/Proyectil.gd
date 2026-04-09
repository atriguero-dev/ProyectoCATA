extends Area2D

var velocidad: float = 600.0
var direccion: Vector2 = Vector2.ZERO
var danho: int = 0
var tipoProyectil: String = ""
var sprite: AnimatedSprite2D


func _ready() -> void:
	monitoring = true
	process_mode = Node.PROCESS_MODE_PAUSABLE

	var colision = CollisionShape2D.new()
	var forma = CircleShape2D.new()
	scale = Vector2(2.0, 2.0)
	forma.radius = 6.0
	colision.shape = forma
	colision.disabled = true
	add_child(colision)
	await get_tree().physics_frame
	colision.disabled = false

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _obtener_frames()
	sprite.play(tipoProyectil)
	add_child(sprite)

	rotation = direccion.angle()
	sprite.flip_v = direccion.x < 0

	body_entered.connect(_on_body_entered)
	get_tree().create_timer(2.0, false).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	position += direccion * velocidad * delta

func _obtener_frames() -> SpriteFrames:
	match Acciones.personajeUtilizado:
		"Pyromancer":
			_aplicarValores(8, "Proyectil_Fuego")
		"Druid":
			_aplicarValores(3, "Proyectil_Viento")
		_:
			_aplicarValores(6, "Proyectil_Normal")

	return load("res://Imagenes/Sprites/AnimacionProyectiles/AnimacionProyectil.tres")

func _aplicarValores(valor: int, proyectil: String) -> void:
	if danho != valor:
		danho = valor
	if tipoProyectil != proyectil:
		tipoProyectil = proyectil

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("Enemigos"):
		if body.has_method("recibirDanho"):
			body.recibirDanho(danho)
		queue_free()
