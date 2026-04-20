extends Node

const max_enemigos = 250
var _timer: Timer
var _rng := RandomNumberGenerator.new()
var min_interval: float = 0.1
var max_interval: float = 1.0
var margen: float = 64.0
var limite_mapa: Rect2

var tiempo: float = 0.0
var horas: int
var minutos: int
var segundos: int

func _ready() -> void:
	_iniciar_spawner()
	_inicializar()

func _process(delta: float) -> void:
	tiempo += delta
	horas = int(tiempo / 3600)
	minutos = int(tiempo / 60) % 60
	segundos = int(tiempo) % 60
	$Interfaz/Temporizador.text = "%02d:%02d:%02d" % [horas, minutos, segundos]

func _inicializar() -> void:
	_obtenerLimiteMapa()
	_timer.start(3.0)

func _obtenerLimiteMapa() -> void:
	limite_mapa = Rect2(
		$LimiteIzquierda/CollisionShape2D.global_position.x,
		$LimiteArriba/CollisionShape2D.global_position.y,
		$LimiteDerecha/CollisionShape2D.global_position.x - $LimiteIzquierda/CollisionShape2D.global_position.x,
		$LimiteAbajo/CollisionShape2D.global_position.y - $LimiteArriba/CollisionShape2D.global_position.y
	)

func _iniciar_spawner() -> void:
	_rng.randomize()
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_spawn_enemy)

func _schedule_next() -> void:
	_timer.start(_rng.randf_range(min_interval, max_interval))

func _spawn_enemy() -> void:
	if get_tree().get_nodes_in_group("Enemigo").size() < max_enemigos:
		var enemy := Enemigo.new()
		enemy.global_position = _spawn_fuera_area()
		add_child(enemy)
	_schedule_next()

func _spawn_fuera_area() -> Vector2:
	var zona_prohibida := Rect2(
		$Personaje.global_position - $Personaje.get_node("SpawnArea").get_child(0).shape.size / 2.0 - Vector2(margen, margen),
		$Personaje.get_node("SpawnArea").get_child(0).shape.size + Vector2(margen, margen) * 2.0
	)
	var zona_spawn := zona_prohibida.grow(500.0).intersection(limite_mapa)
	if !zona_spawn.has_area():
		return $Personaje.global_position
	var punto := Vector2.ZERO
	while zona_prohibida.has_point(punto) or punto == Vector2.ZERO:
		punto = Vector2(
			_rng.randf_range(zona_spawn.position.x, zona_spawn.end.x),
			_rng.randf_range(zona_spawn.position.y, zona_spawn.end.y)
		)
	return punto
