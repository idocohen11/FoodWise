# Units and portion weights

Turns recipe quantities (`2 piece`, `1 tbsp`, `200 g`) into grams, so nutrition
can be calculated from USDA values per 100 g.

- `units` – recipe units with their kind and a default weight in grams.
- `food_portions` – USDA SR Legacy `food_portion.csv` (about 14 400 rows):
  weight of typical portions, e.g. "1 medium onion = 110 g".
  `unit_code` marks the portion that stands for one recipe unit of that food.

Run in order (after `mapping/`):

1. `01_tables.sql` – creates `units` and `food_portions`
2. `load_portions.py` – loads `food_portion.csv` (one transaction)
3. `02_assign_units.sql` – picks one portion per food and recipe unit, then prints checks
4. `03_recipe_nutrition.sql` – view `recipe_line_grams` (grams of every linked recipe line)
   and the feature query "most protein per serving"

Grams of a recipe line = quantity × weight of the chosen USDA portion
(or `units.default_grams` when there is none) × `ingredient_food_map.weight_factor`.
