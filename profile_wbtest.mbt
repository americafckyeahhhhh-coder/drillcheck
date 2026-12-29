///|
fn rock(line : Int32, a : Int32, b : Int32) -> Interval {
  {
    hole: "A",
    line,
    kind: Rock,
    label: "clay",
    from_mm: a,
    to_mm: b,
    depth_mm: 1000,
  }
}

///|
test "leading, internal and trailing gaps retain their exact boundaries" {
  let spans = partition(1000, [rock(5, 600, 880), rock(3, 100, 200)], {
    left: 20,
  }).unwrap()
  assert_eq(spans.map(s => (s.from_mm, s.to_mm, s.layers.length())), [
    (0, 100, 0),
    (100, 200, 1),
    (200, 600, 0),
    (600, 880, 1),
    (880, 1000, 0),
  ])
  let lengths = measure(spans)
  assert_eq(lengths.gap_mm, 620)
  assert_eq(lengths.clear_mm, 380)
}

///|
test "a contact and a shared start do not create spurious spans" {
  let rows = [
    rock(4, 100, 200),
    rock(2, 0, 100),
    rock(3, 100, 200),
    rock(7, 200, 1000),
  ]
  let spans = partition(1000, rows, { left: 20, }).unwrap()
  assert_eq(spans.length(), 3)
  assert_eq(spans[1].layers[0].line, 3)
  assert_eq(spans[1].layers[1].line, 4)
  assert_eq(measure(spans).overlap_mm, 100)
}

///|
test "nested and triple overlaps are measured once" {
  let rows = [rock(9, 0, 1000), rock(4, 100, 400), rock(5, 200, 600)]
  let spans = partition(1000, rows, { left: 20, }).unwrap()
  assert_eq(spans.map(s => s.layers.length()), [1, 2, 3, 2, 1])
  let lengths = measure(spans)
  assert_eq(
    (lengths.overlap_mm, lengths.gap_mm, lengths.clear_mm),
    (500, 0, 500),
  )
}

///|
test "absence of layers is one full gap; limit returns no partial output" {
  assert_eq(measure(partition(1000, [], { left: 1, }).unwrap()).gap_mm, 1000)
  assert_true(partition(1000, [rock(2, 0, 300)], { left: 2, }) is None)
}
