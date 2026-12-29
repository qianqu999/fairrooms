///|
/// A positive gain means person would strictly prefer paying the posted
/// price for room instead of taking their assignment. Same scale as prices.
#derive(Eq, Debug, ToJson)
pub struct Swap {
  person : Int32
  room : Int32
  gain : Int32
}

///|
/// The payment discrepancy, utilities and gains are in scaled ticks.
/// out_of_bounds stores room indices. Swaps are in person-major order.
#derive(Eq, Debug, ToJson)
pub struct Audit {
  valid : Bool
  difference : Int32
  utilities : Array[Int32]
  out_of_bounds : Array[Int32]
  max_gain : Int32
  swaps : Array[Swap]
}

///|
/// Audit an external allocation independently. No matching or path closure.
/// Reject malformed permutations and scales rather than indexing blindly.
/// Each price and their total must fit 0..LIMIT in original ticks.
pub fn audit(
  values : Array[Array[Int32]],
  total : Int32,
  room_of : Array[Int32],
  prices : Array[Int32],
  scale~ : Int32 = 1,
  bounds? : Bounds,
) -> Audit raise InputError {
  let n = check_values(values)
  guard total >= 0 && total <= LIMIT else { raise Invalid("invalid total") }
  guard scale > 0 && scale <= MAX_ROOMS else { raise Invalid("invalid scale") }
  guard room_of.length() == n && prices.length() == n else {
    raise Invalid("expected one assignment and price per room")
  }
  if bounds is Some(b) {
    validate_bounds(n, b)
  }
  let used = Array::make(n, false)
  let mut paid = 0
  let out_of_bounds = []
  let utilities = []
  let swaps = []
  let mut max_gain = 0
  for r, p in prices {
    guard p >= 0 && p <= LIMIT * scale - paid else {
      raise Invalid("negative price or sum beyond supported domain")
    }
    paid += p
    if bounds is Some(b) {
      if p < b.lower[r] * scale || p > b.upper[r] * scale {
        out_of_bounds.push(r)
      }
    }
  }
  for i, r in room_of {
    guard r >= 0 && r < n && !used[r] else {
      raise Invalid("room_of must be a permutation of room indices")
    }
    used[r] = true
    let own = values[i][r] * scale - prices[r]
    utilities.push(own)
    for s in 0..<n {
      let gain = values[i][s] * scale - prices[s] - own
      if gain > 0 {
        max_gain = Int32::max(max_gain, gain)
        swaps.push(Swap::{ person: i, room: s, gain, })
      }
    }
  }
  let difference = paid - total * scale
  {
    valid: difference == 0 && out_of_bounds.is_empty() && max_gain == 0,
    difference,
    utilities,
    out_of_bounds,
    max_gain,
    swaps,
  }
}
