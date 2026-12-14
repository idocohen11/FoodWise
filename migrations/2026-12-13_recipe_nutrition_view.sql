-- Creates the recipe_nutrition view used by search filters and recipe cards.
-- Same text as in schema.sql and nutrition/03_recipe_nutrition.sql.
USE foodwise;

-- View: nutrition per serving used by search, cards and filters.
-- USDA values when they can be trusted, otherwise the recipe's own figures:
--   USDA if at least 80% of the relevant lines have a weight
--   AND the USDA calories are within 2x of the recipe's calories (when it has them).
-- nutrition_source says which one was used ('usda' or 'recipe').
CREATE OR REPLACE VIEW recipe_nutrition AS
SELECT s.recipe_id, s.lines_counted, s.lines_total,
       ROUND(s.usda_kcal) AS usda_kcal,
       ROUND(s.usda_protein_g, 1) AS usda_protein_g,
       ROUND(s.usda_fat_g, 1) AS usda_fat_g,
       ROUND(s.usda_carbs_g, 1) AS usda_carbs_g,
       IF(s.use_usda, 'usda', 'recipe') AS nutrition_source,
       ROUND(IF(s.use_usda, s.usda_kcal, s.recipe_kcal)) AS kcal,
       ROUND(IF(s.use_usda, s.usda_protein_g, s.recipe_protein_g), 1) AS protein_g,
       ROUND(IF(s.use_usda, s.usda_fat_g, s.recipe_fat_g), 1) AS fat_g,
       ROUND(IF(s.use_usda, s.usda_carbs_g, s.recipe_carbs_g), 1) AS carbs_g
FROM (
    SELECT r.recipe_id,
           r.calories_per_serving AS recipe_kcal,
           r.protein_g_per_serving AS recipe_protein_g,
           r.fat_g_per_serving AS recipe_fat_g,
           r.carbs_g_per_serving AS recipe_carbs_g,
           u.kcal / NULLIF(r.base_servings, 0) AS usda_kcal,
           u.protein_g / NULLIF(r.base_servings, 0) AS usda_protein_g,
           u.fat_g / NULLIF(r.base_servings, 0) AS usda_fat_g,
           u.carbs_g / NULLIF(r.base_servings, 0) AS usda_carbs_g,
           COALESCE(u.lines_counted, 0) AS lines_counted,
           COALESCE(t.lines_total, 0) AS lines_total,
           COALESCE(u.kcal > 0
                    AND u.lines_counted >= 0.8 * t.lines_total
                    AND (r.calories_per_serving IS NULL
                         OR u.kcal / NULLIF(r.base_servings, 0)
                            BETWEEN r.calories_per_serving / 2 AND r.calories_per_serving * 2),
                    FALSE) AS use_usda
    FROM recipes r
    LEFT JOIN (
        SELECT g.recipe_id,
               SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END) AS kcal,
               SUM(CASE WHEN fn.nutrient_id = 1003 THEN g.grams * fn.amount / 100 END) AS protein_g,
               SUM(CASE WHEN fn.nutrient_id = 1004 THEN g.grams * fn.amount / 100 END) AS fat_g,
               SUM(CASE WHEN fn.nutrient_id = 1005 THEN g.grams * fn.amount / 100 END) AS carbs_g,
               COUNT(DISTINCT CASE WHEN g.grams > 0 THEN g.recipe_ingredient_id END) AS lines_counted
        FROM recipe_line_grams g
        JOIN food_nutrients fn ON fn.fdc_id = g.fdc_id
                              AND fn.nutrient_id IN (1003, 1004, 1005, 1008)
        GROUP BY g.recipe_id
    ) u ON u.recipe_id = r.recipe_id
    LEFT JOIN (
        SELECT x.recipe_id, COUNT(*) AS lines_total
        FROM recipe_ingredients x
        JOIN units ux ON ux.unit_code = x.unit
        WHERE ux.unit_kind <> 'negligible'
        GROUP BY x.recipe_id
    ) t ON t.recipe_id = r.recipe_id
) s;
