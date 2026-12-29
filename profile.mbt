///|
priv struct Event {
  at : Int32
  enter : Bool
  layer : Layer
}

///|
/// Bound the cost of materialising a pathological number of contributors.
/// One unit per output slice plus one per source reference in that slice.
priv struct Budget {
  mut left : Int32
}

///|
fn Budget::take(self : Budget, n : Int32) -> Bool {
  if n >= self.left {
    return false
  }
  self.left -= n + 1
  true
}

///|
/// Called only on a validated, single-hole group. Emit the interval to the
/// LEFT of an event before changing the active set. Equal-position events
/// therefore never create zero-length spans or a false overlap at a contact.
fn partition(
  depth : Int32,
  rows : Array[Interval],
  budget : Budget,
) -> Array[Span]? {
  let events : Array[Event] = []
  for row in rows {
    if row.kind == Rock {
      let layer : Layer = { line: row.line, label: row.label, }
      events.push({ at: row.from_mm, enter: true, layer, })
      events.push({ at: row.to_mm, enter: false, layer, })
    }
  }
  events.sort_by_key(event => event.at)
  let active : Map[Int32, Layer] = Map([])
  let spans : Array[Span] = []
  let mut cursor = 0
  for event in events {
    if event.at > cursor {
      if !budget.take(active.length()) {
        return None
      }
      let sources = active.values().to_array()
      sources.sort_by_key(layer => layer.line)
      spans.push({
        from_mm: cursor,
        to_mm: event.at,
        layers: ReadOnlyArray::from_array(sources),
      })
      cursor = event.at
    }
    if event.enter {
      active[event.layer.line] = event.layer
    } else {
      active.remove(event.layer.line)
    }
  }
  if cursor < depth {
    if !budget.take(0) {
      return None
    }
    spans.push({ from_mm: cursor, to_mm: depth, layers: [], })
  }
  Some(spans)
}

///|
/// Only count disjoint spans emitted by partition or the sample join.
fn measure(spans : Array[Span]) -> Coverage {
  let mut clear_mm = 0
  let mut gap_mm = 0
  let mut overlap_mm = 0
  for span in spans {
    let n = span.to_mm - span.from_mm
    match span.layers.length() {
      0 => gap_mm += n
      1 => clear_mm += n
      _ => overlap_mm += n
    }
  }
  { clear_mm, gap_mm, overlap_mm, }
}
