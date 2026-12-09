-- Migration for an existing FoodWise database (a fresh one gets this from schema.sql).
-- Ingredients are now identified by name instead of the UniTools line id.
-- Clears recipe ingredient data (USDA tables are kept); afterwards run:
--   python import_data.py --skip-download --recipes-only --reset-data
--   seed_demo_data.sql, mapping/01-04, nutrition/02_assign_units.sql
USE foodwise;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE ingredient_food_map;
TRUNCATE TABLE recipe_ingredients;
TRUNCATE TABLE pantry;
TRUNCATE TABLE ingredients;
SET FOREIGN_KEY_CHECKS = 1;

ALTER TABLE ingredients
    DROP INDEX uq_ingredients_source_id,
    DROP INDEX idx_ingredients_name,
    ADD CONSTRAINT uq_ingredients_name UNIQUE (name);
