class_name Enemigo
extends CharacterBody2D

const VELOCIDAD: float = 100.0

const ENEMIGOS: Dictionary = {
	"Abominacion": [8, 40],
	"Duende":      [4,  20],
	"Demonio":     [10, 30],
	"Ojo":         [5, 50],
	"Estafador":   [25, 25],
	"Cornudo":     [12, 15],
	"Enchepao":    [7, 40],
	"TheRock":     [15, 80]
}

var _vida: int
var _danho: int
var _jugador: Node2D = null
var _sprite: AnimatedSprite2D
var _cooldown_danho: float = 1.0
var _tiempo_danho: float = 0.0

var _velocidad: float = VELOCIDAD

var multiplicadorVida: float = 1.0
var multiplicadorDanho: float = 1.0
var multiplicadorVelocidad: float = 1.0

var tipo: String = ""

func _ready() -> void:
	_preajusteEnemigos()
	
	# Si no se le ha asignado un tipo previamente (es un spawn nuevo), lo genera aleatorio
	if tipo == "":
		tipo = ENEMIGOS.keys()[randi() % ENEMIGOS.size()]
	
	_construirEnemigo(tipo)
	_encontrarJugador()

func _preajusteEnemigos() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 1
	collision_layer = 2
	collision_mask = 1
	add_to_group("Enemigo")

func _construirEnemigo(nombre: String) -> void:
	var enemigoElegido: Array = ENEMIGOS[nombre]
	
	# Solo establecemos estas estadísticas base si es un enemigo nuevo.
	# Si estamos cargando partida, estas variables se sobrescribirán después del add_child.
	_danho = int(enemigoElegido[0] * multiplicadorDanho)
	_vida = int(enemigoElegido[1] * multiplicadorVida)
	_velocidad = min(VELOCIDAD * multiplicadorVelocidad, 250.0)
	
	var colision := CollisionShape2D.new()
	var forma := CapsuleShape2D.new()
	colision.shape = forma
	colision.disabled = true
	add_child(colision)
	
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://Imagenes/Sprites/Enemigos/AnimacionEnemigo.tres")
	_sprite.play("Movimiento_" + nombre)
	scale = Vector2(3.0, 3.0)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	
	await get_tree().physics_frame
	var textura := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0)
	forma.radius = textura.get_size().x / 1.0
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
	velocity = direccion * _velocidad
	if _sprite:
		_sprite.flip_h = direccion.x < 0
	var colision := move_and_collide(velocity * delta)
	if colision and colision.get_collider() == _jugador:
		if _tiempo_danho >= _cooldown_danho:
			_tiempo_danho = 0.0
			_jugador.recibirDanho(_danho)

func recibirDanho(cantidad: int) -> void:
	_vida = max(_vida - cantidad, 0)
	Acciones.aplicarEfecto(Acciones.EFECTOS.get("DanhoEnemigo"))
	if _vida <= 0:
		generarRecompensa()
		queue_free()

func generarRecompensa() -> void:
	var recompensa = Recompensa.new()
	get_parent().call_deferred("add_child", recompensa)
	recompensa.set_deferred("global_position", global_position)
