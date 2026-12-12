-- Nutrition of recipes from USDA values.
-- Run after mapping/ and nutrition/02_assign_units.sql.
USE foodwise;

-- Grams of every recipe line that is linked to a USDA food:
--   quantity × weight of one unit (USDA portion, or the unit's default)
--            × weight_factor (share that is eaten: frying oil, bones),
--   at most max_grams_per_serving × servings (absorbed frying fat).
CREATE OR REPLACE VIEW recipe_line_grams AS
SELECT ri.recipe_id, ri.recipe_ingredient_id, fm.fdc_id,
       LEAST(
           ri.quantity
             * COALESCE(fp.gram_weight / fp.amount, u.default_grams)
             * fm.weight_factor,
           -- at most max_grams_per_serving per serving (frying fat),
           -- no limit when it is NULL or servings are unknown
           COALESCE(fm.max_grams_per_serving * NULLIF(r.base_servings, 0), 1e9)
       ) AS grams
FROM recipe_ingredients ri
JOIN recipes r              ON r.recipe_id = ri.recipe_id
JOIN ingredient_food_map fm ON fm.ingredient_id = ri.ingredient_id AND fm.is_primary
JOIN units u                ON u.unit_code = ri.unit
LEFT JOIN food_portions fp  ON fp.fdc_id = fm.fdc_id AND fp.unit_code = ri.unit;

-- Feature query: recipes with the most protein per serving.
-- Only recipes where at least 80% of the lines (pinches and "to taste" excluded)
-- have a weight, so the totals are not understated.
SELECT r.recipe_id, r.name, r.base_servings,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END) / r.base_servings) AS kcal,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1003 THEN g.grams * fn.amount / 100 END) / r.base_servings, 1) AS protein_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1004 THEN g.grams * fn.amount / 100 END) / r.base_servings, 1) AS fat_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1005 THEN g.grams * fn.amount / 100 END) / r.base_servings, 1) AS carbs_g,
       COUNT(DISTINCT CASE WHEN g.grams > 0 THEN g.recipe_ingredient_id END) AS lines_counted,
       (SELECT COUNT(*)
        FROM recipe_ingredients x
        JOIN units ux ON ux.unit_code = x.unit
        WHERE x.recipe_id = r.recipe_id
          AND ux.unit_kind <> 'negligible') AS lines_total
FROM recipes r
JOIN recipe_line_grams g ON g.recipe_id = r.recipe_id
JOIN food_nutrients fn   ON fn.fdc_id = g.fdc_id
                        AND fn.nutrient_id IN (1003, 1004, 1005, 1008)
GROUP BY r.recipe_id
HAVING lines_counted >= 0.8 * lines_total
ORDER BY protein_g DESC
LIMIT 10;
