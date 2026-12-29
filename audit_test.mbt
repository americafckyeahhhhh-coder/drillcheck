///|
test "the hand-calculated example conserves 3000 mm through a gap and an overlap" {
  let a : @drillcheck.Interval = {
    line: 2,
    hole: "ZK01",
    depth_mm: 10000,
    kind: Rock,
    label: "粉质黏土",
    from_mm: 0,
    to_mm: 3000,
  }
  let b : @drillcheck.Interval = {
    ..a,
    hole: "ZK02",
    depth_mm: 5000,
    line: 8,
    label: "细砂",
    from_mm: 2000,
    to_mm: 5000,
  }
  let rows = [
    b,
    a,
    { ..a, line: 3, label: "砂岩", from_mm: 3000, to_mm: 7000, },
    { ..a, line: 4, label: "泥岩", from_mm: 6500, to_mm: 8000, },
    { ..a, line: 5, label: "砂岩", from_mm: 8200, to_mm: 10000, },
    { ..a, line: 7, label: "S02", kind: Sample, from_mm: 6000, to_mm: 9000, },
    { ..a, line: 6, label: "S01", kind: Sample, from_mm: 2500, to_mm: 4000, },
    { ..b, line: 9, label: "砾石", from_mm: 0, to_mm: 2000, },
    { ..b, line: 10, label: "S01", kind: Sample, from_mm: 2000, to_mm: 3250, },
  ]
  let results = @drillcheck.audit(rows).unwrap()
  assert_eq(results.map(r => r.hole), ["ZK01", "ZK02"])
  let a1 = results[0].samples[0]
  assert_eq(a1.label, "S01")
  assert_eq(a1.parts.map(p => p.to_mm - p.from_mm), [500, 1000])
  let a2 = results[0].samples[1]
  let c = a2.coverage
  assert_eq((c.clear_mm, c.gap_mm, c.overlap_mm), (2300, 200, 500))
  assert_eq(a2.parts.map(p => p.to_mm - p.from_mm), [500, 500, 1000, 200, 800])
  assert_eq(a2.parts[1].layers.map(l => l.line), [3, 4])
  let b1 = results[1].samples[0]
  assert_eq(b1.parts.length(), 1)
  assert_eq(b1.parts[0].layers[0].label, "细砂")
  assert_eq(b1.coverage.clear_mm, 1250)
  assert_eq(results[0].coverage.clear_mm, 9300)
  assert_eq(results[1].coverage.clear_mm, 5000)
}

///|
test "samples may overlap; their lengths are independent of hole coverage" {
  let r : @drillcheck.Interval = {
    line: 1,
    hole: "K",
    depth_mm: 100,
    kind: Sample,
    label: "S1",
    from_mm: 0,
    to_mm: 90,
  }
  let rows = [r, { ..r, line: 2, label: "S2", from_mm: 10, to_mm: 100, }]
  let report = @drillcheck.audit(rows).unwrap()[0]
  assert_eq(report.coverage.gap_mm, 100)
  assert_eq(report.samples.map(s => s.coverage.gap_mm), [90, 90])
  assert_eq(
    @drillcheck.audit(rows, work_limit=2).unwrap_err()[0].code,
    "work_limit",
  )
  assert_eq(@drillcheck.audit(rows, work_limit=3).unwrap().length(), 1)
}

///|
test "one impossible record rejects the complete report" {
  let r : @drillcheck.Interval = {
    line: 1,
    hole: "A",
    depth_mm: 100,
    kind: Rock,
    label: "x",
    from_mm: 0,
    to_mm: 100,
  }
  let errors = @drillcheck.audit([r, { ..r, hole: "B", line: 2, to_mm: 101, }]).unwrap_err()
  assert_eq(errors[0].code, "past_end")
  assert_eq(errors[0].line, 2)
}
