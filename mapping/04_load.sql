USE foodwise;

START TRANSACTION;

DELETE FROM ingredient_food_map;

INSERT INTO ingredient_food_map (ingredient_id, fdc_id, is_primary, match_method, confidence)
SELECT i.ingredient_id,
       m.fdc_id,
       TRUE,
       m.match_method,
       CASE m.match_method
           WHEN 'manual'   THEN 1.000
           WHEN 'prefix'   THEN 0.800
           WHEN 'plural'   THEN 0.800
           WHEN 'reversed' THEN 0.700
       END
FROM map_final m
JOIN ingredients i ON i.name = m.ingredient_name;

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
