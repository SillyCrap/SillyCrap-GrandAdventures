extends SceneTree
func _initialize():call_deferred("run")
func same_mesh(a:ArrayMesh,b:ArrayMesh)->bool:
 return a.surface_get_arrays(0)==b.surface_get_arrays(0)
func count(a:ArrayMesh)->int:return a.surface_get_array_index_len(0)/3
func run():
 var a=load("res://assets/land/high_mountain.res");var b=load(OS.get_cmdline_user_args()[0]);var c:=0;var sum_a:=0;var sum_b:=0;var fail:=0
 for k in ["h","lies","maps","order","strewn","w","d","step","from"]:
  var same:bool=a.get(k)==b.get(k);print("SAME ",k," ",same);if not same:fail+=1
 for k in a.notes.keys():
  if k=="mouths":continue
  var same:bool=a.notes[k]==b.notes[k];print("SAME notes ",k," ",same);if not same:fail+=1
 for i in a.cells.size():
  for j in [0,1]:
   var orig:ArrayMesh=a.cells[i][j];var cand:ArrayMesh=b.cells[i][j]
   if same_mesh(orig,cand):continue
   c+=1;sum_a+=count(orig);sum_b+=count(cand);print("CHANGED cell ",i," mesh ",j," triangles ",count(orig),"->",count(cand)," bounds ",orig.get_aabb())
 print("MOUTH triangles ",count(a.notes.mouths),"->",count(b.notes.mouths));print("CHANGED ",c," surfaces, tris ",sum_a,"->",sum_b," +",sum_b-sum_a," non-geometry checks failed ",fail);quit(fail)
