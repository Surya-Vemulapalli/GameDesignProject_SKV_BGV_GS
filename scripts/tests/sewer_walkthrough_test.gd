extends SceneTree
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 Engine.time_scale = 4.0
 Engine.physics_ticks_per_second = 240
 var state = root.get_node("GameState")
 state.reset()
 state.set_flag("jorgan_sewer_explained")
 state.set_flag("recruited_elementa")
 state.set_flag("recruited_torchy")
 change_scene_to_file("res://scenes/Sewer.tscn")
 await create_timer(0.3).timeout
 for level in range(1, 6):
  var scene = current_scene
  scene.get_node("Encounters").set_physics_process(false)
  var p = get_first_node_in_group("player")
  var ladder = scene.get_node("Ladders/LadderDown")
  Input.action_press("ui_right")
  for i in 140:
   await create_timer(0.1).timeout
   if ladder._player != null:
    break
  Input.action_release("ui_right")
  assert(ladder._player != null, "Cannot reach downward ladder in level %d; player at %s" % [level, p.position])
  Input.action_press("ui_down")
  ladder._physics_process(0.0)
  await create_timer(0.2).timeout
  Input.action_release("ui_down")
  assert(current_scene != scene)
  print("PASS: walked through sewer level ", level)
 var story = current_scene.get_node("Story")
 var player = get_first_node_in_group("player")
 var followers = root.get_node("PartyFollowers")
 var waited_for_followers = false
 Input.action_press("ui_right")
 for i in 140:
  await create_timer(0.1).timeout
  if player.is_on_floor() and player.position.y > 540 and not followers.sewer_companions_at_ground(current_scene.get_node("Kids/Son").position.y):
   assert(not story.busy)
   waited_for_followers = true
  if story.busy:
   break
 Input.action_release("ui_right")
 assert(story.busy)
 assert(waited_for_followers)
 assert(followers.sewer_companions_at_ground(current_scene.get_node("Kids/Son").position.y))
 print("PASS: all six sewer rooms traversable and rescue waits for all three party members")
 quit()
