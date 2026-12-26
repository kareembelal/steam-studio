extends TestRunnerBase
## Headless unit tests for BaseSim deterministic contract (SH-02).


class DummySim:
	extends BaseSim

	var counter: int = 0
	var inventory: Dictionary = {}

	func _init(p_seed: int = 12345) -> void:
		super(p_seed)
		proto_id = "dummy_sim"

	func apply_command(cmd: Dictionary) -> Dictionary:
		var action: String = str(cmd.get("action", ""))
		if action == "ADD":
			push_undo_snapshot(serialize_to_dict())
			var key: String = str(cmd.get("key", "a"))
			var delta: int = int(cmd.get("delta", 1))
			inventory[key] = int(inventory.get(key, 0)) + delta
			counter += rng.randi_range(1, 10)
			step_index += 1
			command_log.append(cmd.duplicate(true))
			return {"ok": true, "error_key": "", "events": [{"key": key, "delta": delta}]}
		return {"ok": false, "error_key": "ERR_UNKNOWN_CMD", "events": []}

	func get_state_dict() -> Dictionary:
		return {"counter": counter, "inventory": inventory.duplicate(true)}

	func apply_state_dict(state: Dictionary) -> bool:
		counter = int(state.get("counter", 0))
		inventory = (state.get("inventory", {}) as Dictionary).duplicate(true)
		return true


func _init() -> void:
	_test_deterministic_replay_and_hash_order_invariance()
	_test_undo_ring_buffer_bound()
	_test_zero_scenetree_deps_in_source()
	finish_suite("SH-02 test_base_sim")


func _test_deterministic_replay_and_hash_order_invariance() -> void:
	var sim_a: DummySim = DummySim.new(777)
	var sim_b: DummySim = DummySim.new(777)
	sim_a.apply_command({"action": "ADD", "key": "alpha", "delta": 3})
	sim_a.apply_command({"action": "ADD", "key": "beta", "delta": 5})

	# Insert keys in reverse order into sim_b's inventory via direct state load
	sim_b.apply_command({"action": "ADD", "key": "beta", "delta": 5})
	sim_b.apply_command({"action": "ADD", "key": "alpha", "delta": 3})
	assert_eq(
		sim_a.compute_state_hash(),
		sim_b.compute_state_hash(),
		"Canonical SHA-256 hash is invariant to Dictionary insertion order"
	)

	var hash_before_undo: String = sim_a.compute_state_hash()
	sim_a.apply_command({"action": "ADD", "key": "gamma", "delta": 9})
	assert_ne(sim_a.compute_state_hash(), hash_before_undo, "State hash changes after command")
	assert_true(sim_a.undo_last(), "undo_last succeeds")
	assert_eq(
		sim_a.compute_state_hash(),
		hash_before_undo,
		"undo_last restores bit-identical state & RNG hash"
	)


func _test_undo_ring_buffer_bound() -> void:
	var sim: DummySim = DummySim.new(42)
	for i: int in range(130):
		sim.apply_command({"action": "ADD", "key": "x", "delta": 1})
	assert_eq(sim.undo_stack.size(), BaseSim.MAX_UNDO_STACK, "undo_stack caps at 100 entries")


func _test_zero_scenetree_deps_in_source() -> void:
	var src: String = FileAccess.get_file_as_string("res://sim_interface.gd")
	var banned: PackedStringArray = PackedStringArray(
		["Node2D", "Control", "TileMapLayer", "SceneTree", "Input.", "Time.", "randi(", "randf("]
	)
	for token: String in banned:
		assert_false(src.contains(token), "sim_interface.gd must not reference " + token)
