///|
/// Whole-tick prices next to the exact solution. If complete is true,
/// either we found a fair choice or no adjacent fair choice exists.
/// This is not a claim about prices further away.
#derive(Eq, Debug, ToJson)
pub struct Settlement {
  room_of : Array[Int32]
  prices : Array[Int32]
  audit : Audit
  complete : Bool
}

///|
/// Mark one decision and all its consequences. A tight r -> s forces
/// s up when r goes up, or r down when s goes down.
fn force_choice(
  decision : Array[Int32],
  edges : Array[Array[Int32]],
  start : Int32,
  bit : Int32,
) -> Unit {
  let pending = [start]
  decision[start] = bit
  while pending.pop() is Some(r) {
    for s in edges[r] {
      if decision[s] == -1 {
        decision[s] = bit
        pending.push(s)
      }
    }
  }
}

///|
fn pick(
  state : Array[Int32],
  up : Array[Array[Int32]],
  down : Array[Array[Int32]],
  need : Int32,
  fuel : Ref[Int32],
) -> Array[Int32]? {
  if fuel.val <= 0 {
    return None
  }
  fuel.val -= 1
  let mut left = need
  let mut count = 0
  let mut first = -1
  for r, x in state {
    if x == 1 {
      left -= 1
    }
    if x == -1 {
      count += 1
      if first < 0 {
        first = r
      }
    }
  }
  if left < 0 || left > count {
    return None
  }
  if left == 0 || left == count {
    return Some(
      state.map(fn(x) { if x >= 0 { x } else if left == 0 { 0 } else { 1 } }),
    )
  }
  // All previously fixed choices already propagated in both directions.
  let yes = state.copy()
  force_choice(yes, up, first, 1)
  if pick(yes, up, down, need, fuel) is Some(bits) {
    return Some(bits)
  }
  let no = state.copy()
  force_choice(no, down, first, 0)
  pick(no, up, down, need, fuel)
}

///|
/// Avoid avoidable one-tick envy by solving the implication graph first.
/// If a tied component must be split, keep the sum and report the loss.
fn round_prices(
  values : Array[Array[Int32]],
  total : Int32,
  p : Plan,
) -> (Array[Int32], Bool) {
  let n = values.length()
  let k = p.scale
  let floor = p.prices.map(fn(x) { x / k })
  let need = total - sum(floor)
  if need == 0 {
    return (floor, true)
  }
  let state = p.prices.map(fn(x) { if x % k == 0 { 0 } else { -1 } })
  let up : Array[Array[Int32]] = Array::makei(n, fn(_) { [] })
  let down : Array[Array[Int32]] = Array::makei(n, fn(_) { [] })
  for i, r in p.room_of {
    for s in 0..<n {
      if r != s &&
        state[r] == -1 &&
        state[s] == -1 &&
        values[i][r] - floor[r] == values[i][s] - floor[s] {
        up[r].push(s)
        down[s].push(r)
      }
    }
  }
  // Covers the full binary search tree through 16 fractional rooms.
  let fuel = Ref(131072)
  match pick(state, up, down, need, fuel) {
    Some(bits) => (Array::makei(n, fn(r) { floor[r] + bits[r] }), true)
    None => {
      let mut left = need
      for r, x in state {
        if x == -1 && left > 0 {
          floor[r] += 1
          left -= 1
        }
      }
      (floor, fuel.val > 0)
    }
  }
}

///|
/// Return whole-unit payments respecting price limits and the exact total.
/// A profitable swap after rounding is worth at most one tick. See audit.
pub fn settle(
  values : Array[Array[Int32]],
  total : Int32,
  bounds? : Bounds,
) -> Result[Settlement, Conflict] raise InputError {
  match solve(values, total, bounds?) {
    Err(c) => Err(c)
    Ok(p) => {
      let (prices, complete) = round_prices(values, total, p)
      let report = audit(values, total, p.room_of, prices, bounds?)
      Ok({ room_of: p.room_of, prices, audit: report, complete, })
    }
  }
}
