///|
/// All monetary numerators use the same positive scale, at most n.
/// Price index = room. Utility and room_of indices = person.
#derive(Eq, Debug, ToJson)
pub struct Plan {
  room_of : Array[Int32]
  prices : Array[Int32]
  utilities : Array[Int32]
  scale : Int32
  welfare : Int32
}

///|
fn Envelope::level(self : Envelope, t : Int32) -> Array[Int32] {
  Array::makei(self.lo.length(), fn(r) {
    Int32::max(self.lo[r], Int32::min(self.hi[r], self.base[r] - t))
  })
}

///|
/// The curve is non-increasing with integral breakpoints. Interpolating
/// adjacent integer levels stays inside every closed difference constraint.
fn clear_market(m : Envelope, values : Array[Array[Int32]]) -> Plan {
  let mut left = -2 * LIMIT
  let mut right = LIMIT
  while right - left > 1 {
    let mid = left + (right - left) / 2
    if sum(m.level(mid)) >= m.total {
      left = mid
    } else {
      right = mid
    }
  }
  let top = m.level(left)
  let excess = sum(top) - m.total
  let (scale, prices) = if excess == 0 {
    (1, top)
  } else {
    let bottom = m.level(right)
    let width = sum(top) - sum(bottom)
    let prices = Array::makei(top.length(), fn(r) {
      top[r] * width - (top[r] - bottom[r]) * excess
    })
    (width, prices)
  }
  let room_of = m.assignment.room_of
  let utilities = Array::makei(room_of.length(), fn(i) {
    let r = room_of[i]
    values[i][r] * scale - prices[r]
  })
  { room_of, prices, utilities, scale, welfare: m.assignment.welfare, }
}

///|
/// Find an exact envy-free division that maximizes the minimum utility.
/// Values need not sum to total. Bounds apply to rooms, never people.
/// Economic infeasibility yields Err, malformed input raises Invalid.
pub fn solve(
  values : Array[Array[Int32]],
  total : Int32,
  bounds? : Bounds,
) -> Result[Plan, Conflict] raise InputError {
  match envelope(values, total, bounds) {
    Err(c) => Err(c)
    Ok(m) => Ok(clear_market(m, values))
  }
}
