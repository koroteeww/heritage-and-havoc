extends GutTest

const MusicScript := preload("res://autoload/music_player.gd")
const FIXTURES := "res://tests/fixtures/music"


func test_tracks_for_picks_only_matching_context():
	var race := MusicScript.tracks_for("race", FIXTURES)
	assert_eq(race.size(), 2)
	for t in race:
		assert_string_contains(t.get_file(), "race_")


func test_tracks_for_missing_context_is_empty():
	assert_eq(MusicScript.tracks_for("derby", FIXTURES).size(), 0)


func test_missing_folder_is_empty():
	assert_eq(MusicScript.tracks_for("race", "res://does_not_exist").size(), 0)


func test_switching_to_a_context_with_no_files_drops_the_playlist():
	var m = MusicScript.new()
	add_child_autofree(m)
	m._playlist = MusicScript.tracks_for("race", FIXTURES)
	m._start_track(m._playlist[0])
	m.play_context("nothing_here")
	assert_eq(m.context, "nothing_here")
	assert_true(m._playlist.is_empty(), "no track from the old context keeps playing in the new one")


func test_same_track_is_not_restarted_twice():
	var m = MusicScript.new()
	add_child_autofree(m)
	m._playlist = MusicScript.tracks_for("race", FIXTURES)
	m._start_track(m._playlist[0])
	var first: AudioStreamPlayer = m._current()
	m._start_track(m._playlist[0])
	assert_eq(m._current(), first, "starting the same track again must not crossfade into a second copy")
