# MealNation

A weekly meal-prep planner: a household plans when it cooks and when it eats, cooks once to eat several times, and optionally tracks the ingredients it has at home.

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
How to cook a dish: ingredients, steps, times, the number of portions it yields, and how long it keeps in the fridge and freezer. Written by an author, seen by the members of the author's households, and kept when the author is deleted.
_Avoid_: dish, meal

**Author**:
The user who wrote or imported a recipe. Once that user is deleted, the recipe shows its author as a deleted user.
_Avoid_: owner (that is for households), creator, chef

**Ingredient**:
One line of a recipe: a food with a quantity.
_Avoid_: component, item

**Portion**:
One person's share of cooked food. Recipes yield portions, batches hold them, planned meals eat them.
_Avoid_: serving, helping

**Shelf life**:
How many days something keeps in a given location (a recipe's portions in the fridge or freezer, or a food once opened).
_Avoid_: keeps for, storage time

**Recipe import**:
Turning a recipe page from the web into a recipe, delivered as a proposal.
_Avoid_: scrape, clip

### Week plan

**Week plan**:
One household's plan for a week, Monday to Sunday, made of prep sessions and planned meals. The app opens on it.
_Avoid_: meal plan, calendar (that is the screen), schedule

**Prep session**:
A planned time slot to cook one or more recipes in one go, with a start time and target duration; each recipe cooked produces a batch.
_Avoid_: cook event, cooking session, batch-cooking session

**Prep timeline**:
The merged step-by-step order for a prep session: what to start first, what runs in parallel, what prep is shared.
_Avoid_: merged timeline, cooking schedule

**Batch**:
The portions of one recipe cooked at one time (in a prep session or left over from a fresh-cooked meal), kept in the fridge or freezer with an eat-by date. A batch is never a stock item.
_Avoid_: prepared meal, leftovers, meal-prep container, lot

**Portions left**:
How many portions of a batch have not yet been eaten: portions cooked minus portions of planned meals marked eaten.
_Avoid_: remaining stock, servings left

**Eat-by date**:
The last day a batch should be eaten, from its location and the recipe's shelf life.
_Avoid_: expiry (that is for stock items), use-by

**Planned meal**:
A planned eating occasion on a day and meal slot, for some portions, either taken from a batch or cooked fresh from a recipe.
_Avoid_: meal, eat event, plan entry

**Meal slot**:
The part of the day a planned meal belongs to: breakfast, lunch, dinner or snack.
_Avoid_: mealtime, course

**Fresh-cooked meal**:
A planned meal cooked from its recipe in its own slot instead of eaten from a batch.
_Avoid_: one-off meal, à la minute

**Eaten**:
The state of a planned meal once the user confirms they ate it; its portions leave the batch and its nutrients reach the intake log.
_Avoid_: consumed, done, completed

**Cook event**:
The record that a prep session or fresh-cooked meal was actually cooked, holding the ingredients really used. When stock is tracked, it is what deducts stock.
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
How much of what a recipe, prep session or fresh-cooked meal needs is already in stock, after earlier events in the week have taken their share.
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
