///|
/// A binary search for the first intersecting span avoids scanning a hole
/// from its collar for every track, including for overlapping samples.
fn assign(row : Interval, spans : Array[Span], budget : Budget) -> Assignment? {
  let mut low = 0
  let mut high = spans.length()
  while low < high {
    let mid = low + (high - low) / 2
    if spans[mid].to_mm <= row.from_mm {
      low = mid + 1
    } else {
      high = mid
    }
  }
  let parts : Array[Span] = []
  for i in low..<spans.length() {
    let span = spans[i]
    if span.from_mm >= row.to_mm {
      break
    }
    if !budget.take(span.layers.length()) {
      return None
    }
    parts.push({
      from_mm: span.from_mm.max(row.from_mm),
      to_mm: span.to_mm.min(row.to_mm),
      layers: span.layers,
    })
  }
  Some({
    line: row.line,
    label: row.label,
    from_mm: row.from_mm,
    to_mm: row.to_mm,
    coverage: measure(parts),
    parts,
  })
}

///|
/// Audit a collection of measured-depth records. Each hole is partitioned
/// once. Invalid data and resource limits return errors, never partial results.
/// The work limit counts one unit per emitted span and one per layer reference,
/// including each clipped sample span. It caps nested-overlap amplification.
pub fn audit(
  rows : Array[Interval],
  work_limit~ : Int32 = 250000,
) -> Result[Array[HoleReport], Array[Problem]] {
  let errors = validate(rows)
  if !errors.is_empty() {
    return Err(errors)
  }
  let groups : Map[String, Array[Interval]] = Map([])
  for row in rows {
    groups.get_or_init(row.hole, () => []).push(row)
  }
  let holes = groups.keys().to_array()
  holes.sort()
  let reports : Array[HoleReport] = []
  let budget : Budget = { left: work_limit, }
  for hole in holes {
    let group = groups[hole]
    let depth = group[0].depth_mm
    guard partition(depth, group, budget) is Some(spans) else {
      return Err([problem("work_limit", group[0].line, "hole")])
    }
    let samples : Array[Assignment] = []
    for row in group {
      if row.kind == Sample {
        guard assign(row, spans, budget) is Some(result) else {
          return Err([problem("work_limit", row.line, "label")])
        }
        samples.push(result)
      }
    }
    samples.sort_by_key(s => (s.from_mm, s.to_mm, s.line))
    reports.push({
      hole,
      depth_mm: depth,
      coverage: measure(spans),
      spans,
      samples,
    })
  }
  Ok(reports)
}
