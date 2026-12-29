///|
test "JSON status reflects every hole even when none of the samples cross a defect" {
  let header = "hole,depth_m,kind,label,from_m,to_m\n"
  let a = header + "A,1,rock,sand,0,1\n"
  let b = a + "B,1,rock,silt,0,0.8\n"
  assert_true(analyze(a).contains("\"status\":\"ok\""))
  assert_true(analyze(b).contains("\"status\":\"review\""))
  assert_true(analyze(b + "C,1,rock,silt,1,0").contains("\"holes\":[]"))
  assert_true(analyze("").contains("\"status\":\"invalid\""))
}
