///|
test "shared premium, exact half tick, no rounding before settlement" {
  let p = @fairrooms.solve([[80, 10], [80, 10]], 91).unwrap()
  assert_eq(p.scale, 2)
  assert_eq(p.prices, [161, 21])
  assert_eq(p.utilities, [-1, -1])
}

///|
test "equalize utilities where possible, stop at price bounds" {
  let values = [[90, 10, 0], [10, 70, 20], [0, 0, 50]]
  let plan = @fairrooms.solve(values, 120).unwrap()
  assert_eq(plan.prices, [60, 40, 20])
  assert_eq(plan.utilities, [30, 30, 30])
  let b = @fairrooms.Bounds::{ lower: [0, 0, 25], upper: [45, 90, 90], }
  let capped = @fairrooms.solve(values, 120, bounds=b).unwrap()
  assert_eq(capped.prices, [90, 95, 55])
  assert_eq(capped.utilities, [90, 45, 45])
}

///|
test "a binding floor may force unequal utilities" {
  let b = @fairrooms.Bounds::{ lower: [9, 0], upper: [10, 10], }
  let p = @fairrooms.solve([[10, 0], [0, 10]], 10, bounds=b).unwrap()
  assert_eq(p.prices, [9, 1])
  assert_eq(p.utilities, [1, 9])
  assert_true(@fairrooms.solve([[10, 0], [10, 0]], 9) is Err(Total(9, 10, _)))
}

///|
test "zero rent, full domain and a single room" {
  assert_eq(@fairrooms.solve([[0]], 10000000).unwrap().utilities, [-10000000])
  assert_eq(@fairrooms.solve([[0, 0], [0, 0]], 0).unwrap().prices, [0, 0])
  let v = Array::makei(64, fn(_) { Array::make(64, 10000000) })
  let p = @fairrooms.solve(v, 9999999).unwrap()
  assert_eq(p.scale, 64)
  assert_eq(p.prices, Array::make(64, 9999999))
  assert_eq(p.welfare, 640000000)
}
