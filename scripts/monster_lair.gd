class_name MonsterLair
extends Node3D

var game: Node = null
var grid_pos: Vector2i = Vector2i.ZERO
var hp: float = 175.0
var max_hp: float = 175.0
var is_dying: bool = false
var raid_marked: bool = false

var _visual: Node3D = null
var _marker: Node3D = null
var _hp_bar: Dictionary = {}

func setup(p_game: Node, cell: Vector2i, world_pos: Vector3) -> void:
	game = p_game
	grid_pos = cell
	global_position = world_pos
	max_hp = 175.0
	hp = max_hp
	_visual = MeshFactory.create_monster_lair()
	add_child(_visual)
	_hp_bar = MeshFactory.add_hp_bar(self, 2.25, 0.95)

func set_raid_marked(marked: bool) -> void:
	raid_marked = marked
	if marked and _marker == null:
		_marker = MeshFactory.create_job_marker(GameData.JobType.HUNT_ANIMAL)
		add_child(_marker)
	elif not marked and _marker != null:
		_marker.queue_free()
		_marker = null

func take_damage(amount: float) -> void:
	if is_dying:
		return
	hp -= amount
	MeshFactory.update_hp_bar(_hp_bar, hp, max_hp)
	if hp <= 0.0:
		is_dying = true
		if game != null:
			game.on_monster_lair_destroyed(self)

func get_title() -> String:
	return "Monsterlager am Kartenrand"

func get_inspector_text() -> String:
	var st := "Stoßtrupp greift an!" if raid_marked else "Verstärkt Nachtwellen (+2 Angreifer)!"
	return (
		"Monsterlager\nZustand: %d / %d TP\nStatus: %s\n" % [int(ceil(hp)), int(max_hp), st] +
		"Beute bei Zerstörung: +2 Runensteine, +12 Holz & +6 Eisenerz!"
	)
