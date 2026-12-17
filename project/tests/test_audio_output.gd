extends TestCase
## Output routing: player i receives ChucK channels 2i and 2i+1.

const TONE_ON_CHAN := "SinOsc s => dac.chan(%d); 0.5 => s.gain; while (true) { 10::ms => now; }"


func test_peak_is_zero_when_silent() -> void:
	var vm := make_vm_with_players(2)
	vm.run_code("while (true) { 10::ms => now; }")
	await tree.create_timer(0.3).timeout
	assert_almost_eq(vm.get_output_peak(0), 0.0, 0.0001, "silent player 0")
	assert_almost_eq(vm.get_output_peak(1), 0.0, 0.0001, "silent player 1")


func test_single_player_still_works() -> void:
	var vm := make_vm()  # legacy single-player path
	vm.run_code("SinOsc s => dac; 0.5 => s.gain; while (true) { 10::ms => now; }")
	var ok := await wait_until(func(): return vm.get_output_peak(0) > 0.1)
	assert_true(ok, "player 0 should hear the tone, peak %s" % vm.get_output_peak(0))


func test_second_player_receives_only_its_channels() -> void:
	var vm := make_vm_with_players(3)
	vm.run_code(TONE_ON_CHAN % 2)
	var ok := await wait_until(func(): return vm.get_output_peak(1) > 0.1)
	assert_true(ok, "player 1 should hear the tone, peak %s" % vm.get_output_peak(1))
	assert_almost_eq(vm.get_output_peak(0), 0.0, 0.0001, "player 0 stays silent")
	assert_almost_eq(vm.get_output_peak(2), 0.0, 0.0001, "player 2 stays silent")


func test_players_receive_independent_signals() -> void:
	var vm := make_vm_with_players(2)
	vm.run_code(TONE_ON_CHAN % 0)
	vm.run_code(TONE_ON_CHAN % 3)
	var ok := await wait_until(func(): return vm.get_output_peak(0) > 0.1 and vm.get_output_peak(1) > 0.1)
	assert_true(ok, "both players should hear their tone (%s, %s)" % [vm.get_output_peak(0), vm.get_output_peak(1)])


func test_players_property_round_trip() -> void:
	var vm := make_vm_with_players(2)
	assert_eq(vm.audio_stream_players.size(), 2)
	assert_eq(vm.get_audio_stream_player(), vm.audio_stream_players[0], "player 0 is the single-player")


func test_freed_player_does_not_crash() -> void:
	var vm := make_vm_with_players(2)
	vm.run_code(TONE_ON_CHAN % 2)
	assert_true(await wait_until(func(): return vm.get_output_peak(1) > 0.1), "tone arrives before the free")
	vm.audio_stream_players[1].free()
	await tree.create_timer(0.3).timeout
	assert_true(is_instance_valid(vm), "vm survives a freed player")


func test_peak_out_of_range_is_zero() -> void:
	var vm := make_vm_with_players(1)
	assert_almost_eq(vm.get_output_peak(5), 0.0)
	assert_almost_eq(vm.get_output_peak(-1), 0.0)
