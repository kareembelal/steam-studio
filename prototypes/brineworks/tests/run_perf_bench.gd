extends TestRunnerBase
## P1-07 Performance Benchmark: 36x36 saturated island x 5000 ticks (mean < 2.5ms, p99 < 4.0ms).


func _initialize() -> void:
	var grid_dim: int = 36
	var total_ticks: int = 5000
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--grid="):
			grid_dim = maxi(16, int(arg.substr(7)))
		elif arg.begins_with("--ticks="):
			total_ticks = maxi(100, int(arg.substr(8)))

	print(
		"=== BRINEWORKS Perf Bench (grid=%dx%d, ticks=%d) ===" % [grid_dim, grid_dim, total_ticks]
	)
	var sim: BrineSim = _build_saturated_island(grid_dim)
	# Keep simulation running continuously across all 5000 ticks for realistic peak stress
	var tick_times_ms: Array[float] = []
	tick_times_ms.resize(total_ticks)

	var total_us: int = 0
	for t: int in range(total_ticks):
		if sim.state.outcome != BrineTypes.Outcome.PLAYING:
			sim.state.outcome = BrineTypes.Outcome.PLAYING
			sim.state.floodgate_delivered = 0
			sim.state.dome_integrity = 100
			sim.state.cycle = 1 + (t / BrineTypes.TICKS_PER_CYCLE) % 14
		var t0: int = Time.get_ticks_usec()
		sim.step_tick()
		var dt_us: int = Time.get_ticks_usec() - t0
		total_us += dt_us
		tick_times_ms[t] = float(dt_us) / 1000.0

	var mean_ms: float = (float(total_us) / 1000.0) / float(total_ticks)
	tick_times_ms.sort()
	var p99_idx: int = clampi(int(ceil(float(total_ticks) * 0.99)) - 1, 0, total_ticks - 1)
	var p99_ms: float = tick_times_ms[p99_idx]
	var rss_mb: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	print(
		(
			(
				"[Perf Summary] Machines=%d | Pipes=%d | mean_tick_ms=%.4f | p99_tick_ms=%.4f"
				+ " | static_mem_mb=%.2f"
			)
			% [
				sim.state.machines.size(),
				sim.state.pipes.size(),
				mean_ms,
				p99_ms,
				rss_mb,
			]
		)
	)
	assert_lt(mean_ms, 2.5, "Mean tick time on 36x36 saturated island < 2.5 ms")
	assert_lt(p99_ms, 4.0, "p99 tick time on 36x36 saturated island < 4.0 ms")
	assert_lt(rss_mb, 180.0, "Static memory usage < 180 MB")
	finish_suite("brineworks_perf_bench")


func _build_saturated_island(dim: int) -> BrineSim:
	var sim: BrineSim = BrineSim.new(8888)
	sim.state.init_empty(dim, dim, BrineTypes.TileElev.HIGH)
	for y: int in range(dim):
		sim.state.set_elev(Vector2i(0, y), BrineTypes.TileElev.SEA)
		sim.state.set_elev(Vector2i(1, y), BrineTypes.TileElev.SEA)
		sim.state.set_elev(Vector2i(dim - 1, y), BrineTypes.TileElev.SHOAL)

	# Place Dome & Floodgate on east side
	var dome_rec: Dictionary = sim.state.create_machine_record(
		1, BrineTypes.MachineKind.DOME, Vector2i(dim - 3, dim / 2)
	)
	sim.state.machines[1] = dome_rec
	sim.state.machine_at[Vector2i(dim - 3, dim / 2)] = 1

	var gate_rec: Dictionary = sim.state.create_machine_record(
		2, BrineTypes.MachineKind.FLOODGATE, Vector2i(dim - 3, dim / 2 + 2)
	)
	sim.state.machines[2] = gate_rec
	sim.state.machine_at[Vector2i(dim - 3, dim / 2 + 2)] = 2
	sim.state.next_machine_id = 3

	# Populate 8 full parallel production chains across rows for heavy pipe + machine load
	for band: int in range(8):
		var y: int = 2 + band * 4
		if y + 2 >= dim:
			break
		sim.apply_command(
			{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.PUMP, "x": 1, "y": y}
		)
		sim.apply_command(
			{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.STILL, "x": 6, "y": y}
		)
		sim.apply_command(
			{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.EVAPORATOR, "x": 12, "y": y}
		)
		sim.apply_command(
			{
				"type": "PLACE_MACHINE",
				"kind": BrineTypes.MachineKind.DREDGER,
				"x": dim - 1,
				"y": y + 1
			}
		)
		sim.apply_command(
			{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.KILN, "x": 18, "y": y}
		)
		var pts: Array = []
		for x: int in range(2, dim - 2):
			if not sim.state.machine_at.has(Vector2i(x, y)):
				pts.append([x, y])
			pts.append([x, y + 1])
		sim.apply_command({"type": "PLACE_PIPE_PATH", "points": pts})

	# Connect vertical bus at x = dim - 4 linking all bands to Dome & Floodgate
	var bus: Array = []
	for y: int in range(2, dim - 2):
		bus.append([dim - 4, y])
	sim.apply_command({"type": "PLACE_PIPE_PATH", "points": bus})
	return sim
