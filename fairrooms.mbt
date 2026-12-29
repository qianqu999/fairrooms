///|
/// Indexing is zero-based. One unit is one tick, e.g. one cent.
/// The limits leave headroom for scaled prices and complete sums in Int.
pub const MAX_ROOMS : Int32 = 64

///|
pub const LIMIT : Int32 = 10000000

///|
/// Validation errors distinguish malformed input from infeasible economics.
#derive(Eq, Debug, ToJson)
pub(all) suberror InputError {
  Invalid(String)
}

///|
fn check_values(values : Array[Array[Int32]]) -> Int32 raise InputError {
  let n = values.length()
  guard n > 0 && n <= MAX_ROOMS else {
    raise Invalid("expected 1 to \{MAX_ROOMS} people")
  }
  for i, row in values {
    guard row.length() == n else {
      raise Invalid("values[\{i}] must have \{n} rooms")
    }
    for j, v in row {
      guard v >= 0 && v <= LIMIT else {
        raise Invalid("values[\{i}][\{j}] outside 0..\{LIMIT}")
      }
    }
  }
  n
}

///|
/// Largest possible sum of declared values. room_of[i] is person i's room.
#derive(Eq, Debug, ToJson)
pub struct Assignment {
  room_of : Array[Int32]
  welfare : Int32
}

///|
/// Solve a dense maximum-weight perfect matching in cubic time.
/// Visits columns in input order and keeps the first equal-cost predecessor.
pub fn assign(values : Array[Array[Int32]]) -> Assignment raise InputError {
  let n = check_values(values)
  // Minimize LIMIT - value. Column zero roots each augmenting tree.
  let u = Array::make(n + 1, 0)
  let v = Array::make(n + 1, 0)
  let owner = Array::make(n + 1, 0)
  let prev = Array::make(n + 1, 0)
  for i in 1..<=n {
    owner[0] = i
    let seen = Array::make(n + 1, false)
    let slack = Array::make(n + 1, 3 * LIMIT)
    let mut j = 0
    while owner[j] != 0 {
      seen[j] = true
      let row = owner[j]
      let mut step = 3 * LIMIT
      let mut next = 0
      for k in 1..<=n {
        if !seen[k] {
          let cost = LIMIT - values[row - 1][k - 1] - u[row] - v[k]
          if cost < slack[k] {
            slack[k] = cost
            prev[k] = j
          }
          if slack[k] < step {
            step = slack[k]
            next = k
          }
        }
      }
      for k in 0..<=n {
        if seen[k] {
          u[owner[k]] += step
          v[k] -= step
        } else {
          slack[k] -= step
        }
      }
      j = next
    }
    while j != 0 {
      let last = prev[j]
      owner[j] = owner[last]
      j = last
    }
  }
  let room_of = Array::make(n, 0)
  let mut welfare = 0
  for j in 1..<=n {
    room_of[owner[j] - 1] = j - 1
    welfare += values[owner[j] - 1][j - 1]
  }
  { room_of, welfare, }
}
