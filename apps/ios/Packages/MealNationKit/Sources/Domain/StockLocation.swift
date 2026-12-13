/// Where a stock item or a batch of prepared portions is kept. Raw values match the Postgres enum `stock_location`.
public enum StockLocation: String, CaseIterable, Codable, Sendable {
  case pantry
  case fridge
  case freezer

  public var title: String {
    switch self {
    case .pantry: "Pantry"
    case .fridge: "Fridge"
    case .freezer: "Freezer"
    }
  }

  /// SF Symbol name.
  public var systemImage: String {
    switch self {
    case .pantry: "cabinet"
    case .fridge: "refrigerator"
    case .freezer: "snowflake"
    }
  }
}
