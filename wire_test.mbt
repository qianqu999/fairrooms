///|
test "wire distinguishes error, conflict, exact result and proposal" {
  for
    invalid in [
      "[]", "{}", "{", "{\"values\":[[1.2]],\"total\":2}", "{\"values\":[[0]],\"total\":1,\"total\":2}",
      "{\"values\":[[0]],\"total\":1,\"unk\":2}", "{\"values\":[[0]],\"total\":1,\"bounds\":{\"typo\":1}}",
      "{\"values\":[[0]],\"total\":1,\"offer\":{\"typo\":1}}",
    ] {
    assert_true(@fairrooms.evaluate(invalid).contains("\"status\":\"invalid\""))
  }
  let r = @fairrooms.evaluate(
    (
      #|{"values":[[80,10],[80,10]],"total":91}
    ),
  )
  assert_true(r.contains("\"verified\":true"))
  assert_true(r.contains("\"max_gain\":1"))
  let c = @fairrooms.evaluate(
    (
      #|{"values":[[80,10],[80,10]],"total":60}
    ),
  )
  assert_true(c.contains("\"kind\":\"total\""))
  let b = @fairrooms.evaluate(
    (
      #|{"values":[[80,10],[80,10]],"total":90,"bounds":{"lower":[0,0],"upper":[60,40]}}
    ),
  )
  assert_true(b.contains("\"kind\":\"room\""))
  let a = @fairrooms.evaluate(
    (
      #|{"values":[[1]],"total":2,"offer":{"prices":[2],"room_of":[0]}}
    ),
  )
  assert_true(a.contains("\"status\":\"audited\""))
  assert_true(a.contains("\"valid\":true"))
}

///|
test "reject numbers that silently round to one or zero as floats" {
  for
    text in [
      "{\"values\":[[1.00000000000000001]],\"total\":2}", "{\"values\":[[1]],\"total\":1e-400}",
      "{\"values\":[[1]],\"total\":2.0}",
    ] {
    assert_true(@fairrooms.evaluate(text).contains("\"status\":\"invalid\""))
  }
}
