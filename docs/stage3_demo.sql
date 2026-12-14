-- FoodWise · Stage 3 demo in MySQL Workbench
-- Run one statement at a time: put the cursor on it and press ⌘ + Enter.
USE foodwise;

-- ---------------------------------------------------------
-- 1. What is in the database: 16 tables and 1 view
-- ---------------------------------------------------------
SHOW FULL TABLES;

-- ---------------------------------------------------------
-- 2. How much data: rows per table (requirement: at least 100 000)
-- ---------------------------------------------------------
WITH counts AS (
    SELECT 'food_nutrients' AS table_name, COUNT(*) AS row_count FROM food_nutrients
    UNION ALL SELECT 'food_portions',       COUNT(*) FROM food_portions
    UNION ALL SELECT 'food_items',          COUNT(*) FROM food_items
    UNION ALL SELECT 'recipe_ingredients',  COUNT(*) FROM recipe_ingredients
    UNION ALL SELECT 'recipe_steps',        COUNT(*) FROM recipe_steps
    UNION ALL SELECT 'ingredients',         COUNT(*) FROM ingredients
    UNION ALL SELECT 'recipes',             COUNT(*) FROM recipes
    UNION ALL SELECT 'nutrients',           COUNT(*) FROM nutrients
    UNION ALL SELECT 'ingredient_food_map', COUNT(*) FROM ingredient_food_map
    UNION ALL SELECT 'countries',           COUNT(*) FROM countries
    UNION ALL SELECT 'food_categories',     COUNT(*) FROM food_categories
    UNION ALL SELECT 'pantry',              COUNT(*) FROM pantry
    UNION ALL SELECT 'units',               COUNT(*) FROM units
    UNION ALL SELECT 'recipe_categories',   COUNT(*) FROM recipe_categories
    UNION ALL SELECT 'favorites',           COUNT(*) FROM favorites
    UNION ALL SELECT 'users',               COUNT(*) FROM users
)
SELECT table_name, row_count FROM counts
UNION ALL
SELECT 'TOTAL', SUM(row_count) FROM counts
ORDER BY row_count DESC;

-- ---------------------------------------------------------
-- 3. Relationships: every foreign key
-- ---------------------------------------------------------
SELECT table_name, column_name, referenced_table_name, referenced_column_name
FROM information_schema.key_column_usage
WHERE table_schema = 'foodwise' AND referenced_table_name IS NOT NULL
ORDER BY table_name, column_name;

-- ---------------------------------------------------------
-- 4. Real data: one recipe and its ingredients (Spaghetti carbonara)
-- ---------------------------------------------------------
SELECT r.recipe_id, r.name, c.name AS country, rc.name AS category,
       r.base_servings, r.prep_minutes, r.cook_minutes
FROM recipes r
JOIN countries c          ON c.country_code = r.country_code
JOIN recipe_categories rc ON rc.category_id = r.category_id
WHERE r.recipe_id = 1;

SELECT ri.line_no, i.name AS ingredient, ri.quantity, ri.unit, ri.note
FROM recipe_ingredients ri
JOIN ingredients i ON i.ingredient_id = ri.ingredient_id
WHERE ri.recipe_id = 1
ORDER BY ri.line_no;

-- ---------------------------------------------------------
-- 5. The bridge to USDA: ingredient -> USDA food, how it was matched
-- ---------------------------------------------------------
SELECT i.name AS ingredient, f.description AS usda_food,
       fm.match_method, fm.confidence, fm.weight_factor, fm.max_grams_per_serving
FROM ingredient_food_map fm
JOIN ingredients i ON i.ingredient_id = fm.ingredient_id
JOIN food_items f  ON f.fdc_id = fm.fdc_id
WHERE i.name IN ('Spaghetti', 'Guanciale', 'Egg yolks', 'Pecorino romano', 'Black pepper',
                 'Coriander', 'Warm water', 'Oil for frying', 'Whole chicken')
ORDER BY i.name;

-- Coverage: share of recipe lines linked to a USDA food
SELECT COUNT(*) AS recipe_lines,
       SUM(fm.fdc_id IS NOT NULL) AS linked_lines,
       ROUND(100 * SUM(fm.fdc_id IS NOT NULL) / COUNT(*), 1) AS linked_pct
FROM recipe_ingredients ri
LEFT JOIN ingredient_food_map fm ON fm.ingredient_id = ri.ingredient_id AND fm.is_primary;

-- ---------------------------------------------------------
-- 6. Grams of each line (the view) and the USDA portions behind them
-- ---------------------------------------------------------
SELECT i.name AS ingredient, ri.quantity, ri.unit, ROUND(g.grams, 1) AS grams
FROM recipe_line_grams g
JOIN recipe_ingredients ri ON ri.recipe_ingredient_id = g.recipe_ingredient_id
JOIN ingredients i         ON i.ingredient_id = ri.ingredient_id
WHERE g.recipe_id = 1;

SELECT f.description, fp.amount, fp.modifier, fp.gram_weight, fp.unit_code
FROM food_portions fp
JOIN food_items f ON f.fdc_id = fp.fdc_id
WHERE f.description IN ('Onions, raw', 'Egg, yolk, raw, fresh', 'Garlic, raw')
ORDER BY f.description, fp.seq_num;

-- ---------------------------------------------------------
-- 7. The query used by the application: nutrition per serving (recipe page)
--    backend/sql/queries.py · RECIPE_NUTRITION_TOTALS
-- ---------------------------------------------------------
SELECT r.recipe_id, r.name, r.base_servings,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END) / r.base_servings) AS kcal,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1003 THEN g.grams * fn.amount / 100 END) / r.base_servings, 1) AS protein_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1004 THEN g.grams * fn.amount / 100 END) / r.base_servings, 1) AS fat_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1005 THEN g.grams * fn.amount / 100 END) / r.base_servings, 1) AS carbs_g,
       r.calories_per_serving AS dataset_kcal
FROM recipes r
JOIN recipe_line_grams g ON g.recipe_id = r.recipe_id
JOIN food_nutrients fn   ON fn.fdc_id = g.fdc_id
                        AND fn.nutrient_id IN (1003, 1004, 1005, 1008)
WHERE r.recipe_id = 1
GROUP BY r.recipe_id;

-- Where the calories come from (one row per recipe line, share of the total)
SELECT i.name AS ingredient,
       ROUND(MAX(g.grams)) AS grams,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END) / r.base_servings) AS kcal,
       ROUND(100 * SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END)
                 / SUM(SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END)) OVER (), 1) AS kcal_pct
FROM recipe_ingredients ri
JOIN recipes r                ON r.recipe_id = ri.recipe_id
JOIN ingredients i            ON i.ingredient_id = ri.ingredient_id
LEFT JOIN recipe_line_grams g ON g.recipe_ingredient_id = ri.recipe_ingredient_id
LEFT JOIN food_nutrients fn   ON fn.fdc_id = g.fdc_id
                             AND fn.nutrient_id IN (1003, 1004, 1005, 1008)
WHERE ri.recipe_id = 231
GROUP BY ri.recipe_ingredient_id
ORDER BY kcal DESC;
