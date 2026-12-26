extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
 var main=load("res://scripts/main.gd").new()
 # Main is deliberately detached like a world during the mobile build.
 # No canvas or shader exists yet. This previously accessed screens.size.
 main._blob(.016)
 if main.screens!=null or main.blob_mat!=null:
  push_error("unexpected pre-registration UI artifacts");main.free();quit(1);return
 var screen:=Control.new()
 main.screens=screen;main.add_child(screen)
 main._blob(.016) # canvas exists but shader has not yet been initialized
 main.blob_mat=ShaderMaterial.new()
 var shader:=Shader.new();shader.code="shader_type canvas_item; uniform vec4 push;"
 main.blob_mat.shader=shader
 main.blob_push=Vector4.ONE
 main._blob(.1)
 if main.blob_push==Vector4.ONE:
  push_error("registered layout never updated");main.free();quit(1);return
 print("MOBILE STARTUP BLOB GUARD PASS 3/3: no canvas, no shader, then real initialized layout")
 main.free();quit(0)
