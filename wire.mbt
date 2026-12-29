///|
/// Wire format keeps the untrusted part separate from the solver.
#derive(FromJson)
priv struct Offer {
  room_of : Array[Int32]
  prices : Array[Int32]
  scale : Int32?
}

///|
#derive(FromJson)
priv struct Request {
  values : Array[Array[Int32]]
  total : Int32
  bounds : Bounds?
  offer : Offer?
}

///|
fn keys(j : Json, allowed : Array[String]) -> Unit raise InputError {
  guard j is Object(obj) else { raise Invalid("expected object") }
  for key, _ in obj {
    guard allowed.contains(key) else { raise Invalid("unknown field " + key) }
  }
}

///|
fn bad(reason : String) -> Json {
  { "status": "invalid", "message": reason }
}

///|
fn integer_tokens(j : Json) -> Unit raise InputError {
  match j {
    Number(_, repr=Some(raw)) =>
      if raw.contains(".") || raw.contains("e") || raw.contains("E") {
        raise Invalid(
          "use plain integer ticks, without a decimal point or exponent",
        )
      }
    Array(xs) =>
      for x in xs {
        integer_tokens(x)
      }
    Object(obj) =>
      for _, x in obj {
        integer_tokens(x)
      }
    _ => ()
  }
}

///|
fn respond(input : String) -> Json raise InputError {
  guard input.length() <= 262144 else { raise Invalid("request too large") }
  let j = @json.parse(
    input,
    reject_duplicate_keys=true,
    preserve_number_repr=true,
  ) catch {
    _ => raise Invalid("malformed or deeply nested JSON, or duplicate key")
  }
  integer_tokens(j)
  keys(j, ["values", "total", "bounds", "offer"])
  if j is { "bounds": b, .. } {
    keys(b, ["lower", "upper"])
  }
  if j is { "offer": o, .. } {
    keys(o, ["room_of", "prices", "scale"])
  }
  let req : Request = @json.from_json(j) catch {
    JsonDecodeError((path, msg)) => raise Invalid(path.to_string() + " " + msg)
  }
  let values = req.values
  let total = req.total
  let bounds = req.bounds
  if req.offer is Some(o) {
    let report = audit(
      values,
      total,
      o.room_of,
      o.prices,
      scale=o.scale.unwrap_or(1),
      bounds?,
    )
    return { "status": "audited", "audit": @json.to_json(report) }
  }
  match envelope(values, total, bounds) {
    Err(Room(r, l, h)) =>
      { "status": "infeasible", "kind": "room", "room": r, "low": l, "high": h }
    Err(Total(_, l, h)) =>
      { "status": "infeasible", "kind": "total", "low": l, "high": h }
    Ok(m) => {
      let exact = clear_market(m, values)
      let (prices, complete) = round_prices(values, total, exact)
      let paid = audit(values, total, exact.room_of, prices, bounds?)
      let check = audit(
        values,
        total,
        exact.room_of,
        exact.prices,
        scale=exact.scale,
        bounds?,
      )
      let intervals = Array::makei(values.length(), fn(r) {
        PriceRange::{ low: m.endpoint(r, false), high: m.endpoint(r, true), }
      })
      {
        "status": "ok",
        "exact": @json.to_json(exact),
        "verified": check.valid,
        "prices": @json.to_json(prices),
        "complete": complete,
        "audit": @json.to_json(paid),
        "ranges": @json.to_json(intervals),
      }
    }
  }
}

///|
/// JSON entry point for command-line, JS and offline clients.
/// Status is one of ok, infeasible, audited, invalid. All indices start at 0.
pub fn evaluate(input : String) -> String {
  let output = respond(input) catch { Invalid(reason) => bad(reason) }
  output.stringify()
}
