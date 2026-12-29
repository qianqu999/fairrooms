///|
test "a common premium forces a one-tick discrepancy" {
  let s = @fairrooms.settle([[80, 10], [80, 10]], 91).unwrap()
  assert_eq(s.prices, [81, 10])
  assert_true(s.complete)
  assert_false(s.audit.valid)
  assert_eq(s.audit.difference, 0)
  assert_eq(s.audit.max_gain, 1)
}

///|
test "rounding the first room up would create avoidable envy" {
  let v = [[5, 5], [0, 5]]
  let p = @fairrooms.solve(v, 5).unwrap()
  assert_eq(p.prices, [5, 5])
  let money = @fairrooms.settle(v, 5).unwrap()
  assert_eq(money.prices, [2, 3])
  assert_true(money.complete && money.audit.valid)
}

///|
test "cent decisions propagate down a tight chain" {
  let v = [[10, 10, 0], [0, 10, 10], [0, 0, 10]]
  assert_eq(@fairrooms.settle(v, 4).unwrap().prices, [1, 1, 2])
  assert_eq(@fairrooms.settle(v, 5).unwrap().prices, [1, 2, 2])
  assert_eq(@fairrooms.settle(v, 6).unwrap().prices, [2, 2, 2])
  assert_true(@fairrooms.settle([[9, 0], [9, 0]], 2) is Err(Total(2, 9, _)))
}

///|
test "integer limits and fixed rooms survive settlement" {
  let v = [[5, 1, 0], [0, 5, 1], [1, 0, 5]]
  let b = @fairrooms.Bounds::{ lower: [1, 0, 0], upper: [1, 4, 4], }
  let money = @fairrooms.settle(v, 6, bounds=b).unwrap()
  assert_eq(money.prices, [1, 3, 2])
  assert_true(money.audit.valid)
}
