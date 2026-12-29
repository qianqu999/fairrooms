///|
/// Exact value numerator / denominator, not necessarily reduced.
#derive(Eq, Debug, ToJson)
pub struct Ratio {
  numerator : Int32
  denominator : Int32
}

///|
/// Project the entire feasible set (not just maximin plans) onto one room.
#derive(Eq, Debug, ToJson)
pub struct PriceRange {
  low : Ratio
  high : Ratio
}

///|
/// Cheapest or most expensive rent roll with room r fixed to x.
/// The tightest difference bounds already include every indirect effect.
fn Envelope::roll(
  self : Envelope,
  r : Int32,
  x : Int32,
  cheapest : Bool,
) -> Int32 {
  let mut rent = 0
  for i in 0..<self.lo.length() {
    rent += if cheapest {
      Int32::max(self.lo[i], x - self.d[r][i])
    } else {
      Int32::min(self.hi[i], x + self.d[i][r])
    }
  }
  rent
}

///|
fn Envelope::endpoint(self : Envelope, r : Int32, high : Bool) -> Ratio {
  let mut l = self.lo[r]
  let mut h = self.hi[r]
  if high {
    if self.roll(r, h, true) <= self.total {
      return { numerator: h, denominator: 1, }
    }
  } else if self.roll(r, l, false) >= self.total {
    return { numerator: l, denominator: 1, }
  }
  // The selected total is strictly increasing because it contains x.
  while h - l > 1 {
    let mid = l + (h - l) / 2
    if self.roll(r, mid, high) <= self.total {
      l = mid
    } else {
      h = mid
    }
  }
  let a = self.roll(r, l, high)
  if a == self.total {
    return { numerator: l, denominator: 1, }
  }
  let width = self.roll(r, h, high) - a
  let offset = self.total - a
  if offset == width {
    return { numerator: h, denominator: 1, }
  }
  { numerator: l * width + offset, denominator: width, }
}

///|
/// Sharp independent price ranges at the specified rent. Individual
/// endpoints need not be simultaneously achievable.
pub fn ranges(
  values : Array[Array[Int32]],
  total : Int32,
  bounds? : Bounds,
) -> Result[Array[PriceRange], Conflict] raise InputError {
  match envelope(values, total, bounds) {
    Err(c) => Err(c)
    Ok(m) =>
      Ok(
        Array::makei(values.length(), fn(r) {
          { low: m.endpoint(r, false), high: m.endpoint(r, true), }
        }),
      )
  }
}
