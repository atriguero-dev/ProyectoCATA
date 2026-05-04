extends Area2D

var velocidad: float = 600.0
var direccion: Vector2 = Vector2.ZERO
var danho: int = 0
var tipoProyectil: String = ""
var _sprite: AnimatedSprite2D
var _impactado: bool = false

func _ready() -> void:
	_preajusteProyectil()
	_generarProyectil()
	_postajusteProyectil()
	

func _preajusteProyectil() -> void:
	monitoring = true
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 0
	collision_mask = 2

func _generarProyectil() -> void:
	var colision := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	scale = Vector2(2, 2)
	colision.shape = forma
	colision.disabled = true
	add_child(colision)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _obtener_frames()
	_sprite.play(tipoProyectil)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	await get_tree().physics_frame
	var textura := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0)
	forma.radius = textura.get_size().x / 2.5
	colision.disabled = false

func _postajusteProyectil() -> void:
	rotation = direccion.angle()
	_sprite.flip_v = direccion.x < 0
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(2.0, false).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	position += direccion * velocidad * delta

func _obtener_frames() -> SpriteFrames:
	match Acciones.personajeUtilizado:
		"Pyromancer":
			_aplicarValores(12, "Proyectil_Fuego")
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("HechizoFuego"))
		"Druid":
			_aplicarValores(5, "Proyectil_Viento")
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("HechizoViento"))
		_:
			_aplicarValores(10, "Proyectil_Normal")
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("HechizoNormal"))
	return load("res://Imagenes/Sprites/AnimacionProyectiles/AnimacionProyectil.tres")

func _aplicarValores(valor: int, proyectil: String) -> void:
	var jugador = get_tree().get_nodes_in_group("Jugador")[0]
	danho = valor + jugador.ataque
	tipoProyectil = proyectil

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("Enemigo") and not _impactado:
		_impactado = true
		if body.has_method("recibirDanho"):
			var jugador = get_tree().get_nodes_in_group("Jugador")[0]
			var danhoFinal: int = int(danho * jugador.multiplicadorDanho)
			body.recibirDanho(danhoFinal)
		queue_free()
