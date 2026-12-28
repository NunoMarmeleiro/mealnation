import Common
import Foundation
import Observation

/// Saves a meal and shows it in the calendar.
public typealias SaveMeal = @MainActor (Meal) async throws(WeekPlanError) -> Void

/// The form that adds a meal from a name, a day and a time.
@MainActor @Observable
public final class AddMealViewModel {
  public var name = ""
  public var eatsAt: WallClockTime
  public private(set) var isSaving = false
  public private(set) var isSaved = false
  public private(set) var errorMessage: String?

  /// One per form, not per attempt: a retry after a lost response replaces the meal (ADR-0018).
  private let mealID = UUID()
  private let saveMeal: SaveMeal

  public init(eatsAt: WallClockTime, save: @escaping SaveMeal) {
    self.eatsAt = eatsAt
    saveMeal = save
  }

  private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

  public var canSave: Bool { !isSaving && !trimmedName.isEmpty }

  public func save() async {
    guard canSave else { return }
    isSaving = true
    defer { isSaving = false }
    do throws(WeekPlanError) {
      try await saveMeal(
        Meal(
          id: mealID, eatsAt: eatsAt, eatMinutes: Meal.defaultEatMinutes,
          dishes: [Dish(name: trimmedName)]))
      errorMessage = nil
      isSaved = true
    } catch {
      switch error {
      case .dishWithoutName:
        errorMessage = "Give the meal a name."
      case .request(let failure):
        errorMessage = failure.message(couldNot: "add the meal")
      }
    }
  }
}
