import Foundation
import PlanFeature
import Testing

@MainActor @Suite struct AddMealViewModelTests {
  let slot = WallClockTime(day: monday, time: TimeOfDay(hour: 14))
  let repository = FakeWeekPlanRepository()

  @Test func startsAtTheTappedSlot() {
    let form = form()
    #expect(form.eatsAt == slot)
    #expect(form.name == "")
  }

  @Test func addsAMealFromANameADayAndATime() async throws {
    let form = form()
    form.name = " Lentil soup\n"
    form.eatsAt = WallClockTime(day: tuesday, time: TimeOfDay(hour: 20, minute: 15))
    await form.save()
    #expect(form.isSaved)
    let meal = try #require(await repository.saved.first)
    #expect(meal.dishes == [Dish(name: "Lentil soup")])
    #expect(meal.eatsAt.day == tuesday)
    #expect(meal.eatsAt.time.text == "20:15")
    #expect(meal.eatMinutes == 30)
  }

  @Test(arguments: ["", "  ", "\n"])
  func needsAName(name: String) async {
    let form = form()
    form.name = name
    #expect(!form.canSave)
    await form.save()
    #expect(!form.isSaved)
    #expect(await repository.saved.isEmpty)
  }

  /// The server saved the meal, but the app never heard.
  @Test func tryingAgainAfterALostResponseAddsNoSecondMeal() async {
    let form = form()
    form.name = "Soup"
    await repository.loseSaveResponses(true)
    await form.save()
    #expect(!form.isSaved)
    #expect(form.errorMessage == "Couldn't reach the server. Try again in a few minutes.")

    form.name = "Lentil soup"
    await repository.loseSaveResponses(false)
    await form.save()
    #expect(form.isSaved)
    #expect(form.errorMessage == nil)
    #expect(await repository.saved.map(\.name) == ["Lentil soup"])
  }

  @Test(arguments: [
    (
      WeekPlanError.request(.offline),
      "Couldn't add the meal. Check your connection, then try again."
    ),
    (.request(.failed), "Couldn't add the meal. Try again in a few minutes."),
    (.dishWithoutName, "Give the meal a name."),
  ])
  func explainsAFailedSaveAndKeepsTheForm(failure: WeekPlanError, message: String) async {
    await repository.fail(with: failure)
    let form = form()
    form.name = "Soup"
    await form.save()
    #expect(form.errorMessage == message)
    #expect(form.name == "Soup")
    #expect(form.canSave)
  }

  private func form() -> AddMealViewModel {
    let calendar = CalendarViewModel(
      repository: repository, householdID: repository.householdID, clock: { slot })
    return AddMealViewModel(eatsAt: slot, save: calendar.save)
  }
}
