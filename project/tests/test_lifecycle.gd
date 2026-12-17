extends TestCase
## Creating and freeing VMs must not break other VMs or the process's output streams.


func test_other_vm_survives_freeing_one() -> void:
	var a := make_vm()
	var b := make_vm()
	a.watch_global_int("gi")
	a.run_code("global int gi; 7 => gi; while (true) { 10::ms => now; }")
	b.free()
	await tree.process_frame
	var ok := await wait_until(func(): return a.get_global_int("gi") == 7)
	assert_true(ok, "surviving VM should keep working, got %s" % a.get_global_int("gi"))


func test_create_and_free_many_vms() -> void:
	for i in 5:
		var vm := make_vm()
		assert_eq(vm.run_code("while (true) { 10::ms => now; }"), true)
		vm.free()
		await tree.process_frame
	assert_true(true)
