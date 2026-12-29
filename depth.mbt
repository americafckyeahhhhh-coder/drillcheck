///|
/// Largest accepted measured depth: 999999.999 m. All subtractions and
/// per-interval coverage sums are exact in a signed 32-bit integer.
pub const MAX_MM : Int32 = 999999999

///|
/// Parse a non-negative decimal metre value, retaining up to three fractional
/// digits. Reject ambiguous, overflowing or over-precise inputs. No rounding.
pub fn metres_to_mm(text : String) -> Int32? {
  let mut whole = 0
  let mut digits = 0
  let mut decimal = false
  let mut fraction = 0
  let mut weight = 100
  for c in text.trim().iter() {
    if c == '.' && !decimal && digits > 0 {
      decimal = true
      continue
    }
    let d = c.to_int() - 48
    if d < 0 || d > 9 {
      return None
    }
    if decimal {
      if weight == 0 {
        return None
      }
      fraction += d * weight
      weight = weight / 10
    } else {
      if whole > 99999 {
        return None
      }
      whole = whole * 10 + d
      digits += 1
    }
  }
  if digits == 0 || (decimal && weight == 100) {
    None
  } else {
    Some(whole * 1000 + fraction)
  }
}

///|
/// Format valid depths to three decimal places in metres.
pub fn mm_to_metres(mm : Int32) -> String? {
  if mm < 0 || mm > MAX_MM {
    return None
  }
  let part = mm % 1000
  Some("\{mm / 1000}.\{part / 100}\{(part / 10) % 10}\{part % 10}")
}
