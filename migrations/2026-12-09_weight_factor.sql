-- Migration for an existing FoodWise database (a fresh one gets this from schema.sql).
-- Share of the ingredient weight that is eaten as the mapped USDA food.
-- Afterwards rerun mapping/03_manual.sql and mapping/04_load.sql.
USE foodwise;

ALTER TABLE ingredient_food_map
    ADD COLUMN weight_factor DECIMAL(4,3) NOT NULL DEFAULT 1.000 AFTER confidence,
    ADD CONSTRAINT chk_ingredient_food_map_weight_factor
        CHECK (weight_factor > 0 AND weight_factor <= 1);
