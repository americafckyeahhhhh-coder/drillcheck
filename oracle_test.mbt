///|
/// Exhaustive small-domain oracle. The reference walks each millimetre and
/// tests every original row directly. It does not use events or binary search.
test "all 1000 ordered three-layer layouts against all 10 sample windows" {
  let ranges : Array[(Int32, Int32)] = []
  for a in 0..<4 {
    for b in (a + 1)..<5 {
      ranges.push((a, b))
    }
  }
  fn record(
    i : Int32,
    range : (Int32, Int32),
    kind : @drillcheck.Kind,
  ) -> @drillcheck.Interval {
    {
      hole: "X",
      line: i,
      kind,
      label: i.to_string(),
      depth_mm: 4,
      from_mm: range.0,
      to_mm: range.1,
    }
  }
  let samples = ranges.mapi((i, r) => record(i + 5, r, Sample))
  let mut checks = 0
  for x in ranges {
    for y in ranges {
      for z in ranges {
        let layers = [
          record(2, x, Rock),
          record(3, y, Rock),
          record(4, z, Rock),
        ]
        let rows = [layers[2], layers[0], layers[1]]
        rows.append(samples)
        let hole = @drillcheck.audit(rows).unwrap()[0]
        assert_eq(hole.samples.length(), samples.length())
        let expected = Array::makei(4, mm => {
          layers.filter(r => r.from_mm <= mm && mm < r.to_mm).map(r => r.line)
        })
        for i in 0..<samples.length() {
          let sample = samples[i]
          let result = hole.samples[i]
          assert_eq(result.line, sample.line)
          let mut cursor = sample.from_mm
          let mut clear = 0
          let mut gap = 0
          let mut overlap = 0
          for part in result.parts {
            assert_eq(part.from_mm, cursor)
            assert_true(part.from_mm < part.to_mm)
            for mm in part.from_mm..<part.to_mm {
              let owners = expected[mm]
              assert_eq(part.layers.length(), owners.length())
              for k in 0..<owners.length() {
                assert_eq(part.layers[k].line, owners[k])
              }
              match owners.length() {
                0 => gap += 1
                1 => clear += 1
                _ => overlap += 1
              }
            }
            cursor = part.to_mm
          }
          assert_eq(cursor, sample.to_mm)
          let c = result.coverage
          assert_eq((c.clear_mm, c.gap_mm, c.overlap_mm), (clear, gap, overlap))
          checks += 1
        }
      }
    }
  }
  assert_eq(checks, 10000)
}
