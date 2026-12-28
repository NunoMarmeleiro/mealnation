import Common
import Foundation
import PlanFeature
import SupabaseBackend
import Testing

/// How meals travel to and from Postgres. Runs without Supabase: a stub answers.
@Suite struct SupabaseWeekPlanRepositoryTests {
  private let householdID = UUID(uuidString: "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b")!
  private let mealID = UUID(uuidString: "6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f")!
  private let day = Day("2026-12-28")!

  private func repository(at url: URL) -> SupabaseWeekPlanRepository {
    SupabaseWeekPlanRepository(
      connection: SupabaseConnection(
        config: SupabaseConfig(url: url, publishableKey: "sb_publishable_stub"),
        storage: InMemoryAuthStorage(), session: StubProtocol.session))
  }

  private func repository(answering answer: StubProtocol.Answer) -> SupabaseWeekPlanRepository {
    repository(at: StubProtocol.url(answering: answer))
  }

  @Test func readsAMealWithItsDishesInOrder() async throws {
    let repository = repository(
      answering: .response(
        status: 200,
        json: """
          [{"id": "6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f", "date": "2026-12-28",
            "eats_at": "14:05:00", "eat_minutes": 45,
            "meal_dishes": [{"position": 2, "name": "Rice"}, {"position": 1, "name": "Tofu"}]}]
          """))
    let meals = try await repository.meals(householdID: householdID, days: day...day)
    #expect(
      meals == [
        Meal(
          id: mealID,
          eatsAt: WallClockTime(day: day, time: TimeOfDay(hour: 14, minute: 5)), eatMinutes: 45,
          dishes: [Dish(name: "Tofu"), Dish(name: "Rice")])
      ])
  }

  @Test func asksOnlyForTheHouseholdAndItsDays() async throws {
    let url = StubProtocol.url(answering: .response(status: 200, json: "[]"))
    let last = try #require(Day("2027-01-02"))
    let meals = try await repository(at: url).meals(householdID: householdID, days: day...last)
    #expect(meals == [])

    let sent = try #require(StubProtocol.requests(to: url).first)
    let query = try #require(
      URLComponents(url: sent.url, resolvingAgainstBaseURL: false)?.queryItems)
    #expect(sent.url.path() == "/rest/v1/meals")
    #expect(
      query.filter { $0.name == "date" }.map(\.value) == ["gte.2026-12-28", "lte.2027-01-02"])
    #expect(
      query.first { $0.name == "household_id" }?.value?.lowercased()
        == "eq.0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b")
  }

  @Test(arguments: [
    #"{"date": "2026-02-30", "eats_at": "14:00:00"}"#,
    #"{"date": "2026-12-28", "eats_at": "noon"}"#,
  ])
  func failsOnADayOrTimeItCannotRead(fields: String) async {
    let row = #"{"id": "\#(mealID)", "eat_minutes": 30, "meal_dishes": [], "#
    let repository = repository(
      answering: .response(status: 200, json: "[\(row)\(fields.dropFirst())]"))
    await #expect(throws: WeekPlanError.request(.failed)) {
      try await repository.meals(householdID: householdID, days: day...day)
    }
  }

  @Test func findsTheHousehold() async throws {
    let repository = repository(
      answering: .response(
        status: 200, json: #"[{"id": "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b"}]"#))
    #expect(try await repository.householdID() == householdID)
  }

  /// Every user has a household, so none at all means the read went wrong.
  @Test func failsWithoutAHousehold() async {
    let repository = repository(answering: .response(status: 200, json: "[]"))
    await #expect(throws: WeekPlanError.request(.failed)) { try await repository.householdID() }
  }

  /// The payload is the contract in F05, API. The day and time go as they are on the wall, also at
  /// an hour that Lisbon's clocks skip.
  @Test func savesAMealWithItsDishes() async throws {
    let url = StubProtocol.url(answering: .response(status: 200, json: ""))
    let meal = Meal(
      id: mealID,
      eatsAt: WallClockTime(day: Day("2027-03-28")!, time: TimeOfDay(hour: 1, minute: 30)),
      eatMinutes: 30, dishes: [Dish(name: "Tofu"), Dish(name: "Rice")])
    try await repository(at: url).save(meal, householdID: householdID)

    let request = try #require(StubProtocol.requests(to: url).first)
    #expect(request.url.path() == "/rest/v1/rpc/save_meal")
    let expected = """
      {"payload": {
        "id": "6F1D3A52-0C55-4D7E-9A8E-1D2B3C4D5E6F",
        "household_id": "0B6C1F7E-2A3D-4E5F-8A9B-0C1D2E3F4A5B",
        "date": "2027-03-28", "eats_at": "01:30", "eat_minutes": 30,
        "dishes": [{"name": "Tofu"}, {"name": "Rice"}]}}
      """
    #expect(try json(request.body) == json(Data(expected.utf8)))
  }

  private func json(_ data: Data) throws -> NSDictionary {
    try #require(try JSONSerialization.jsonObject(with: data) as? NSDictionary)
  }

  @Test(arguments: [
    ("dish_without_name", WeekPlanError.dishWithoutName),
    // The app can't cause these, so it has nothing better to say.
    ("meal_without_dish", .request(.failed)),
    ("not_a_household_member", .request(.failed)),
    ("meal_in_another_household", .request(.failed)),
  ])
  func tellsRefusalsApart(code: String, expected: WeekPlanError) async {
    let repository = repository(
      answering: .response(status: 400, json: #"{"code": "P0001", "message": "\#(code)"}"#))
    await #expect(throws: expected) {
      try await repository.save(meal(), householdID: householdID)
    }
  }

  @Test(arguments: [
    (URLError.Code.notConnectedToInternet, RequestFailure.offline),
    (.cannotConnectToHost, .serverUnreachable),
  ])
  func tellsWhyNoAnswerCame(code: URLError.Code, expected: RequestFailure) async {
    let repository = repository(answering: .failure(code))
    let error = WeekPlanError.request(expected)
    await #expect(throws: error) { try await repository.householdID() }
    await #expect(throws: error) {
      try await repository.meals(householdID: householdID, days: day...day)
    }
    await #expect(throws: error) { try await repository.save(meal(), householdID: householdID) }
  }

  private func meal() -> Meal {
    Meal(
      id: mealID, eatsAt: WallClockTime(day: day, time: TimeOfDay(hour: 14)), eatMinutes: 30,
      dishes: [Dish(name: "Soup")])
  }
}
