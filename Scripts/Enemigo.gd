class_name Enemigo
extends CharacterBody2D

const VELOCIDAD: float = 125.0

const ENEMIGOS: Dictionary = {
	"Abominacion": [8, 40],
	"Duende":      [4,  20],
	"Demonio":     [10, 30],
	"Ojo":         [5, 50],
	"Estafador":   [25, 25],
	"Cornudo":     [12, 10],
	"Enchepao":    [7, 40],
	"TheRock":     [15, 80]
}

var _vida: int
var _danho: int
var _jugador: Node2D = null
var _sprite: AnimatedSprite2D
var _cooldown_danho: float = 1.0
var _tiempo_danho: float = 0.0

func _ready() -> void:
	_preajusteEnemigos()
	_generarEnemigoAleatorio()
	_encontrarJugador()

func _preajusteEnemigos() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 2
	collision_mask = 1
	add_to_group("Enemigo")

func _generarEnemigoAleatorio() -> void:
	var nombre: String = ENEMIGOS.keys()[randi() % ENEMIGOS.size()]
	var enemigoElegido: Array = ENEMIGOS[nombre]
	_danho = enemigoElegido[0]
	_vida  = enemigoElegido[1]
	var colision := CollisionShape2D.new()
	var forma := CapsuleShape2D.new()
	colision.shape = forma
	colision.disabled = true
	add_child(colision)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://Imagenes/Sprites/Enemigos/AnimacionEnemigo.tres")
	_sprite.play("Movimiento_" + nombre)
	scale = Vector2(2.0, 2.0)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	await get_tree().physics_frame
	var textura := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0)
	forma.radius = textura.get_size().x / 2.0
	forma.height = textura.get_size().y
	colision.disabled = false

func _encontrarJugador() -> void:
	var jugadores := get_tree().get_nodes_in_group("Jugador")
	if jugadores.size() > 0:
		_jugador = jugadores[0]

func _physics_process(delta: float) -> void:
	if _jugador == null:
		return
	_tiempo_danho += delta
	var direccion := (_jugador.global_position - global_position).normalized()
	velocity = direccion * VELOCIDAD
	if _sprite:
		_sprite.flip_h = direccion.x < 0
	var colision := move_and_collide(velocity * delta)
	if colision and colision.get_collider() == _jugador:
		if _tiempo_danho >= _cooldown_danho:
			_tiempo_danho = 0.0
			_jugador.recibirDanho(_danho)

func recibirDanho(cantidad: int) -> void:
	_vida = max(_vida - cantidad, 0)
	if _vida <= 0:
		generarRecompensa()
		queue_free()

# generar la recompensa en la misma posicion de muerte del enemigo
	# es necesario un script nuevo que contenga esta linea al inicio del todo
	# -> class_name Recompensa
	# tambien tiene que extender de CharacterBody2D
	# el script de la recompensa debe obtener al jugador para poder acceder al método
	# para obtener experiencia
func generarRecompensa() -> void:
	var recompensa_scene = load("res://Escenas/Recompensa.tscn") # Asume que la recompensa es una escena
	var recompensa_instance = recompensa_scene.instantiate()
	get_parent().add_child(recompensa_instance)
	recompensa_instance.global_position = global_position
	recompensa_instance.recompensa_recogida.connect(_jugador.recibirExperiencia) # Conecta la señal a un método del jugador
