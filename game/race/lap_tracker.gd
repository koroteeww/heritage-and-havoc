class_name LapTracker
extends RefCounted
## Lap and checkpoint state for one car, driven only by its offset along the
## track curve. Checkpoints must be crossed forwards and in order; the start
## line is checkpoint 0. The first crossing of the start line begins lap 1.

signal lap_completed(lap: int, lap_time: float)
signal checkpoint_missed
signal finished(total_time: float)

var track_length := 1.0
var checkpoint_offsets: PackedFloat32Array = []  ## index 0 is the start line
var laps_to_finish := 3

var completed_laps := 0
var next_checkpoint := 0
var started := false
var is_finished := false
var finish_time := 0.0
var best_lap := INF
var lap_start_time := 0.0
var last_offset := -1.0
## Forward distance driven since the first start-line crossing (for ordering).
var race_distance := 0.0


func setup(length: float, cps: PackedFloat32Array, laps: int, start_offset: float) -> void:
	track_length = length
	checkpoint_offsets = cps
	laps_to_finish = laps
	last_offset = start_offset


## Signed shortest distance from a to b along the loop.
func loop_delta(a: float, b: float) -> float:
	var d := fposmod(b - a, track_length)
	if d > track_length * 0.5:
		d -= track_length
	return d


## Feed the car's current curve offset and race time each physics step.
func update(offset: float, race_time: float) -> void:
	if last_offset < 0.0:
		last_offset = offset
		return
	var delta := loop_delta(last_offset, offset)
	if started and not is_finished:
		race_distance += delta
	if delta > 0.0:
		_check_crossings(last_offset, delta, race_time)
	last_offset = offset


func _check_crossings(from: float, delta: float, race_time: float) -> void:
	for i in checkpoint_offsets.size():
		var to_cp := fposmod(checkpoint_offsets[i] - from, track_length)
		if to_cp <= 0.0 or to_cp > delta:
			continue
		_crossed(i, race_time)


func _crossed(index: int, race_time: float) -> void:
	if is_finished:
		return
	if index != next_checkpoint:
		# Crossing a later checkpoint means one was skipped; it does not count.
		# Re-crossing the one just passed (after backing over it) is no miss, and
		# before the first start-line crossing (cars on the grid) nothing counts.
		var just_passed := posmod(next_checkpoint - 1, checkpoint_offsets.size())
		if started and index != just_passed:
			checkpoint_missed.emit()
		return
	if index == 0:
		if not started:
			started = true
			lap_start_time = race_time
			race_distance = 0.0
		else:
			_finish_lap(race_time)
	next_checkpoint = (index + 1) % checkpoint_offsets.size()


func _finish_lap(race_time: float) -> void:
	completed_laps += 1
	var lap_time := race_time - lap_start_time
	best_lap = minf(best_lap, lap_time)
	lap_start_time = race_time
	lap_completed.emit(completed_laps, lap_time)
	if completed_laps >= laps_to_finish:
		is_finished = true
		finish_time = race_time
		finished.emit(race_time)


## Lap number to show in the HUD, never above the total.
func display_lap() -> int:
	return clampi(completed_laps + 1, 1, laps_to_finish)


## Sort key: higher is further ahead.
func progress_key() -> float:
	if is_finished:
		return 1.0e9 - finish_time
	if started:
		return race_distance
	return loop_delta(checkpoint_offsets[0], last_offset)
