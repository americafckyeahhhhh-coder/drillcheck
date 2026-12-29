///|
test "decimal depths have exact millimetre boundaries" {
  assert_eq(@drillcheck.metres_to_mm(" 000.001 "), Some(1))
  assert_eq(@drillcheck.metres_to_mm("10"), Some(10000))
  assert_eq(@drillcheck.metres_to_mm("0.1"), Some(100))
  assert_eq(@drillcheck.metres_to_mm("0.10"), Some(100))
  assert_eq(@drillcheck.metres_to_mm("999999.999"), Some(@drillcheck.MAX_MM))
}

///|
test "no silent rounding or clamping" {
  for
    s in [
      "", " ", ".", "1.", ".1", "0..2", "1.0001", "2e6", "-1", "1,2", "1000000",
      "1200000000000000000", "NaN", "+2", "０.０", "1 2",
    ] {
    assert_eq(@drillcheck.metres_to_mm(s), None)
  }
  assert_eq(@drillcheck.mm_to_metres(-1), None)
  assert_eq(@drillcheck.mm_to_metres(@drillcheck.MAX_MM + 1), None)
}

///|
test "round trip all millimetres within a metre at both range limits" {
  for base in [0, 999999000] {
    for step in 0..<1000 {
      let v = base + step
      let s = @drillcheck.mm_to_metres(v).unwrap()
      assert_eq(@drillcheck.metres_to_mm(s), Some(v))
    }
  }
}
