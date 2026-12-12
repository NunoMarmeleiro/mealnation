/// Canonical units for stock and recipe quantities. Raw values match the Postgres enum
/// `measure_unit`. Conversion from kg, cups, tbsp, etc. happens on the server.
public enum MeasureUnit: String, CaseIterable, Codable, Sendable {
  case gram = "g"
  case millilitre = "ml"
  case unit
}
