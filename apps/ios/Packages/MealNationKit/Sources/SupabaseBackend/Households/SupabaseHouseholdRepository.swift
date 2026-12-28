import Common
import Foundation
import Households
import Supabase

/// `HouseholdRepository` as a direct read under RLS.
public struct SupabaseHouseholdRepository: HouseholdRepository {
  private let supabase: SupabaseClient

  public init(connection: SupabaseConnection) {
    supabase = connection.client
  }

  /// Names the user, so an answer is about them even if someone else has signed in meanwhile.
  public func householdID(of userID: UUID) async throws(HouseholdError) -> UUID {
    let rows: [MemberRow]
    do {
      rows = try await supabase.from("household_members").select("household_id")
        .eq("user_id", value: userID).order("joined_at").limit(1)
        .retry(enabled: false).execute().value
    } catch {
      throw .request(RequestFailure(error))
    }
    guard let row = rows.first else { throw .request(.failed) }
    return row.householdID
  }
}

private struct MemberRow: Decodable {
  let householdID: UUID

  enum CodingKeys: String, CodingKey {
    case householdID = "household_id"
  }
}
