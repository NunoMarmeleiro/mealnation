# MealNation

A meal calendar: a household plans when it eats, covers those meals by cooking for them or ahead of them, and optionally tracks the ingredients it has at home.

## Language

### People and households

**User**:
A person who signs in with their email. Has exactly one profile and is a member of one or more households.
_Avoid_: account, customer, person (in code and docs)

**Household**:
The group that shares one week plan, stock and shopping list, and sees its members' recipes. Every user belongs to at least one; a solo user has a household of one. A household is never empty: when its last member goes, the household goes too.
_Avoid_: family, group, team, account

**Member**:
A user who belongs to a household, either as its owner or as an ordinary member.
_Avoid_: participant, housemate, membership

**Owner**:
The one member who holds final say over a household. Every household has exactly one; the user who creates a household is its owner. When the owner leaves, the longest-standing member becomes owner.
_Avoid_: admin, creator, head

**Invite**:
A time-limited code or link that lets someone join a household.
_Avoid_: invitation link, join code

**Profile**:
One user's personal settings, starting with a name (which may be empty). It exists from the first sign-in and has the user's diet profile and nutrition targets. It stays personal even inside a shared household.
_Avoid_: account, user settings

**Pending deletion**:
A user who has asked to be deleted and is within the grace period. They have already left their households; signing in offers to restore their profile, and when the grace period ends everything personal is gone for good.
_Avoid_: deactivated, soft-deleted, closed

### Deleting and restoring

**Grace period**:
How long something deleted can still be restored before it is gone for good.
_Avoid_: retention period, trash window

**Recently deleted**:
What one user deleted within the grace period. Only that user can restore it.
_Avoid_: trash, bin, archive

**Restore**:
Bringing back something deleted, within its grace period, as it was.
_Avoid_: undelete, recover, undo

### Diet and nutrition

**Diet profile**:
What a person eats and avoids: diet type, allergies, excluded foods, cooking-time budget and prep sessions per week.
_Avoid_: preferences, dietary settings

**Diet type**:
The broad eating pattern: omnivore, pescatarian, vegetarian or vegan.
_Avoid_: diet, lifestyle

**Excluded food**:
A food a person never wants in their recipes or plans, for any reason other than allergy.
_Avoid_: dislike, blacklist

**Cooking-time budget**:
How many minutes per day a person is willing to spend cooking.
_Avoid_: time limit, available time

**Goal**:
What a person's targets aim for: cut, maintain or bulk.
_Avoid_: objective, plan

**Nutrition target**:
A person's daily goal for energy, macronutrients and watched micronutrients, prefilled from a goal and editable.
_Avoid_: macros, daily goal, budget

**Watched micronutrient**:
A micronutrient the app tracks against a target because the diet makes it easy to miss (B12, iron, zinc, calcium, iodine, omega-3, vitamin D).
_Avoid_: tracked vitamin, key nutrient

**Micronutrient gap**:
A watched micronutrient whose 7-day average intake falls below its target threshold.
_Avoid_: deficiency, shortfall

**Intake log**:
The record of what one person actually ate, with the nutrients from the amounts really used.
_Avoid_: food diary, meal log, journal

### Foods and recipes

**Food**:
A generic ingredient such as chickpeas or rice, with nutrients per 100 g. The shared root of recipes, stock and shopping.
_Avoid_: ingredient (for the catalogue entry), item, grocery

**Product**:
A branded, barcoded pack of a food, with a pack size.
_Avoid_: item, SKU, article

**Pack size**:
How much of a food one product contains, used to round shopping quantities up to whole packs.
_Avoid_: package size, unit size

**Canonical unit**:
One of the three units all quantities are kept in: grams, millilitres or whole units.
_Avoid_: base unit, standard unit

**Recipe**:
How to make a dish: ingredients, steps, times, the number of portions it yields, and how long it keeps in the fridge and freezer. Written by an author, seen by the members of the author's households, and kept when the author is deleted.
_Avoid_: dish (that is what it makes), meal (that is what is eaten)

**Author**:
The user who wrote or imported a recipe. Once that user is deleted, the recipe shows its author as a deleted user.
_Avoid_: owner (that is for households), creator, chef

**Ingredient**:
One line of a recipe: a food with a quantity. The same food can be an ingredient of one dish and a dish by itself in another meal, such as rice.
_Avoid_: component, item

**Portion**:
What one person eats of one dish. Recipes yield portions, batches hold them, meals book them.
_Avoid_: serving, helping

