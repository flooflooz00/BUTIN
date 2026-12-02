extends "res://tools/trailer/trailer.gd"
## « Regarde » la bande-annonce image par image et signale ce qui cloche :
## - un objet de butin qui tourne ou bouge tout seul (sans que la mise en scène y touche) ;
## - la charge du chariot élévateur qui tombe ;
## - un personnage qui traverse un mur ou un meuble.
## Usage : Godot --path <projet> -s res://tools/trailer/analyse.gd  (avec une fenêtre, comme le tournage)

var _reported := {}
var _prev_actor := {}
var _start := {}
var problems := 0
## Depuis combien de temps chaque objet tourne (un petit tressaut en se posant ne compte pas).
var _spin_time := {}


func _report(key: String, text: String) -> void:
	if _reported.has(key):
		return
	_reported[key] = true
	problems += 1
	print("  [plan %d, %.1f s] %s" % [shot, clock, text])


func _process(delta: float) -> bool:
	var before := shot
	var result := super._process(delta)
	if shot != before:
		_prev_actor.clear()
		_start.clear()
		if shot < shots.size():
			print("--- plan %d" % shot)
		else:
			print("=== analyse terminée : %d problème(s) ===" % problems)
		return result
	if scene == null or not is_instance_valid(scene) or scene.get("level") == null:
		return result
	var level: Node = scene.level
	var held_items := []
	for a in actors:
		if a["held"]:
			held_items.append(a["held"])
	# 1. Le butin qui tourne ou glisse tout seul (après la première demi-seconde).
	for item in level.loot_items():
		if not _start.has(item):
			_start[item] = item.global_transform
		if clock < 0.5 or item in held_items or item.freeze or item.get("stowed") or item.get("kind") == "nitro":
			continue
		if level.get("forklift") and level.forklift.load_item == item:
			continue
		if level.get("crane") and level.crane.load_body == item:
			continue
		_spin_time[item] = _spin_time.get(item, 0.0) + delta if item.angular_velocity.length() > 1.5 else 0.0
		if _spin_time[item] > 0.4:
			_report("tourne_%d" % item.loot_index, "%s tourne sur lui-même (%.1f rad/s)" % [item.item_name, item.angular_velocity.length()])
	# 2. La charge du chariot élévateur (tombée, ou qui ne suit plus les fourches).
	if level.get("forklift") and level.forklift.load_item:
		var lift = level.forklift
		var gap: Vector3 = lift.load_item.global_position - lift.call("_fork_point")
		if Vector2(gap.x, gap.z).length() > 0.6 or gap.y < 0.0 or gap.y > 1.2:
			_report("chariot_ecart", "la charge n'est plus sur les fourches (écart %s)" % gap.snapped(Vector3.ONE * 0.1))
	# 2 bis. Ce qui pend à la grue ne passe pas dans ses pieds.
	if level.get("crane") and level.crane.load_body:
		var crane = level.crane
		var body: Node3D = crane.load_body
		var half := 3.03 if body.get("SIZE") != null else 0.6
		for rail_z in [crane.area.position.y - 1.6, crane.area.end.y + 1.6]:
			if absf(body.global_position.z - rail_z) < half + 0.25:
				_report("grue_pied", "la charge de la grue passe dans un pied de la grue (z %.1f)" % body.global_position.z)
	if level.get("forklift") and level.forklift.has_meta("charge_vue") and level.forklift.load_item == null:
		_report("chariot", "la charge du chariot élévateur est tombée")
	if level.get("forklift") and level.forklift.load_item:
		level.forklift.set_meta("charge_vue", true)
	# 2 ter. Les lasers allumés qu'un personnage traverse (debout : jusqu'à 1,8 m ; accroupi : 1 m).
	for laser in level.get_children():
		if laser.get("blink_period") == null or not laser.call("is_on"):
			continue
		var from: Vector3 = laser.get("_from")
		var to: Vector3 = laser.get("_to")
		for a in actors:
			var rig: Node3D = a["rig"]
			var top := 1.0 if a["crouch"] else 1.8
			if from.y > top:
				continue
			var p := rig.global_position
			var closest := Geometry3D.get_closest_point_to_segment(Vector3(p.x, from.y, p.z), from, to)
			if Vector2(closest.x - p.x, closest.z - p.z).length() < 0.3:
				_report("laser_%d_%d" % [laser.get_instance_id(), rig.get_instance_id()], "un personnage traverse un laser allumé (à %.2f m)" % from.y)
	# 3. Les personnages qui traversent un mur ou un meuble.
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	for a in actors:
		var rig: Node3D = a["rig"]
		var pos := rig.global_position
		if _prev_actor.has(rig):
			var prev: Vector3 = _prev_actor[rig]
			for h in [0.35, 0.9]:
				var query := PhysicsRayQueryParameters3D.create(prev + Vector3.UP * h, pos + Vector3.UP * h)
				query.collision_mask = 1
				var hit := space.intersect_ray(query)
				if not hit.is_empty() and hit["collider"] is StaticBody3D and prev.distance_to(pos) > 0.001:
					_report("traverse_%d" % rig.get_instance_id(), "un personnage traverse %s (vers %s)" % [
						(hit["collider"] as Node).name, (hit["position"] as Vector3).snapped(Vector3.ONE * 0.1)])
		_prev_actor[rig] = pos
	return result
