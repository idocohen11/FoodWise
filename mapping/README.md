# Ingredient → USDA mapping

Fills `ingredient_food_map` (recipe ingredients → USDA SR Legacy foods).
Matching is by ingredient **name**, so it can be rerun after any reimport.

Run in order:

1. `01_candidates.sql` – candidate USDA foods by name rules (`prefix`, `plural`, `reversed`)
2. `02_choose.sql` – one primary food per ingredient (ROW_NUMBER ranking)
3. `03_manual.sql` – manual corrections (`manual`), result in `map_final`
4. `04_load.sql` – loads `ingredient_food_map` in one transaction

Example:

    docker exec -i -e MYSQL_PWD=... foodwise-mysql mysql -uroot --default-character-set=utf8mb4 < mapping/01_candidates.sql
