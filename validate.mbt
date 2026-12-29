///|
/// Reject impossible ranges before deriving any conclusions about gaps.
/// Sample labels are unique within a hole; rock names may be repeated.
pub fn validate(rows : Array[Interval]) -> Array[Problem] {
  let errors = []
  let seen : Map[Int32, Bool] = Map([])
  let depths : Map[String, (Int32, Int32)] = Map([])
  let labels : Map[(String, String), Int32] = Map([])
  if rows.is_empty() {
    errors.push(problem("empty_table", 0, "rows"))
  }
  for row in rows {
    let n = row.line
    if n < 1 || seen.contains(n) {
      errors.push(problem("invalid_line", n, "line"))
    }
    seen[n] = true
    if row.hole.trim().is_empty() || row.hole.trim() != row.hole[:] {
      errors.push(problem("invalid_hole", n, "hole"))
    }
    if row.label.trim().is_empty() || row.label.trim() != row.label[:] {
      errors.push(problem("invalid_label", n, "label"))
    }
    if row.depth_mm <= 0 || row.depth_mm > MAX_MM {
      errors.push(problem("invalid_depth", n, "depth_m"))
    } else {
      match depths.get(row.hole) {
        Some((depth, first)) =>
          if depth != row.depth_mm {
            errors.push(problem("depth_mismatch", n, "depth_m", other=first))
          }
        None => depths[row.hole] = (row.depth_mm, n)
      }
    }
    if row.from_mm < 0 || row.from_mm >= row.to_mm {
      errors.push(problem("invalid_range", n, "from_m"))
    }
    if row.to_mm > row.depth_mm {
      errors.push(problem("past_end", n, "to_m"))
    }
    if row.kind == Sample {
      let key = (row.hole, row.label)
      match labels.get(key) {
        Some(first) =>
          errors.push(problem("duplicate_sample", n, "label", other=first))
        None => labels[key] = n
      }
    }
  }
  errors
}
