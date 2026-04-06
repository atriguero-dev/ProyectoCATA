"""
Script dedicado al comportamiento del enemigo con generación aleatoria de estadísticas.
Incluye: detección del jugador, persecución, ataque y
sistema de vida/daño.
"""
extends CharacterBody2D

var vida: float = 0.0
const VELOCIDAD: float = 150.0
var danho: float = 10.0

var rango_deteccion: float = 200.0 # Radio para detectar al jugador
var jugador: Node2D = null
var nombreEnemigo

func _ready() -> void:
	
	# Busca al jugador por su nombre de grupo
	var jugadores = get_tree().get_nodes_in_group("Jugador")
	if jugadores.size() > 0:
		jugador = jugadores[0]

func _physics_process(delta: float) -> void:
	var direccion = (jugador.global_position - global_position).normalized()
	velocity = direccion * VELOCIDAD

	if has_node("AnimatedSprite2D"):
		if direccion.x < 0:
			$AnimatedSprite2D.flip_h = true
		elif direccion.x > 0:
			$AnimatedSprite2D.flip_h = false
		$AnimatedSprite2D.play("Movimiento")
	
	move_and_collide(velocity * delta)

func _on_body_entered(body: Node) -> void:
	if body.has_method("recibirDanho"):
		body.recibirDanho(danho)

# ---------------------------------------------------------------------------
# Sistema de vida y muerte
# ---------------------------------------------------------------------------
	
func recibirDanho(danho: int) -> void:
	vida = max(vida - danho, 0)
	
	if vida <= 0:
		generarRecompensa()
		queue_free()
		
func generarRecompensa() -> void:
	pass
