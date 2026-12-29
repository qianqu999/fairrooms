///|
test "direct audit shows who gains from swapping, bad total and bound" {
  let values = [[90, 30], [90, 30]]
  let b = @fairrooms.Bounds::{ lower: [0, 0], upper: [80, 60], }
  let report = @fairrooms.audit(values, 100, [0, 1], [81, 18], bounds=b)
  assert_false(report.valid)
  assert_eq(report.difference, -1)
  assert_eq(report.out_of_bounds, [0])
  assert_eq(report.utilities, [9, 12])
  assert_eq(report.max_gain, 3)
  assert_eq(report.swaps.length(), 1)
  assert_eq(report.swaps[0].person, 0)
  assert_eq(report.swaps[0].room, 1)
}

///|
test "scale and assignment order are independent" {
  let v = [[0, 1], [1, 0]]
  let a = @fairrooms.audit(v, 1, [1, 0], [1, 1], scale=2)
  assert_true(a.valid)
  assert_eq(a.utilities, [1, 1])
  let p = @fairrooms.solve(v, 1).unwrap()
  assert_true(@fairrooms.audit(v, 1, p.room_of, p.prices, scale=p.scale).valid)
}

///|
test "untrusted plans cannot overflow or alias a room" {
  let v = [[0, 1], [1, 0]]
  for
    (who, prices, k) in [
      ([1, 1], [0, 0], 1),
      ([0, 2], [1, 1], 1),
      ([-1, 0], [1, 1], 1),
      ([], [], 1),
      ([0, 1], [1, 1], 0),
      ([0, 1], [1, 1], 65),
      ([0, 1], [640000000, 1], 64),
      ([0, 1], [-1, 1], 1),
    ] {
    let a = Some(@fairrooms.audit(v, 1, who, prices, scale=k)) catch {
      _ => None
    }
    assert_true(a is None)
  }
}
