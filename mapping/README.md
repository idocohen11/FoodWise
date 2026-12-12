# Ingredient → USDA mapping

Fills `ingredient_food_map` (recipe ingredients → USDA SR Legacy foods).
Matching is by ingredient **name**, so it can be rerun after any reimport.

Run in order:

1. `01_candidates.sql` – name variants and candidate USDA foods
   - variants: `original` name, `synonym` (curated table `map_synonyms`: British names,
     names USDA writes differently), `cleaned` (no descriptive words: "Warm water" → "water")
   - rules: `exact`, `prefix` ("Garlic" → "Garlic, raw"), `plural`, `reversed`
     ("Black beans" → "Beans, black"), `spices` ("Turmeric" → "Spices, turmeric, ground")
2. `02_choose.sql` – one primary food per ingredient (ROW_NUMBER ranking)
3. `03_manual.sql` – manual choices, then the final list by priority:
   manual → synonym/original → `inherited` (cleaned name equals a mapped ingredient:
   "Minced beef" → as "Beef") → cleaned; result in `map_final`
4. `04_load.sql` – loads `ingredient_food_map` in one transaction, then drops the
   intermediate `map_*` tables (run 01–04 together)
   (`confidence` from 1.0 for manual to 0.6 for cleaned names; `weight_factor` from
   `map_weight_factors`: share of the weight that is eaten, e.g. frying oil 0.25, meat on the bone 0.7)

Example:

    docker exec -i -e MYSQL_PWD=... foodwise-mysql mysql -uroot --default-character-set=utf8mb4 < mapping/01_candidates.sql
