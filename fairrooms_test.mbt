///|
test "a greedy first choice would lose nine units" {
  let values = [[10, 9], [10, 0]]
  let a = @fairrooms.assign(values)
  assert_eq(a.room_of, [1, 0])
  assert_eq(a.welfare, 19)
  assert_eq(values, [[10, 9], [10, 0]])
}

///|
test "deterministic ties, singleton and input validation" {
  assert_eq(@fairrooms.assign([[18]]).room_of, [0])
  let tied = [[3, 3, 3], [3, 3, 3], [3, 3, 3]]
  assert_eq(@fairrooms.assign(tied).room_of, [0, 1, 2])
  for bad in [[], [[2, 1]], [[-1]], [[10000001]], [[1], [2]]] {
    let a = Some(@fairrooms.assign(bad)) catch { _ => None }
    assert_true(a is None)
  }
}
