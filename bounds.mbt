///|
/// Both arrays are indexed by room. Set equal bounds to fix a room's price.
#derive(Eq, Debug, ToJson, FromJson)
pub(all) struct Bounds {
  lower : Array[Int32]
  upper : Array[Int32]
}

///|
/// A room with incompatible propagated limits, or a budget outside the
/// attainable interval. All numbers are in the original integer unit.
#derive(Eq, Debug, ToJson)
pub(all) enum Conflict {
  Room(Int32, Int32, Int32)
  Total(Int32, Int32, Int32)
}

///|
/// Propagated prices before imposing the total. base bounds prices at utility zero.
/// A row of d gives all tightest upper bounds on p[row] - p[column].
pub struct Envelope {
  assignment : Assignment
  d : Array[Array[Int32]]
  base : Array[Int32]
  lo : Array[Int32]
  hi : Array[Int32]
  total : Int32
}

///|
fn validate_bounds(n : Int32, bounds : Bounds) -> Unit raise InputError {
  guard bounds.lower.length() == n && bounds.upper.length() == n else {
    raise Invalid("both bounds arrays must have one entry per room")
  }
  for r in 0..<n {
    guard bounds.lower[r] >= 0 &&
      bounds.lower[r] <= bounds.upper[r] &&
      bounds.upper[r] <= LIMIT else {
      raise Invalid("bounds[\{r}] must satisfy 0 <= lower <= upper <= \{LIMIT}")
    }
  }
}

///|
fn sum(xs : Array[Int32]) -> Int32 {
  xs.fold(init=0, fn(a, b) { a + b })
}

///|
/// Return the tight interval for each room before intersecting the budget plane.
pub fn envelope(
  values : Array[Array[Int32]],
  total : Int32,
  bounds : Bounds?,
) -> Result[Envelope, Conflict] raise InputError {
  guard 0 <= total && total <= LIMIT else {
    raise Invalid("total outside 0..\{LIMIT}")
  }
  let a = assign(values)
  let n = values.length()
  let limits = match bounds {
    None => Bounds::{ lower: Array::make(n, 0), upper: Array::make(n, LIMIT), }
    Some(b) => {
      validate_bounds(n, b)
      b
    }
  }
  let d = Array::makei(n, fn(_) { Array::make(n, 0) })
  let own = Array::make(n, 0)
  for i, r in a.room_of {
    own[r] = values[i][r]
    for s in 0..<n {
      d[r][s] = own[r] - values[i][s]
    }
  }
  // A negative cycle would improve the assignment by a cyclic trade.
  for k in 0..<n {
    for r in 0..<n {
      for s in 0..<n {
        d[r][s] = Int32::min(d[r][s], d[r][k] + d[k][s])
      }
    }
  }
  let lo = limits.lower.copy()
  let hi = limits.upper.copy()
  let base = own.copy()
  for r in 0..<n {
    for s in 0..<n {
      lo[r] = Int32::max(lo[r], limits.lower[s] - d[s][r])
      hi[r] = Int32::min(hi[r], limits.upper[s] + d[r][s])
      base[r] = Int32::min(base[r], own[s] + d[r][s])
    }
    if lo[r] > hi[r] {
      return Err(Room(r, lo[r], hi[r]))
    }
  }
  let l = sum(lo)
  let h = sum(hi)
  if total < l || total > h {
    return Err(Total(total, l, h))
  }
  Ok({ assignment: a, d, base, lo, hi, total, })
}

///|
/// Return None if and only if an exact non-negative envy-free division
/// exists within the optional room bounds. Malformed requests raise Invalid.
pub fn diagnose(
  values : Array[Array[Int32]],
  total : Int32,
  bounds? : Bounds,
) -> Conflict? raise InputError {
  match envelope(values, total, bounds) {
    Err(conflict) => Some(conflict)
    Ok(_) => None
  }
}
