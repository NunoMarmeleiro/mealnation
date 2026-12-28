/// The part of a meal that one day's column shows, and where. A meal past midnight has one block in
/// each day.
public struct MealBlock: Equatable, Identifiable, Sendable {
  public let meal: Meal
  /// Minutes since the day's midnight. `end` is at most the next midnight.
  public let start: Int
  public let end: Int
  /// Overlapping blocks split the column into `laneCount` lanes; this one is in lane `lane`, from 0.
  public private(set) var lane = 0
  public private(set) var laneCount = 1

  public var id: Meal.ID { meal.id }

  /// Shorter blocks are drawn this long, or nobody could see them.
  private static let shortest = 15

  /// Nil when the meal has no part in `day`.
  private init?(_ meal: Meal, on day: Day) {
    let midnight = TimeOfDay.minutesPerDay
    let start = day.days(until: meal.eatsAt.day) * midnight + meal.eatsAt.time.minutes
    let end = start + meal.eatMinutes
    guard start < midnight, end > 0 else { return nil }
    self.meal = meal
    self.start = min(max(start, 0), midnight - Self.shortest)
    self.end = max(min(end, midnight), self.start + Self.shortest)
  }

  /// The blocks of `day`, earliest first. Meals that overlap, directly or through others, get lanes
  /// of equal width.
  public static func blocks(on day: Day, of meals: [Meal]) -> [MealBlock] {
    let sorted = meals.compactMap { MealBlock($0, on: day) }
      .sorted { ($0.start, $0.id.uuidString) < ($1.start, $1.id.uuidString) }
    var placed: [MealBlock] = []
    var chain: [MealBlock] = []
    var laneEnds: [Int] = []

    func closeChain() {
      for var block in chain {
        block.laneCount = laneEnds.count
        placed.append(block)
      }
      chain = []
      laneEnds = []
    }

    for var block in sorted {
      if laneEnds.allSatisfy({ $0 <= block.start }) { closeChain() }
      if let free = laneEnds.firstIndex(where: { $0 <= block.start }) {
        block.lane = free
        laneEnds[free] = block.end
      } else {
        block.lane = laneEnds.count
        laneEnds.append(block.end)
      }
      chain.append(block)
    }
    closeChain()
    return placed
  }
}
