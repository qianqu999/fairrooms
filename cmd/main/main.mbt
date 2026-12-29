///|
/// Numeric examples are entirely synthetic. The same entry point accepts
/// caller-provided JSON without requiring filesystem access.
fn main {
  let args = @env.args()
  let mut source = ""
  let mut found = false
  for i, arg in args {
    if found {
      continue
    }
    match arg {
      "--json" => {
        found = true
        if i + 1 < args.length() {
          source = args[i + 1]
        }
      }
      "--round" => {
        found = true
        source = (
          #|{"values":[[8000,1000],[8000,1000]],"total":9001}
        )
      }
      "--conflict" => {
        found = true
        source = (
          #|{"values":[[8000,1000],[8000,1000]],"total":6900}
        )
      }
      "--audit" => {
        found = true
        source = (
          #|{"values":[[9000,3000],[9000,3000]],"total":10000,"offer":{"room_of":[0,1],"prices":[9000,1000]}}
        )
      }
      "--help" => {
        println(
          "moon run cmd/main -- [--round | --conflict | --audit | --json <request>]",
        )
        println(
          "No options runs the three-room example. All monetary inputs are integer ticks.",
        )
        return
      }
      _ =>
        if arg.has_prefix("--") && arg != "--" {
          println("Unknown option. Run with --help.")
          @env.exit(2)
        }
    }
  }
  if !found {
    source = (
      #|{"total":560000,"values":[[210000,180000,170000],[230000,210000,120000],[225000,145000,190000]]}
    )
  }
  let response = @fairrooms.evaluate(source)
  println(response)
  if response.has_prefix("{\"status\":\"invalid\"") {
    @env.exit(2)
  }
}
