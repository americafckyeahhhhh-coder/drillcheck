///|
#derive(ToJson)
priv struct Snapshot {
  status : String
  holes : Array[@dc.HoleReport]
  errors : Array[@dc.Problem]
}

///|
/// A JSON boundary shared by the local file viewer and the Node CLI.
/// Never expose the compiler's internal representation of a Result to JS.
#export_name("analyze")
pub fn analyze(text : String) -> String {
  let snapshot : Snapshot = match @dc.audit_csv(text) {
    Err(errors) => { status: "invalid", holes: [], errors, }
    Ok(holes) => {
      let review = holes.any(h => {
        h.coverage.gap_mm > 0 || h.coverage.overlap_mm > 0
      })
      { status: if review { "review" } else { "ok" }, holes, errors: [], }
    }
  }
  @json.to_json(snapshot).stringify()
}
