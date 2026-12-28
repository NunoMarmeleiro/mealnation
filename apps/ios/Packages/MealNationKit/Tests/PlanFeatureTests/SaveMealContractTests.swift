import PlanFeature
import Testing

/// Values the app shares with the Postgres function `save_meal`; change both together.
@Suite struct SaveMealContractTests {
  /// `supabase/tests/save_meal_test.sql` expects the same number.
  @Test func eatingLastsHalfAnHourByDefault() {
    #expect(Meal.defaultEatMinutes == 30)
  }
}
