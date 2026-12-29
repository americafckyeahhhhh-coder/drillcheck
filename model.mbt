///|
/// Downhole layers should cover the hole. A sample is a query against them.
#derive(Eq)
pub(all) enum Kind {
  Rock
  Sample
}

///|
/// A physical source line and a half-open downhole range [from_mm, to_mm).
/// Use distinct positive line numbers even when the same hole appears twice.
#derive(Eq)
pub(all) struct Interval {
  line : Int32
  hole : String
  depth_mm : Int32
  kind : Kind
  label : String
  from_mm : Int32
  to_mm : Int32
}

///|
/// Machine-readable input error. Line zero denotes an error with no source row.
#derive(Eq, ToJson)
pub(all) struct Problem {
  code : String
  line : Int32
  field : String
  other_line : Int32?
}

///|
fn problem(
  code : String,
  line : Int32,
  field : String,
  other? : Int32,
) -> Problem {
  { code, line, field, other_line: other, }
}

///|
/// A reference to one source layer. Two rows with the same label remain distinct.
#derive(Eq, ToJson)
pub(all) struct Layer {
  line : Int32
  label : String
}

///|
/// A maximal run with the same contributors, or the part of it inside a sample.
/// An empty list means a gap. More than one layer means ambiguous coverage.
#derive(Eq, ToJson)
pub(all) struct Span {
  from_mm : Int32
  to_mm : Int32
  layers : ReadOnlyArray[Layer]
}

///|
/// Each millimetre is counted once, even when three or more layers overlap.
#derive(Eq, ToJson)
pub(all) struct Coverage {
  clear_mm : Int32
  gap_mm : Int32
  overlap_mm : Int32
}

///|
/// Assignment of a single sample, including unresolved stretches.
#derive(Eq, ToJson)
pub(all) struct Assignment {
  line : Int32
  label : String
  from_mm : Int32
  to_mm : Int32
  coverage : Coverage
  parts : Array[Span]
}

///|
/// Reports are sorted by hole ID, then by increasing depth within a hole.
#derive(Eq, ToJson)
pub(all) struct HoleReport {
  hole : String
  depth_mm : Int32
  coverage : Coverage
  spans : Array[Span]
  samples : Array[Assignment]
}
