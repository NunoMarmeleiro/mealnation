# User lifecycle

A user signs in with an email code ([ADR-0014](../adr/0014-auth-email-otp.md)) and can delete themselves with a grace period ([ADR-0016](../adr/0016-soft-delete-with-grace-period.md)). Terms: [GLOSSARY.md](../../GLOSSARY.md).

## States

| State | Meaning |
|---|---|
| Unverified | An auth user exists because a code was requested, but the email was never confirmed. Owns nothing. |
| Active | Email confirmed. Has a profile and is a member of at least one household. |
| Pending deletion | Asked to be deleted, within the 30-day grace period. Signed out everywhere and a member of no household. |
| Deleted | Grace period over. The auth user and everything personal are gone. |

## Transitions

| From → To | Trigger | What happens |
|---|---|---|
| Unverified → Active | The email is confirmed (first successful code) | In the same transaction: a profile (name empty), a household of one and an owner membership. |
| Active → Pending deletion | The user deletes their account | Sessions end on every device. The user leaves every household at once. Where they were owner, ownership passes to the first admin added, or if there is none to the longest-standing member. A household left with no members is soft-deleted with them (no household is ever empty). |
| Pending deletion → Active | The user signs in during the grace period and chooses **Restore** at "Your account was deleted. Restore account?" | The profile, diet profile and nutrition targets come back. A household soft-deleted because this user was its last member comes back with them. Shared households are not rejoined (that would affect others; rejoining takes an invite), so if no household came back the user gets a new household of one. Choosing **Cancel** signs out and changes nothing. |
| Pending deletion → Deleted | Daily purge, grace period over | The auth user, profile, diet profile, nutrition targets and intake log are hard-deleted, as is any household soft-deleted with them. Recipes they authored stay and show their author as a deleted user. Household data they created (planned meals, stock movements, shopping items) stays with the household with authorship removed. |

Rule behind restore: undo the deletion as far as it touches only this user.

Admins do not exist yet; until they do, ownership passes to the longest-standing member.

Until #18, deleting the auth user directly (Studio, the admin API) skips Pending deletion: the profile and memberships cascade away, and a household left with no members is deleted with its last member. Deleting the owner of a shared household this way fails, because nothing hands over ownership yet.
