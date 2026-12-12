-- Migration for an existing FoodWise database (a fresh one gets this from schema.sql).
-- Upper limit of the eaten amount per serving (absorbed frying fat).
-- Afterwards rerun mapping/01–04 and nutrition/03_recipe_nutrition.sql (the view uses the column).
USE foodwise;

ALTER TABLE ingredient_food_map
    ADD COLUMN max_grams_per_serving DECIMAL(6,1) NULL AFTER weight_factor,
    ADD CONSTRAINT chk_ingredient_food_map_max_grams
        CHECK (max_grams_per_serving IS NULL OR max_grams_per_serving > 0);
