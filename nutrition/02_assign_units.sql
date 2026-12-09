-- For every (USDA food, recipe unit) pair that recipes actually use,
-- pick the USDA portion that stands for one unit, e.g.
--   Onion + piece -> "1 medium (2-1/2" dia)" = 110 g
--   Garlic + clove -> "1 clove" = 3 g
--   Butter + tbsp -> "1 tbsp" = 14.2 g
-- Re-runnable: clears previous choices first.
USE foodwise;

DROP TEMPORARY TABLE IF EXISTS unit_pick;
CREATE TEMPORARY TABLE unit_pick AS
SELECT portion_id, unit_code
FROM (
    SELECT fp.portion_id, u.unit_code,
           ROW_NUMBER() OVER (
               PARTITION BY fp.fdc_id, u.unit_code
               ORDER BY (fp.modifier LIKE '%medium%') DESC,
                        (fp.modifier LIKE '%fruit%') DESC,
                        fp.seq_num
           ) AS rn
    FROM (SELECT DISTINCT fm.fdc_id, ri.unit
          FROM recipe_ingredients ri
          JOIN ingredient_food_map fm
            ON fm.ingredient_id = ri.ingredient_id AND fm.is_primary) used
    JOIN units u          ON u.unit_code = used.unit
    JOIN food_portions fp ON fp.fdc_id = used.fdc_id
    WHERE fp.amount > 0
      AND CASE u.unit_code
            WHEN 'tbsp'  THEN fp.modifier REGEXP '^(tbsp|tablespoon)'
            WHEN 'tsp'   THEN fp.modifier REGEXP '^(tsp|teaspoon)'
            WHEN 'clove' THEN fp.modifier REGEXP '\\bcloves?\\b'
            WHEN 'sprig' THEN fp.modifier REGEXP '\\bsprigs?\\b'
            WHEN 'slice' THEN fp.modifier REGEXP '^slice'
            -- piece: a whole item, so skip measures and parts
            WHEN 'piece' THEN NOT fp.modifier REGEXP
                '\\b(cups?|tbsp|tablespoons?|tsp|teaspoons?|oz|fl|lb|quart|ml|milliliters?|slices?|servings?|nlea|leaf|leaves|strips?|wedge|floweret|sprigs?|cloves?|pat|stick|packets?|package|chopped|diced|yields?|can|bottle|jar|container|half|skin)\\b'
            ELSE FALSE
          END
) ranked
WHERE rn = 1;

START TRANSACTION;
UPDATE food_portions SET unit_code = NULL WHERE unit_code IS NOT NULL;
UPDATE food_portions fp
JOIN unit_pick p ON p.portion_id = fp.portion_id
SET fp.unit_code = p.unit_code;
COMMIT;

-- Check 1: recipe units missing from the units table (should be empty)
SELECT ri.unit AS unknown_unit, COUNT(*) AS line_count
FROM recipe_ingredients ri
LEFT JOIN units u ON u.unit_code = ri.unit
WHERE u.unit_code IS NULL
GROUP BY ri.unit;

-- Check 2: chosen portions, for review
SELECT DISTINCT i.name AS ingredient, fp.unit_code, fp.amount, fp.modifier,
       ROUND(fp.gram_weight / fp.amount, 1) AS grams_each
FROM food_portions fp
JOIN ingredient_food_map fm ON fm.fdc_id = fp.fdc_id AND fm.is_primary
JOIN ingredients i          ON i.ingredient_id = fm.ingredient_id
WHERE fp.unit_code IS NOT NULL
ORDER BY fp.unit_code, i.name;

-- Check 3: per unit, how many mapped recipe lines can now be turned into grams
SELECT ri.unit, COUNT(*) AS line_count,
       SUM(fp.portion_id IS NOT NULL OR u.default_grams IS NOT NULL) AS with_grams
FROM recipe_ingredients ri
JOIN ingredient_food_map fm ON fm.ingredient_id = ri.ingredient_id AND fm.is_primary
LEFT JOIN units u           ON u.unit_code = ri.unit
LEFT JOIN food_portions fp  ON fp.fdc_id = fm.fdc_id AND fp.unit_code = ri.unit
GROUP BY ri.unit
ORDER BY line_count DESC;
