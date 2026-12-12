class_name MerchantWagon
extends Node3D

var game: Node = null
var stay_timer: float = 75.0
var trades_done: int = 0
var _visual: Node3D = null
var _anim_t: float = 0.0

func setup(p_game: Node, world_pos: Vector3) -> void:
	game = p_game
	global_position = world_pos
	stay_timer = 75.0
	_visual = MeshFactory.create_merchant_wagon()
	add_child(_visual)

func tick_merchant(delta: float) -> bool:
	_anim_t += delta * 3.0
	stay_timer -= delta
	if _visual != null:
		_visual.position.y = sin(_anim_t) * 0.025
	return stay_timer <= 0.0

func get_title() -> String:
	return "Fahrender Händler (Planwagen)"

func get_inspector_text() -> String:
	return (
		"Fahrender Händler – Reist ab in %ds\n" % int(ceil(maxf(0.0, stay_timer))) +
		"Klicke unten ein Handels-Symbol:\n" +
		"• [Brot-Handel]: 12 Holz -> +16 Brot & +1 Runenstein\n" +
		"• [Waffen-Handel]: 12 Stein -> +1 Schwert & +2 Kriegsbögen\n" +
		"• [Runen-Tausch]: 1 Runenstein -> +18 Holz, +14 Stein & +15 Nahrung"
	)
