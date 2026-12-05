extends GutTest


func test_format_time_rolls_over_to_the_next_minute():
	assert_eq(RaceUtil.format_time(59.999), "1:00.00")


func test_format_time_zero_and_typical():
	assert_eq(RaceUtil.format_time(0.0), "0:00.00")
	assert_eq(RaceUtil.format_time(83.456), "1:23.46")


func test_format_time_placeholder_for_negative_and_infinite():
	assert_eq(RaceUtil.format_time(-1.0), "--")
	assert_eq(RaceUtil.format_time(INF), "--")
