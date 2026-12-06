extends GutTest
## Car select shows where the current car sits in the roster.


func _screen() -> Node:
	var path := "res://ui/car_select.tscn"
	var s: Node = load(path).instantiate() if ResourceLoader.exists(path) else load("res://ui/car_select.gd").new()
	add_child_autofree(s)
	return s


func test_shows_position_in_the_roster_and_follows_changes():
	var s := _screen()
	var total: int = s.ids.size()
	assert_eq(s.count_label.text, "%d / %d" % [s.index + 1, total])
	s._change(1)
	assert_eq(s.count_label.text, "%d / %d" % [s.index + 1, total])
	s._change(-1)
	s._change(-1)
	assert_eq(s.count_label.text, "%d / %d" % [s.index + 1, total])
