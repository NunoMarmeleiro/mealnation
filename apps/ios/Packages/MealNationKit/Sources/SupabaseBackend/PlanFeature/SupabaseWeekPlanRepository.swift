import Common
import Foundation
import PlanFeature
import Supabase

/// `WeekPlanRepository` on Postgres: direct reads under RLS, and `save_meal` for writes. Days and
/// times travel as text, because supabase-swift would send a `Date` as an instant in UTC.
public struct SupabaseWeekPlanRepository: WeekPlanRepository {
  private let supabase: SupabaseClient

  public init(connection: SupabaseConnection) {
    supabase = connection.client
  }

  public func meals(
    householdID: UUID, days: ClosedRange<Day>
  ) async throws(WeekPlanError) -> [Meal] {
    let rows: [MealRow]
    do {
      rows = try await supabase.from("meals")
        .select("id, date, eats_at, eat_minutes, meal_dishes(position, name)")
        .eq("household_id", value: householdID)
        .gte("date", value: days.lowerBound.text)
        .lte("date", value: days.upperBound.text)
        .retry(enabled: false).execute().value
    } catch {
      throw .request(RequestFailure(error))
    }
    var meals: [Meal] = []
    for row in rows {
      guard let meal = Meal(row) else { throw .request(.failed) }
      meals.append(meal)
    }
    return meals
  }

  public func save(_ meal: Meal, householdID: UUID) async throws(WeekPlanError) {
    do {
      let params = SaveMealParams(payload: .init(meal, householdID: householdID))
      try await supabase.rpc("save_meal", params: params).execute()
    } catch let error as PostgrestError where error.message == "dish_without_name" {
      throw .dishWithoutName
    } catch {
      throw .request(RequestFailure(error))
    }
  }
}

private struct MealRow: Decodable {
  struct DishRow: Decodable {
    let position: Int
    let name: String
  }

  let id: UUID
  let date: String
  let eatsAt: String
  let eatMinutes: Int
  let dishes: [DishRow]

  enum CodingKeys: String, CodingKey {
    case id, date
    case eatsAt = "eats_at"
    case eatMinutes = "eat_minutes"
    case dishes = "meal_dishes"
  }
}

extension Meal {
  /// Nil when the day or time isn't in Postgres's format.
  fileprivate init?(_ row: MealRow) {
    guard let day = Day(row.date), let time = TimeOfDay(row.eatsAt) else { return nil }
    self.init(
      id: row.id, eatsAt: WallClockTime(day: day, time: time), eatMinutes: row.eatMinutes,
      dishes: row.dishes.sorted { $0.position < $1.position }.map { Dish(name: $0.name) })
  }
}

/// The argument of `save_meal` (docs/features/F05-weekly-meal-prep-calendar.md, API).
private struct SaveMealParams: Encodable {
  struct Payload: Encodable {
    struct DishPayload: Encodable {
      let name: String
    }

    let id: UUID
    let householdID: UUID
    let date: String
    let eatsAt: String
    let eatMinutes: Int
    let dishes: [DishPayload]

    enum CodingKeys: String, CodingKey {
      case id, date, dishes
      case householdID = "household_id"
      case eatsAt = "eats_at"
      case eatMinutes = "eat_minutes"
    }

    init(_ meal: Meal, householdID: UUID) {
      id = meal.id
      self.householdID = householdID
      date = meal.eatsAt.day.text
      eatsAt = meal.eatsAt.time.text
      eatMinutes = meal.eatMinutes
      dishes = meal.dishes.map { DishPayload(name: $0.name) }
    }
  }

  let payload: Payload
}
