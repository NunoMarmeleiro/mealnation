# F03: Camera stock capture

- Status: Draft
- Milestone: M6 (barcode), M9 (photo and receipt)
- Depends on: F02

## Problem
Typing a full inventory takes an hour; nobody does it. The camera should make the initial stock-take a few minutes and each grocery run under one minute.

## User stories
- As a user, I scan barcodes one after another and each product is recognised with its pack size.
- As a user, I photograph my fridge shelves or pantry and get a list of items to confirm.
- As a user, I photograph my supermarket receipt after shopping and the items are added to stock.
- As a user, I review every detected item (edit name, quantity, location, expiry; delete) before anything is saved.

## Acceptance criteria
- [ ] Continuous barcode scanning with VisionKit; each scan resolves via Open Food Facts within ~1 s on good network; unknown barcodes let me pick a food manually and remember the mapping.
- [ ] Photo/receipt flows upload to a private bucket and return a proposal; nothing changes stock before confirmation.
- [ ] Proposal items carry a confidence; low-confidence items are visually flagged.
- [ ] Receipt lines map to foods; quantities use pack sizes when the receipt has none.
- [ ] Confirming writes `scan` (photo) or `purchase` (receipt/barcode) movements in one transaction.
- [ ] Photos are deleted after confirmation unless the user chooses to keep them.

## Data
`products` (barcode, name, brand, pack size, food_id, nutrients), `barcode_overrides` (household mapping), Storage bucket `captures`.

## API
`GET /api/products/{barcode}`; `POST /api/stock/scan` (image path, kind: fridge|pantry|freezer|receipt) → proposal. A Postgres function saves the confirmed items and their movements in one transaction (ADR-0017); it gets its name when built.

## AI usage
Tasks `stock-photo` and `receipt`. Output schema: `{ items: [{ name, foodMatch?, quantity, unit, location, expiresInDays?, confidence }] }`.

## Out of scope
Continuous video recognition; expiry-date OCR on packaging (later idea).

## Open questions
- Which receipt formats to test first (your local supermarkets)?
