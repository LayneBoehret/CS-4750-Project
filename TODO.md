# Data Cleaning TODO

Steps to finish before filling tables from `data/processed/restaurants_review.csv`.

## 1. Schema decisions

- [ ] Decide how to handle `price_range`: it's empty for all 201 rows, but the schema has it as `NOT NULL CHECK (1-4)`. Fill it in by hand or make the column nullable.
- [ ] Decide how `Restaurant_Hours` stores split shifts (22 rows, e.g. `11:30-14:30,17:00-21:30`). The primary key `(restaurant_id, day_of_week)` allows only one time range per day.
- [ ] Decide how to store 24/7 restaurants (9 rows).

## 2. Fix missing required fields

- [ ] Fill empty city/state with `Charlottesville` / `VA` (~25 rows)
- [ ] Look up the missing ZIP codes (26 rows)
- [ ] Look up or drop the 9 rows with no street:
  - [ ] Michie Tavern
  - [ ] Lime Leaf
  - [ ] Bento Sushi
  - [ ] Buffalo Wild Wings
  - [ ] Inka Grill
  - [ ] Basta Pasta
  - [ ] Currylicious
  - [ ] Aromas Cafe and Catering
  - [ ] Ciaccia Pizza and Focaccia
- [ ] Look up or drop the row with no name (`way/1292502367`, 1138 East High Street)
- [ ] Give the one row with no cuisine a cuisine (every restaurant needs at least one)

## 3. Reshape for the other tables

- [ ] Parse `opening_hours` into one `Restaurant_Hours` row per day
  - [ ] Expand day ranges (`Mo-Fr`), lists (`Mo,Sa`) and `off`
  - [ ] Treat entries with no days listed (`11:00-22:00`) as every day
  - [ ] Handle mixed separators (`, ` / `; ` / `;`)
  - [ ] Convert times past midnight (`24:00`, `26:00`) so they pass the `< 24:00:00` check
  - [ ] Give the 37 rows with no hours no `Restaurant_Hours` rows
- [ ] Split `cuisine` on `;` to fill `Cuisine` (57 distinct values) and `Serves`
  - [ ] Optional: merge near-duplicates (`steak`/`steak_house`, `chicken`/`fried_chicken`)

## 4. Minor cleanup (optional)

- [ ] Cut ZIP+4 codes to 5 digits (26 rows)
- [ ] Make phone formats consistent (`+1 434-…` vs `+1-434-…`)
- [ ] Split the one phone field that has two numbers
- [ ] Decide what to do with `unit` (append to `street` or drop)
- [ ] Decide whether to keep `osm_id` and `website` (not in the schema)
- [ ] Check whether the no-street Buffalo Wild Wings and Inka Grill rows are duplicates of the other entry with the same name

## 5. Load

- [ ] Generate `db/seed.sql` from the cleaned data
- [ ] Load `db/schema.sql` then `db/seed.sql` and check for errors
