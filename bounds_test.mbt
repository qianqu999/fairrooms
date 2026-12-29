///|
test "common preferences force the premium room to cost exactly 70 more" {
  let v = [[80, 10], [80, 10]]
  assert_true(@fairrooms.diagnose(v, 90) is None)
  assert_true(@fairrooms.diagnose(v, 69) is Some(Total(69, 70, _)))
  let caps = @fairrooms.Bounds::{ lower: [0, 0], upper: [60, 40], }
  assert_true(@fairrooms.diagnose(v, 90, bounds=caps) is Some(Room(0, 70, 60)))
}

///|
test "limits propagate through a third room" {
  let values = [[10, 10, 0], [0, 10, 10], [0, 0, 10]]
  let b = @fairrooms.Bounds::{ lower: [7, 0, 0], upper: [10, 10, 10], }
  assert_true(
    @fairrooms.diagnose(values, 20, bounds=b) is Some(Total(20, 21, 30)),
  )
  assert_true(
    @fairrooms.diagnose(values, 31, bounds=b) is Some(Total(31, 21, 30)),
  )
  assert_true(@fairrooms.diagnose(values, 21, bounds=b) is None)
  assert_eq(b.lower, [7, 0, 0])
}

///|
test "malformed limits are not economic conflicts" {
  for
    b in [
      @fairrooms.Bounds::{ lower: [], upper: [1], },
      { lower: [2], upper: [1], },
      { lower: [-1], upper: [1], },
    ] {
    let out = Some(@fairrooms.diagnose([[5]], 0, bounds=b)) catch { _ => None }
    assert_true(out is None)
  }
}