**Shelf life**:
How many days something keeps in a given location (a recipe's portions in the fridge or freezer, or a food once opened).
_Avoid_: keeps for, storage time

**Recipe import**:
Turning a recipe page from the web into a recipe, delivered as a proposal.
_Avoid_: scrape, clip

### Meals and cooking

**Week plan**:
One household's plan for a week, Monday to Sunday, made of meals and prep sessions. The app opens on it.
_Avoid_: meal plan, calendar (that is the screen), schedule

**Meal**:
A block of time to eat one or more dishes, on a day at a time, for a number of people. It includes any cooking done for it.
_Avoid_: planned meal, eat event, plan entry

**Dish**:
One part of a meal, made or obtained in one go, so it has one source. It starts as just a name. Foods cooked together are ingredients of one dish; dishes eaten together are one meal; a dish never contains another dish.
_Avoid_: side dish, course

**Source**:
Where a dish comes from: cooked for the meal, a prep session, a ready portion, or no cooking.
_Avoid_: origin (of a dish)

**Cooking**:
Making a dish for one meal, on the same day and before eating it, with or without a gap. It is part of the meal. Food meant for another day or for several meals is a prep session instead.
_Avoid_: fresh-cooked meal, one-off meal

**No cooking**:
The source of a dish the household doesn't cook, such as takeaway, food someone else made or a can of chickpeas, with an optional note.
_Avoid_: outside food, external food

**Needs cooking**:
The state of a dish that has no source yet.
_Avoid_: uncovered, unassigned

**Needs fixing**:
The state of a dish whose prep session ends after the meal starts.
_Avoid_: conflict (when meaning this state)

**Fixed point**:
Which time of a meal stays in place when its durations change: the start, the eating time or the finish.
_Avoid_: anchor (of a meal), pivot

**People**:
How many people eat a meal, 1 by default. Each takes one portion of every dish.
_Avoid_: guests, diners, headcount

**Meal type**:
An optional label on a meal: breakfast, lunch, dinner or snack. It never restricts the meal's time.
_Avoid_: meal slot, mealtime

**Skipped**:
The state of a meal the user says didn't happen. The portions it booked become free again.
_Avoid_: missed (of a meal)

**Eaten**:
The state of a meal once its time has passed, unless it was skipped. Nobody has to confirm it.
_Avoid_: consumed, done, completed

**Prep session**:
A block of time to cook one or more dishes for later. Each dish cooked produces a batch.
_Avoid_: cooking session, batch-cooking session

**Advance step**:
Something to do to an ingredient before a dish can be cooked, mostly waiting, from minutes to days ahead: soaking, thawing, marinating. It belongs to a dish and is timed back from its cooking. Its result is an ingredient, never a ready portion.
_Avoid_: prep step, pre-prep

**Prep timeline**:
The merged step-by-step order for a prep session: what to start first, what runs in parallel, what prep is shared.
_Avoid_: merged timeline, cooking schedule

**Batch**:
All the portions of one dish made or obtained at one time and kept to eat later, in the fridge or freezer with an eat-by date. Usually from a prep session, sometimes leftovers. A batch is never a stock item.
_Avoid_: prepared meal, leftovers, meal-prep container, lot

**Book**:
To set aside portions of a batch for a meal.
_Avoid_: reserve (portions), assign (portions), allocate

**Ready portion**:
A portion of a batch that no meal has booked.
_Avoid_: ready meal, spare portion

**Portions left**:
How many ready portions a batch has.
_Avoid_: remaining stock, servings left

**Eat-by date**:
The last day a batch should be eaten, from its location and the shelf life of its recipe, or a default without one.
_Avoid_: expiry (that is for stock items), use-by

**Cook event**:
The record of what was really cooked in a prep session or for a meal, holding the ingredients really used. When stock is tracked, it is what deducts stock.
_Avoid_: cook log, cooking record

### Stock

**Stock**:
Everything a household has of its ingredients at home. Holds ingredients only, never cooked food.
_Avoid_: inventory, pantry (that is a location)

**Stock tracking**:
A household tracks stock once it adds its first stock item; until then, nothing in the week plan depends on stock.
_Avoid_: inventory mode

**Location**:
Where something is kept: pantry, fridge or freezer. Batches only use fridge or freezer.
_Avoid_: storage, place, zone

**Stock item**:
What the household has of one food (or product) in one location with one expiry date, with its quantity.
_Avoid_: batch, lot, inventory item

**Expiry date**:
The date a stock item should be used by.
_Avoid_: eat-by (that is for batches), best-before, sell-by

**Stock movement**:
One recorded change to a stock item, with a reason; a stock item's quantity is the sum of its movements and movements are never edited.
_Avoid_: transaction, adjustment (that is one reason), stock change

**Movement reason**:
Why stock changed: purchase, cook, adjust, waste, scan or move.
_Avoid_: type, cause

**Staple**:
A food the household always wants at home, with a low-stock threshold.
_Avoid_: essential, basic

**Low-stock threshold**:
The quantity at or below which a staple counts as running low.
_Avoid_: reorder point, minimum

**Running low**:
A staple at or below its low-stock threshold.
_Avoid_: low, out of stock

**Use soon**:
A stock item whose expiry date is within the next few days.
_Avoid_: expiring, about to go off

**Stock capture**:
Adding stock from the camera: barcode scan, shelf photo or receipt photo, always as a proposal.
_Avoid_: scan (when meaning all three), import

**Deduction**:
A proposed reduction of a stock item from a cook event, editable before it is confirmed.
_Avoid_: consumption, subtraction

**Substitution**:
Using another food in place of a recipe ingredient when cooking.
_Avoid_: swap, replacement

### Planning with stock

**Coverage**:
How much of what a recipe, a prep session or the cooking for a meal needs is already in stock, after earlier events in the week have taken their share.
_Avoid_: availability, match

**Coverage class**:
The coverage verdict: cookable now, missing a few, or needs shopping.
_Avoid_: status, readiness

### Shopping

**Shopping list**:
The household's list of things it has decided to buy.
_Avoid_: grocery list, cart, basket

**Shopping suggestion**:
An item the app proposes for the shopping list, from the week plan's needs minus stock (rounded to pack size) and staples running low; it is added only when the user accepts it.
_Avoid_: recommendation, auto-item

**Check off**:
Marking a shopping list item as bought, which adds it to stock.
_Avoid_: tick, complete, purchase (that is a movement reason)

**Aisle category**:
The store section a shopping list item is grouped under, in an order the household can rearrange.
_Avoid_: department, section

### AI

**Proposal**:
Anything the AI produces (captured items, an imported recipe, a week plan, a prep timeline). Nothing changes until the user reviews and confirms it.
_Avoid_: suggestion, draft, result

**Confirm**:
The user's explicit acceptance of a proposal or deductions after review; the only moment data changes.
_Avoid_: approve, accept, apply
