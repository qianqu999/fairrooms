///|
/// Build with moon build --target js --release. The result is an ES module.
#export_name("evaluate")
pub fn evaluate(input : String) -> String {
  @fairrooms.evaluate(input)
}
