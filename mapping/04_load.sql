USE foodwise;

START TRANSACTION;

DELETE FROM ingredient_food_map;

INSERT INTO ingredient_food_map (ingredient_id, fdc_id, is_primary, match_method, confidence, weight_factor,
                                 max_grams_per_serving)
SELECT i.ingredient_id,
       m.fdc_id,
       TRUE,
       m.match_method,
       CASE
           WHEN m.match_method = 'manual'    THEN 1.000
           WHEN m.match_method = 'synonym'   THEN 0.950
           WHEN m.match_method = 'exact'     THEN 0.900
           WHEN m.match_method = 'inherited' THEN 0.850
           WHEN m.match_method IN ('prefix', 'plural') THEN 0.800
           WHEN m.match_method IN ('reversed', 'spices') THEN 0.700
           ELSE 0.600   -- cleaned_*
       END,
       COALESCE(w.weight_factor, 1.000),
       w.max_grams_per_serving
FROM map_final m
JOIN ingredients i              ON i.name = m.ingredient_name
LEFT JOIN map_weight_factors w  ON w.ingredient_name = m.ingredient_name;

COMMIT;

-- Проверка 1: сколько строк загружено, по способам
SELECT match_method, COUNT(*) AS rows_loaded
FROM ingredient_food_map
GROUP BY match_method;

-- Проверка 2: какая доля строк рецептов теперь связана с USDA
SELECT COUNT(*) AS recipe_lines,
       SUM(EXISTS (SELECT 1 FROM ingredient_food_map fm
                   WHERE fm.ingredient_id = ri.ingredient_id
                     AND fm.is_primary)) AS mapped_lines
FROM recipe_ingredients ri;

-- Remove the intermediate tables: they are rebuilt by 01–03 on every run,
-- and the database (and the ERD in Workbench / Query Explorer) keeps only
-- the project tables. The curated lists live in the SQL files, not in the DB.
DROP TABLE IF EXISTS map_final, map_choice, map_candidates, map_variants,
                     map_manual, map_synonyms, map_weight_factors;
