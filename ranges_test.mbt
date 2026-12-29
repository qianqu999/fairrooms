///|
fn endpoints(x : @fairrooms.PriceRange) -> (Int32, Int32, Int32, Int32) {
  (x.low.numerator, x.low.denominator, x.high.numerator, x.high.denominator)
}

///|
test "rigid prices remain fractional at both endpoints" {
  let rr = @fairrooms.ranges([[80, 10], [80, 10]], 91).unwrap()
  assert_eq(endpoints(rr[0]), (161, 2, 161, 2))
  assert_eq(endpoints(rr[1]), (21, 2, 21, 2))
}

///|
test "the rent plane tightens the separate price bounds" {
  let v = [[100, 0], [0, 100]]
  let b = @fairrooms.Bounds::{ lower: [40, 10], upper: [80, 80], }
  let rr = @fairrooms.ranges(v, 85, bounds=b).unwrap()
  assert_eq(endpoints(rr[0]), (40, 1, 75, 1))
  assert_eq(endpoints(rr[1]), (10, 1, 45, 1))
  let fixed = @fairrooms.Bounds::{ lower: [35, 0], upper: [35, 100], }
  let p = @fairrooms.ranges(v, 85, bounds=fixed).unwrap()
  assert_eq(endpoints(p[0]), (35, 1, 35, 1))
  assert_eq(endpoints(p[1]), (50, 1, 50, 1))
}

///|
test "swap constraints couple the endpoints" {
  let rr = @fairrooms.ranges([[10, 8], [6, 10]], 11).unwrap()
  assert_eq(endpoints(rr[0]), (7, 2, 13, 2))
  assert_eq(endpoints(rr[1]), (9, 2, 15, 2))
  assert_true(@fairrooms.ranges([[8, 0], [8, 0]], 5) is Err(Total(5, 8, _)))
  assert_eq(endpoints(@fairrooms.ranges([[1]], 0).unwrap()[0]), (0, 1, 0, 1))
}
