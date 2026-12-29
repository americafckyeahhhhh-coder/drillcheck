///|
fn row(line : Int32, start : Int32, end : Int32) -> @drillcheck.Interval {
  {
    line,
    hole: "A",
    depth_mm: 5000,
    kind: Rock,
    label: "sand",
    from_mm: start,
    to_mm: end,
  }
}

///|
test "reject invalid ranges, overflow and identity problems together" {
  let r = row(3, 3000, 6000)
  let problems = @drillcheck.validate([
    row(2, -1, 100),
    r,
    { ..r, depth_mm: 6000, hole: "A", label: "", },
    row(7, 3, 3),
  ])
  assert_eq(problems.map(p => p.code), [
    "invalid_range", "past_end", "invalid_line", "invalid_label", "depth_mismatch",
    "invalid_range",
  ])
  assert_eq(problems[4].other_line, Some(2))
}

///|
test "sample identifiers are only unique within the same hole" {
  let a = { ..row(2, 0, 1000), kind: Sample, }
  let b = { ..a, hole: "B", line: 3, }
  let errors = @drillcheck.validate([
    a,
    b,
    { ..a, line: 4, },
    row(5, 0, 100),
    row(6, 100, 110),
  ])
  assert_eq(errors.length(), 1)
  assert_eq(errors[0].code, "duplicate_sample")
  assert_eq(errors[0].line, 4)
  assert_eq(errors[0].other_line, Some(2))
}

///|
test "empty data, zero depth and whitespace-only identifiers are explicit errors" {
  assert_eq(@drillcheck.validate([])[0].code, "empty_table")
  let bad = { ..row(0, 0, 1), hole: "  ", depth_mm: 0, }
  assert_eq(@drillcheck.validate([bad]).map(p => p.code), [
    "invalid_line", "invalid_hole", "invalid_depth", "past_end",
  ])
}
