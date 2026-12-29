///|
/// Map aliases explicitly. Never guess a column from its position or content.
fn column(name : StringView) -> String? {
  match name {
    "hole" | "孔号" => Some("hole")
    "depth_m" | "终孔深度" => Some("depth_m")
    "kind" | "类别" => Some("kind")
    "label" | "名称" => Some("label")
    "from_m" | "起深" => Some("from_m")
    "to_m" | "止深" => Some("to_m")
    _ => None
  }
}

///|
fn csv_problem(e : @mooncsv.Refused) -> Problem {
  match e {
    ArityMismatch(line~, ..) => problem("column_count", line, "row")
    BareQuote(line~, ..) | UnterminatedQuote(line~, ..) =>
      problem("bad_quotes", line, "row")
    InvalidUtf8(line~, ..) => problem("invalid_utf8", line, "row")
    Exceeded(..) => problem("csv_limit", 0, "table")
    InvalidDialect(_) => problem("bad_csv", 0, "table")
  }
}

///|
/// Read either Chinese or English CSV headers, in any order. Strip a leading
/// UTF-8 BOM, retain physical source line numbers, and allow quoted fields.
/// An input error never silently discards a layer or suggests a fictitious gap.
pub fn parse_csv(text : String) -> Result[Array[Interval], Array[Problem]] {
  if text.length() > 4000000 {
    return Err([problem("csv_limit", 0, "table")])
  }
  let input = text.strip_prefix("\u{FEFF}").unwrap_or(text[:])
  let dialect = {
    ..@mooncsv.Dialect::csv(),
    max_fields: 32,
    max_field_bytes: 512,
    max_record_bytes: 4096,
  }
  let (header, records) = @mooncsv.parse_string(input, dialect~) catch {
    e => return Err([csv_problem(e)])
  }
  guard header is Some(names) else {
    return Err([problem("empty_table", 0, "rows")])
  }
  if names.length() != 6 {
    return Err([problem("bad_header", names.line(), "header")])
  }
  let positions : Map[String, Int32] = Map([])
  for i in 0..<names.length() {
    guard column(names.at(i).trim()) is Some(field) else {
      return Err([problem("bad_header", names.line(), "header")])
    }
    if positions.contains(field) {
      return Err([problem("duplicate_column", names.line(), field)])
    }
    positions[field] = i
  }
  let rows = []
  let errors = []
  for rec in records {
    let n = rec.line()
    fn value(k : String) -> String {
      rec.at(positions[k]).trim().to_owned()
    }
    let depth = metres_to_mm(value("depth_m"))
    let start = metres_to_mm(value("from_m"))
    let end = metres_to_mm(value("to_m"))
    let kind : Kind? = match value("kind") {
      "rock" | "分层" => Some(Rock)
      "sample" | "取样" => Some(Sample)
      _ => None
    }
    if depth is None {
      errors.push(problem("bad_metres", n, "depth_m"))
    }
    if start is None {
      errors.push(problem("bad_metres", n, "from_m"))
    }
    if end is None {
      errors.push(problem("bad_metres", n, "to_m"))
    }
    if kind is None {
      errors.push(problem("bad_kind", n, "kind"))
    }
    match (depth, start, end, kind) {
      (Some(depth_mm), Some(from_mm), Some(to_mm), Some(k)) =>
        rows.push(Interval::{
          line: n,
          hole: value("hole"),
          label: value("label"),
          kind: k,
          depth_mm,
          from_mm,
          to_mm,
        })
      _ => ()
    }
  }
  if !errors.is_empty() {
    return Err(errors)
  }
  Ok(rows)
}

///|
/// CSV to an audited snapshot. The lower-level parse_csv only reads the
/// schema and values; audit adds the semantic checks and depth join.
pub fn audit_csv(
  text : String,
  work_limit~ : Int32 = 250000,
) -> Result[Array[HoleReport], Array[Problem]] {
  match parse_csv(text) {
    Err(errors) => Err(errors)
    Ok(rows) => audit(rows, work_limit~)
  }
}
