///|
/// A complete MoonBit example without a filesystem or JS dependencies.
/// Only the first hole from field.csv is needed to show both issues.
fn main {
  let sheet =
    #|hole,depth_m,kind,label,from_m,to_m
    #|ZK01,10,rock,粉质黏土,0,3
    #|ZK01,10,rock,砂岩,3,7
    #|ZK01,10,rock,泥岩,6.5,8
    #|ZK01,10,rock,砂岩,8.2,10
    #|ZK01,10,sample,S01,2.5,4
    #|ZK01,10,sample,S02,6,9
  match @dc.audit_csv(sheet) {
    Err(errors) =>
      for e in errors {
        println("line \{e.line} (\{e.field}): \{e.code}")
      }
    Ok(holes) =>
      for h in holes {
        for s in h.samples {
          let c = s.coverage
          println("\{h.hole} / \{s.label} (line \{s.line})")
          println(
            "  clear=\{c.clear_mm} gap=\{c.gap_mm} overlap=\{c.overlap_mm} mm",
          )
          for p in s.parts {
            let start = @dc.mm_to_metres(p.from_mm).unwrap()
            let end = @dc.mm_to_metres(p.to_mm).unwrap()
            let sources = p.layers.map(l => "\{l.label} #\{l.line}").join(" + ")
            let label = if p.layers.is_empty() { "[gap]" } else { sources }
            println("  [\{start}, \{end}) m   \{label}")
          }
        }
      }
  }
}
