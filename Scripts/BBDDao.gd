extends Node

var db

func inicializar(instancia_db) -> void:
	db = instancia_db

func obtenerJugadores(orden: String, limite: int, offset: int) -> Array:
	var sql = "SELECT nombre FROM Jugador ORDER BY TRIM(nombre) COLLATE NOCASE %s LIMIT %d OFFSET %d;" % [
		orden, 
		limite, 
		offset
	]
	
	db.query(sql)
	return db.query_result

func actualizarNombreJugador(nombre_nuevo: String, nombre_antiguo: String) -> bool:
	var exito = false
	
	if db:
		Acciones.guardandoDatos = true
		db.query("BEGIN TRANSACTION;")
		
		var sql = "UPDATE Jugador SET nombre = '%s' WHERE nombre = '%s';" % [nombre_nuevo, nombre_antiguo]
		
		if db.query(sql):
			db.query("COMMIT;")
			Acciones.actualizarNombreEnPartida(nombre_antiguo, nombre_nuevo)
			Acciones.guardarDB()
			exito = true
		else:
			db.query("ROLLBACK;")
		Acciones.guardandoDatos = false
	return exito

func obtenerHistorial(filtro: String, columna: String, orden: String, limite: int, offset: int) -> Array:
	var orden_secundario = ""
	if columna != "fecha":
		orden_secundario = ", fecha DESC"
	
	var sql = "SELECT nombreJugador, personajeUtilizado, puntuacion, duracion, fecha 
	           FROM Historial %s 
	           ORDER BY %s COLLATE NOCASE %s%s 
			   LIMIT %d OFFSET %d;" % [
		filtro, 
		columna, 
		orden, 
		orden_secundario, 
		limite, 
		offset
	]
	
	db.query(sql)
	return db.query_result

func eliminarJugador(nombre: String) -> bool:
	var exito = false
	
	if db:
		Acciones.guardandoDatos = true
		db.query("BEGIN TRANSACTION;")
		
		var sql = "DELETE FROM Jugador WHERE nombre = '%s';" % nombre
		
		if db.query(sql):
			db.query("COMMIT;")
			Acciones.guardarDB()
			exito = true
		else:
			db.query("ROLLBACK;")
		Acciones.guardandoDatos = false
	return exito

func contarRegistros(tabla: String, filtro: String = "") -> int:
	var total = 0
	
	if db:
		var sql = "SELECT COUNT(*) as total FROM %s %s;" % [tabla, filtro]
		db.query(sql)
		
		var res = db.query_result
		if res and res.size() > 0:
			total = int(res[0]["total"])
	return total

func existeJugador(nombre: String) -> bool:
	var existe = false
	
	if db:
		db.query("SELECT nombre FROM Jugador WHERE nombre = '%s' COLLATE NOCASE;" % nombre)
		if db.query_result.size() > 0:
			existe = true
	return existe

func obtenerNombres() -> Array:
	var query = "SELECT nombre FROM Jugador ORDER BY nombre ASC;"
	db.query(query)
	return db.query_result

func insertarJugador(nombre: String) -> void:
	if db:
		Acciones.guardandoDatos = true
		db.query("BEGIN TRANSACTION;")
		
		var sql = "INSERT OR IGNORE INTO Jugador (nombre) VALUES ('%s');" % nombre
		if db.query(sql):
			db.query("COMMIT;")
			Acciones.guardarDB()
		else:
			db.query("ROLLBACK;")
		Acciones.guardandoDatos = false

func insertarPartidaFinalizada(nombre: String, personaje: String, puntuacion: int, duracion: String) -> void:
	if db:
		Acciones.guardandoDatos = true
		db.query("BEGIN TRANSACTION;")
		var fecha := Time.get_date_string_from_system()
		var sql := """
			INSERT INTO Historial (nombreJugador, personajeUtilizado, puntuacion, duracion, fecha)
			VALUES ('%s', '%s', %d, '%s', '%s')
		""" % [nombre, personaje, puntuacion, duracion, fecha]
		if db.query(sql):
			db.query("COMMIT")
			Acciones.guardarDB()
		else:
			db.query("ROLLBACK;")
		Acciones.guardandoDatos = false
