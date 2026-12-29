///|
test "budget includes source multiplicity, not only the number of spans" {
  let rows = [rock(2, 0, 1000), rock(3, 0, 1000), rock(4, 0, 1000)]
  assert_eq(audit(rows, work_limit=3).unwrap_err()[0].code, "work_limit")
  assert_eq(audit(rows, work_limit=4).unwrap()[0].coverage.overlap_mm, 1000)
  assert_true(audit(rows, work_limit=-1) is Err(_))
}

///|
test "bound both the input and individual UTF-8 fields before reporting" {
  let header = "hole,depth_m,kind,label,from_m,to_m\n"
  let large = "砂".repeat(171)
  let input = header + "K,1,rock,\{large},0,1"
  assert_eq(parse_csv(input).unwrap_err()[0].code, "csv_limit")
  assert_eq(parse_csv("a".repeat(4000001)).unwrap_err()[0].code, "csv_limit")
  let at_limit = "x".repeat(512)
  let row = header + "K,1,rock,\{at_limit},0,1"
  assert_eq(parse_csv(row).unwrap()[0].label.length(), 512)
}

///|
test "preserve parser locations even for errors only reachable at the byte boundary" {
  let p = csv_problem(@mooncsv.InvalidUtf8(line=17, field=4))
  assert_eq((p.code, p.line), ("invalid_utf8", 17))
  assert_eq(csv_problem(@mooncsv.InvalidDialect("x")).code, "bad_csv")
}
