extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		printerr("사용법: validate.gd -- <character.json> <animation.json> <review.json>")
		quit(2)
		return
	var validator_script: Script = load(get_script().resource_path.get_base_dir().path_join("asset_validator.gd"))
	var result: Dictionary = validator_script.validate(args[0], args[1], args[2])
	if result.ok:
		print("PASS: PNG, 32 frames, manifests, hashes, review and distribution gate")
		quit(0)
		return
	for error in result.errors:
		printerr("FAIL: " + error)
	quit(1)
