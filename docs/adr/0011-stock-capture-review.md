# ADR-0011: Capture stock with on-device barcodes and LLM vision, always confirmed by the user

- Status: Accepted
- Date: 2026-12-12

## Context

Typing in an initial inventory is the biggest drop-off risk. Cameras can do most of it, but vision models make mistakes with quantities and similar products.

## Decision

- Barcodes: VisionKit `DataScannerViewController` on the device (free, offline, fast) → Open Food Facts lookup.
- Photos of the fridge/pantry/freezer and receipts: upload to a private Storage bucket → `api` runs the `stock-photo` or `receipt` task → returns a proposal of items with quantity, unit, location, estimated expiry and a confidence.
- The review screen lets the user edit, remove and merge items before confirming. Confirmation writes `scan` or `purchase` movements.

## Consequences

- Nothing the AI says changes stock without a user tap.
- Low-confidence items are highlighted for attention.

## Alternatives considered

- Fully automatic updates: fast but erodes trust after the first wrong deduction.
- On-device models only: not yet good enough for receipts and cluttered fridges.
