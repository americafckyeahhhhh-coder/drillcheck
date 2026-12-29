///|
let headings = "hole,depth_m,kind,label,from_m,to_m\n"

///|
test "quoted commas, escaped quotes, CRLF, BOM, Chinese aliases and reordered columns" {
  let source = "\u{FEFF}孔号,名称,类别,终孔深度,止深,起深\r\n甲,\"砂,砾\"\"岩\",分层,3.25,3.25,0\r\n甲,A,取样,3.250,3.25,2"
  let h = @drillcheck.audit_csv(source).unwrap()[0]
  assert_eq(h.hole, "甲")
  assert_eq(h.samples[0].coverage.clear_mm, 1250)
  assert_eq(h.samples[0].line, 3)
  assert_eq(h.spans[0].layers[0].label, "砂,砾\"岩")
}

///|
test "empty, duplicated, unknown and wrong-width headers fail clearly" {
  for
    text in [
      "", "hole,depth_m,kind,label,from_m,end\n", "hole,depth_m,kind,label,from_m\n",
      "hole,孔号,kind,label,from_m,to_m\n", headings,
    ] {
    assert_true(@drillcheck.audit_csv(text) is Err(_))
  }
  let problems = @drillcheck.audit_csv(
    headings + "K,5,rock,silt,0,1\nK,5,sample,S1,1",
  ).unwrap_err()
  assert_eq(problems[0].line, 3)
  assert_eq(problems[0].code, "column_count")
}

///|
test "bad cells are reported by line and field with no partial report" {
  let errors = @drillcheck.audit_csv(
    headings + "A,5,rock,sand,0,5\nB,2,unknown,泥岩,,1.0004\nC,?,sample,1,0,1",
  ).unwrap_err()
  assert_eq(errors.map(e => (e.line, e.field)), [
    (3, "from_m"),
    (3, "to_m"),
    (3, "kind"),
    (4, "depth_m"),
  ])
}

///|
test "preserve physical line numbers after blank lines and multiline cells" {
  let text = headings + "\nA,2,rock,\"fine\nsand\",0,2\nA,2,sample,S1,0,1.8"
  let hole = @drillcheck.audit_csv(text).unwrap()[0]
  assert_eq(hole.spans[0].layers[0].line, 3)
  assert_eq(hole.samples[0].line, 5)
}

///|
test "refuse malformed quote and holes extending beyond the end" {
  let q = @drillcheck.audit_csv(headings + "A,2,rock,\"sand,0,2\n").unwrap_err()
  assert_eq(q[0].code, "bad_quotes")
  let r = @drillcheck.audit_csv(headings + "A,2,rock,泥岩,0,2.001").unwrap_err()
  assert_eq((r[0].line, r[0].code), (2, "past_end"))
}
