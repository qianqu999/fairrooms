"""Compare compiled MoonBit with independent SciPy assignment and LP solvers.

Run at repository root after moon build --target js --release. Requires
Python 3.10+, scipy and Node 22.13+. No network or external fixtures.
"""
import itertools
import json
import math
import random
import subprocess
from collections import Counter

import scipy
from scipy.optimize import linear_sum_assignment, linprog


def cases():
    rng = random.Random(271828)
    for n in (1, 2, 3, 4, 6, 8, 12, 20):
        for k in range(40):
            cap = [7, 31, 99999, 10_000_000][k % 4]
            v = [[rng.randint(0, cap) for _ in range(n)] for _ in range(n)]
            if k % 7 == 0:
                v = [v[0]] * n
            a = [0] * n
            b = [10_000_000] * n
            if k % 3 == 1:
                b = [rng.randint(0, cap) for _ in range(n)]
                a = [rng.randint(0, x) for x in b]
            elif k % 3 == 2:
                b[0] = a[0] = rng.randint(0, cap)
            yield dict(values=v, total=rng.randint(0, min(n * cap, 10_000_000)),
                       bounds=dict(lower=a, upper=b))


def near(x, y):
    assert math.isclose(x, y, rel_tol=1e-12, abs_tol=1e-6), (x, y)


def check(case, reply):
    v, rent, bounds = (case[k] for k in ("values", "total", "bounds"))
    n = len(v)
    idx = range(n)
    _, room = linear_sum_assignment(v, maximize=True)
    welfare = sum(v[i][room[i]] for i in idx)
    rows, rhs = [], []
    # Variables are room prices followed by the minimum utility.
    for i, r in enumerate(room):
        for s in idx:
            if s != r:
                row = [0] * (n + 1)
                row[r], row[s] = 1, -1
                rows.append(row)
                rhs.append(v[i][r] - v[i][s])
        row = [0] * (n + 1)
        row[r] = row[n] = 1
        rows.append(row)
        rhs.append(v[i][r])

    def lp(var, sign):
        goal = [0] * (n + 1)
        goal[var] = sign
        box = list(zip(bounds["lower"], bounds["upper"])) + [(None, None)]
        return linprog(goal, A_ub=rows, b_ub=rhs, A_eq=[[1] * n + [0]],
                       b_eq=[rent], bounds=box, method="highs")

    best = lp(n, -1)
    if best.status == 2:
        assert reply["status"] == "infeasible"
        return "infeasible"
    assert best.success and reply["status"] == "ok" and reply["verified"]
    exact = reply["exact"]
    who, den = exact["room_of"], exact["scale"]
    assert 1 <= den <= n and sorted(who) == list(idx)
    assert welfare == exact["welfare"] == sum(v[i][who[i]] for i in idx)

    def gain(prices, scale):
        assert sum(prices) == rent * scale
        for r in idx:
            assert bounds["lower"][r] * scale <= prices[r] <= bounds["upper"][r] * scale
        return max((v[i][s] - v[i][r]) * scale + prices[r] - prices[s]
                   for i, r in enumerate(who) for s in idx)

    assert gain(exact["prices"], den) == 0
    util = [v[i][r] * den - exact["prices"][r] for i, r in enumerate(who)]
    assert util == exact["utilities"]
    near(min(util) / den, -best.fun)
    regret = gain(reply["prices"], 1)
    assert regret == reply["audit"]["max_gain"] <= 1
    assert all(abs(x * den - p) < den for x, p in zip(reply["prices"], exact["prices"]))
    if n <= 8:
        choices = [{p // den, (p + den - 1) // den} for p in exact["prices"]]
        possible = any(gain(p, 1) == 0 for p in itertools.product(*choices)
                       if sum(p) == rent)
        assert reply["complete"] and possible == (regret == 0)
    for r in idx:
        for side, sign in [("low", 1), ("high", -1)]:
            answer = lp(r, sign)
            assert answer.success
            q = reply["ranges"][r][side]
            near(q["numerator"] / q["denominator"], sign * answer.fun)
    return "exact and payable" if not regret else "exact with rounding loss"


if __name__ == "__main__":
    inputs = list(cases())
    bridge = """
    import { evaluate } from './_build/js/release/build/bridge/bridge.js';
    import { readFileSync } from 'node:fs';
    for (const input of JSON.parse(readFileSync(0, 'utf8')))
      console.log(evaluate(JSON.stringify(input)));
    """
    output = subprocess.run(["node", "--input-type=module", "-e", bridge],
                            input=json.dumps(inputs), capture_output=True,
                            text=True, check=True).stdout.splitlines()
    counts = Counter()
    for i, (item, raw) in enumerate(zip(inputs, output, strict=True)):
        try:
            counts[check(item, json.loads(raw))] += 1
        except Exception:
            print("Failure", i, json.dumps(item), raw)
            raise
    print("SciPy", scipy.__version__, "|", len(inputs), "cases |", dict(counts))
