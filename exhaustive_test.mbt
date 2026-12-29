///|
/// Exhaust both assignments and the half-tick grid. With two rooms every
/// feasible endpoint and maximin optimum lies on this grid. No internal
/// solver helper or audit path is used to compute the expected results.
test "all two-room values in 0..2, rents 0..6 and three different boxes" {
  let mut checked = 0
  let boxes : Array[@fairrooms.Bounds] = [
    { lower: [0, 0], upper: [6, 6], },
    { lower: [1, 0], upper: [2, 3], },
    { lower: [0, 2], upper: [4, 2], },
  ]
  for code in 0..<81 {
    let v = [[code % 3, code / 3 % 3], [code / 9 % 3, code / 27]]
    for total in 0..<=6 {
      for b in boxes {
        let mut best = -100
        let mut low = 100
        let mut high = -1
        for r in 0..<=1 {
          for cents in 0..<=(total * 2) {
            let x = [cents, total * 2 - cents]
            if x[0] < b.lower[0] * 2 ||
              x[0] > b.upper[0] * 2 ||
              x[1] < b.lower[1] * 2 ||
              x[1] > b.upper[1] * 2 {
              continue
            }
            let u = 2 * v[0][r] - x[r]
            let w = 2 * v[1][1 - r] - x[1 - r]
            if u < 2 * v[0][1 - r] - x[1 - r] || w < 2 * v[1][r] - x[r] {
              continue
            }
            best = Int32::max(best, Int32::min(u, w))
            low = Int32::min(low, cents)
            high = Int32::max(high, cents)
          }
        }
        match @fairrooms.solve(v, total, bounds=b) {
          Err(_) => assert_eq(high, -1)
          Ok(p) => {
            assert_true(high >= 0)
            assert_eq(
              2 * Int32::min(p.utilities[0], p.utilities[1]),
              best * p.scale,
            )
            assert_true(
              @fairrooms.audit(
                v,
                total,
                p.room_of,
                p.prices,
                scale=p.scale,
                bounds=b,
              ).valid,
            )
            let rr = @fairrooms.ranges(v, total, bounds=b).unwrap()
            assert_eq(2 * rr[0].low.numerator, low * rr[0].low.denominator)
            assert_eq(2 * rr[0].high.numerator, high * rr[0].high.denominator)
            let s = @fairrooms.settle(v, total, bounds=b).unwrap()
            assert_eq(s.audit.difference, 0)
            assert_true(
              s.audit.max_gain <= 1 && s.audit.out_of_bounds.is_empty(),
            )
          }
        }
        checked += 1
      }
    }
  }
  assert_eq(checked, 1701)
}
