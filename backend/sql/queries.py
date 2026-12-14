"""Adapted from FoodWise_Day5_Complex_Queries.sql (queries 1, 2, 3, 5).

Only trusted SQL constants are composed. All client values use connector bindings.
"""

HEALTH = "SELECT 1 AS connected"
DEMO_USER = "SELECT user_id FROM users WHERE username = %s"
RECIPE_EXISTS = "SELECT recipe_id FROM recipes WHERE recipe_id = %s"
INGREDIENT_EXISTS = "SELECT ingredient_id FROM ingredients WHERE ingredient_id = %s"
INGREDIENT_SEARCH = """
SELECT ingredient_id, name AS ingredient_name
FROM ingredients
WHERE name LIKE %s ESCAPE '!'
ORDER BY name, ingredient_id
LIMIT %s OFFSET %s
"""

RECIPE_COLUMNS = """
    r.recipe_id, r.source_slug, r.name AS recipe_name, r.native_name,
    r.summary, r.difficulty, r.base_servings, r.country_code,
    c.name AS country, rc.name AS category, r.prep_minutes, r.cook_minutes,
    COALESCE(r.prep_minutes, 0) + COALESCE(r.cook_minutes, 0) AS total_minutes,
    r.calories_per_serving, r.protein_g_per_serving,
    r.fat_g_per_serving, r.carbs_g_per_serving,
    n.kcal, n.protein_g, n.fat_g, n.carbs_g, n.nutrition_source
"""
# recipe_nutrition (a view) picks USDA values or the recipe's own figures per recipe.
RECIPE_JOINS = """
    FROM recipes r
    LEFT JOIN countries c ON c.country_code = r.country_code
    LEFT JOIN recipe_categories rc ON rc.category_id = r.category_id
    LEFT JOIN recipe_nutrition n ON n.recipe_id = r.recipe_id
"""

# Day 5 query 3: optional SQL filters; nutrition per serving from recipe_nutrition
# (USDA calculation, or the recipe's figures where the calculation is not reliable).
RECIPE_SEARCH = "SELECT " + RECIPE_COLUMNS + RECIPE_JOINS + """
WHERE (%(name)s IS NULL OR r.name LIKE %(name)s ESCAPE '!')
  AND (%(country)s IS NULL OR r.country_code = %(country)s OR c.name = %(country)s)
  AND (%(category)s IS NULL OR rc.name = %(category)s)
  AND (%(max_minutes)s IS NULL OR
       COALESCE(r.prep_minutes, 0) + COALESCE(r.cook_minutes, 0) <= %(max_minutes)s)
  AND (%(max_calories)s IS NULL OR n.kcal <= %(max_calories)s)
  AND (%(min_protein)s IS NULL OR n.protein_g >= %(min_protein)s)
  AND (%(max_fat)s IS NULL OR n.fat_g <= %(max_fat)s)
  AND (%(max_carbs)s IS NULL OR n.carbs_g <= %(max_carbs)s)
ORDER BY n.protein_g IS NULL, n.protein_g DESC, total_minutes ASC,
         n.kcal ASC, r.recipe_id ASC
LIMIT %(limit)s OFFSET %(offset)s
"""
RECIPE_DETAILS = "SELECT " + RECIPE_COLUMNS + RECIPE_JOINS + " WHERE r.recipe_id = %s"
RECIPE_INGREDIENTS = """
SELECT ri.recipe_ingredient_id, ri.line_no, i.ingredient_id, i.name AS ingredient_name,
       ri.quantity, ri.unit, ri.scaling, ri.note
FROM recipe_ingredients ri
JOIN ingredients i ON i.ingredient_id = ri.ingredient_id
WHERE ri.recipe_id = %s
ORDER BY ri.line_no, ri.recipe_ingredient_id
"""
RECIPE_STEPS = """
SELECT step_no, instruction, minutes FROM recipe_steps
WHERE recipe_id = %s ORDER BY step_no
"""

# Nutrition from USDA (needs mapping/ and nutrition/ scripts, view recipe_line_grams).
# One row per recipe line, per serving. LEFT JOINs keep lines without a USDA food,
# so the page can show what was not counted and why.
RECIPE_NUTRITION_LINES = """
SELECT ri.recipe_ingredient_id, ri.line_no, i.name AS ingredient_name,
       ri.quantity, ri.unit,
       MAX(f.description) AS usda_food,
       CASE
           WHEN u.unit_kind = 'negligible' THEN 'negligible'
           WHEN MAX(g.fdc_id) IS NULL THEN 'no_usda_food'
           WHEN MAX(g.grams) IS NULL THEN 'no_weight'
           ELSE 'counted'
       END AS status,
       ROUND(MAX(g.grams), 1) AS grams,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 1) AS kcal,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1003 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 2) AS protein_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1004 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 2) AS fat_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1005 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 2) AS carbs_g
FROM recipe_ingredients ri
JOIN recipes r                ON r.recipe_id = ri.recipe_id
JOIN ingredients i            ON i.ingredient_id = ri.ingredient_id
LEFT JOIN units u             ON u.unit_code = ri.unit
LEFT JOIN recipe_line_grams g ON g.recipe_ingredient_id = ri.recipe_ingredient_id
LEFT JOIN food_items f        ON f.fdc_id = g.fdc_id
LEFT JOIN food_nutrients fn   ON fn.fdc_id = g.fdc_id
                             AND fn.nutrient_id IN (1003, 1004, 1005, 1008)
WHERE ri.recipe_id = %s
GROUP BY ri.recipe_ingredient_id, ri.line_no, i.name, ri.quantity, ri.unit,
         u.unit_kind, r.base_servings
ORDER BY kcal DESC, ri.line_no  -- NULLs (not counted) sort last in DESC
"""
# Totals per serving and coverage: lines with a weight vs. all lines that matter
# (pinches and "to taste" excluded). LEFT JOINs return a row even with no USDA data.
RECIPE_NUTRITION_TOTALS = """
SELECT r.recipe_id, r.base_servings,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0)) AS kcal,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1003 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 1) AS protein_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1004 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 1) AS fat_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1005 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 1) AS carbs_g,
       COUNT(DISTINCT CASE WHEN g.grams > 0 THEN g.recipe_ingredient_id END) AS lines_counted,
       (SELECT COUNT(*)
        FROM recipe_ingredients x
        JOIN units ux ON ux.unit_code = x.unit
        WHERE x.recipe_id = r.recipe_id
          AND ux.unit_kind <> 'negligible') AS lines_total
FROM recipes r
LEFT JOIN recipe_line_grams g ON g.recipe_id = r.recipe_id
LEFT JOIN food_nutrients fn   ON fn.fdc_id = g.fdc_id
                             AND fn.nutrient_id IN (1003, 1004, 1005, 1008)
WHERE r.recipe_id = %s
GROUP BY r.recipe_id, r.base_servings
"""

# Recipes with the most protein per serving, calculated from USDA values.
# Only recipes where at least 80% of the relevant lines have a weight, so that
# incomplete calculations do not look like light recipes.
RECIPE_PROTEIN_RANKING = """
SELECT r.recipe_id, r.name AS recipe_name, r.base_servings,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1008 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0)) AS kcal,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1003 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 1) AS protein_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1004 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 1) AS fat_g,
       ROUND(SUM(CASE WHEN fn.nutrient_id = 1005 THEN g.grams * fn.amount / 100 END)
             / NULLIF(r.base_servings, 0), 1) AS carbs_g,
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
GROUP BY r.recipe_id, r.name, r.base_servings
HAVING lines_counted >= 0.8 * lines_total
ORDER BY protein_g DESC, r.recipe_id
LIMIT %s
"""

UNIT_EXISTS = "SELECT 1 FROM units WHERE unit_code = %s"
UNITS_LIST = "SELECT unit_code, unit_kind, default_grams FROM units ORDER BY unit_kind, unit_code"
PANTRY_LIST = """
SELECT p.ingredient_id, i.name AS ingredient_name, p.quantity, p.unit, p.updated_at,
       f.description AS usda_food
FROM pantry p JOIN ingredients i ON i.ingredient_id = p.ingredient_id
LEFT JOIN ingredient_food_map fm ON fm.ingredient_id = p.ingredient_id AND fm.is_primary
LEFT JOIN food_items f ON f.fdc_id = fm.fdc_id
WHERE p.user_id = %s ORDER BY i.name, i.ingredient_id
LIMIT %s OFFSET %s
"""
PANTRY_UPSERT = """
INSERT INTO pantry (user_id, ingredient_id, quantity, unit)
VALUES (%s, %s, %s, %s)
ON DUPLICATE KEY UPDATE quantity = %s, unit = %s, updated_at = CURRENT_TIMESTAMP
"""
PANTRY_DELETE = "DELETE FROM pantry WHERE user_id = %s AND ingredient_id = %s"

# Pantry matching works on FOODS, not ingredient records: a recipe line and a pantry
# item are the same food when they share the primary USDA food (Onions, Red onion and
# Large onions are all "Onions, raw"); ingredients without a USDA food match only themselves.
# food_key = the USDA fdc_id, or minus the ingredient_id (never clashes: both are positive).
# Grams use the same units and USDA portions as the nutrition calculation (no weight_factor:
# here we count what is bought, bones included).
FOOD_NEEDS_CTE = """
food_needs AS (
    SELECT ri.recipe_id,
           COALESCE(fm.fdc_id, -ri.ingredient_id) AS food_key,
           GROUP_CONCAT(DISTINCT i.name ORDER BY i.name SEPARATOR ', ') AS ingredient_name,
           COUNT(*) AS line_count,
           MAX(ri.quantity) AS quantity, MAX(ri.unit) AS unit,
           SUM(ri.quantity * COALESCE(fp.gram_weight / fp.amount, u.default_grams)) AS needed_grams,
           SUM(ri.quantity IS NULL
               OR COALESCE(fp.gram_weight / fp.amount, u.default_grams) IS NULL) AS lines_without_weight,
           MIN(COALESCE(u.unit_kind = 'negligible', FALSE)) AS is_basic
    FROM recipe_ingredients ri
    JOIN ingredients i               ON i.ingredient_id = ri.ingredient_id
    LEFT JOIN ingredient_food_map fm ON fm.ingredient_id = ri.ingredient_id AND fm.is_primary
    LEFT JOIN units u                ON u.unit_code = ri.unit
    LEFT JOIN food_portions fp       ON fp.fdc_id = fm.fdc_id AND fp.unit_code = ri.unit
    GROUP BY ri.recipe_id, food_key
)"""
PANTRY_STOCK_CTE = """
pantry_stock AS (
    SELECT COALESCE(fm.fdc_id, -p.ingredient_id) AS food_key,
           GROUP_CONCAT(DISTINCT i.name ORDER BY i.name SEPARATOR ', ') AS pantry_name,
           SUM(p.quantity * COALESCE(fp.gram_weight / fp.amount, u.default_grams)) AS have_grams,
           SUM(p.quantity IS NULL
               OR COALESCE(fp.gram_weight / fp.amount, u.default_grams) IS NULL) AS items_without_amount
    FROM pantry p
    JOIN ingredients i               ON i.ingredient_id = p.ingredient_id
    LEFT JOIN ingredient_food_map fm ON fm.ingredient_id = p.ingredient_id AND fm.is_primary
    LEFT JOIN units u                ON u.unit_code = p.unit
    LEFT JOIN food_portions fp       ON fp.fdc_id = fm.fdc_id AND fp.unit_code = p.unit
    WHERE p.user_id = %s
    GROUP BY food_key
)"""
# Status of one needed food: missing, short (known amounts, not enough), or covered
# (enough, or an amount that cannot be compared — then presence is what counts).
FOOD_STATUS = """
    CASE
        WHEN s.food_key IS NULL THEN 'missing'
        WHEN n.lines_without_weight = 0 AND s.items_without_amount = 0
             AND s.have_grams < n.needed_grams THEN 'short'
        ELSE 'covered'
    END"""

# Day 5 query 1, by food: salt, pepper and other "to taste" / pinch lines do not count.
PANTRY_MATCH = "WITH " + FOOD_NEEDS_CTE + "," + PANTRY_STOCK_CTE + """
SELECT r.recipe_id, r.name AS recipe_name,
       COUNT(*) AS total_ingredients,
       CAST(SUM(st.status = 'covered') AS SIGNED) AS ingredients_in_pantry,
       CAST(SUM(st.status <> 'covered') AS SIGNED) AS missing_ingredients,
       CAST(SUM(st.status = 'short') AS SIGNED) AS short_ingredients,
       ROUND(100.0 * SUM(st.status = 'covered') / COUNT(*), 1) AS pantry_match_percent
FROM recipes r
JOIN (
    SELECT n.recipe_id, """ + FOOD_STATUS + """ AS status
    FROM food_needs n
    LEFT JOIN pantry_stock s ON s.food_key = n.food_key
    WHERE NOT n.is_basic
) st ON st.recipe_id = r.recipe_id
GROUP BY r.recipe_id, r.name
ORDER BY pantry_match_percent DESC, missing_ingredients ASC,
         total_ingredients ASC, r.name, r.recipe_id
LIMIT %s OFFSET %s
"""

# Day 5 query 2 as a shopping list: foods the pantry lacks or has too little of,
# with how much to buy (grams when both amounts are known).
MISSING_INGREDIENTS = "WITH " + FOOD_NEEDS_CTE + "," + PANTRY_STOCK_CTE + """
SELECT n.recipe_id, n.food_key, n.ingredient_name AS missing_ingredient,
       IF(n.line_count = 1, n.quantity, NULL) AS quantity,
       IF(n.line_count = 1, n.unit, NULL) AS unit,
       """ + FOOD_STATUS + """ AS status,
       ROUND(n.needed_grams) AS needed_grams,
       ROUND(s.have_grams) AS have_grams,
       CASE WHEN n.lines_without_weight = 0
            THEN ROUND(n.needed_grams - COALESCE(s.have_grams, 0)) END AS to_buy_grams,
       -- the same amount in the recipe's own unit (e.g. 4 pieces), when the food has one line
       CASE WHEN n.line_count = 1 AND n.lines_without_weight = 0 AND n.needed_grams > 0
            THEN ROUND(n.quantity * (n.needed_grams - COALESCE(s.have_grams, 0)) / n.needed_grams, 2)
       END AS to_buy_quantity
FROM food_needs n
LEFT JOIN pantry_stock s ON s.food_key = n.food_key
WHERE n.recipe_id = %s
  AND NOT n.is_basic
  AND """ + FOOD_STATUS + """ <> 'covered'
ORDER BY status, missing_ingredient
"""

FAVORITES_LIST = "SELECT " + RECIPE_COLUMNS + ", f.created_at " + RECIPE_JOINS + """
JOIN favorites f ON f.recipe_id = r.recipe_id
WHERE f.user_id = %s
ORDER BY f.created_at DESC, r.recipe_id
LIMIT %s OFFSET %s
"""
FAVORITES_ADD = """
INSERT INTO favorites (user_id, recipe_id) VALUES (%s, %s)
ON DUPLICATE KEY UPDATE recipe_id = %s
"""
FAVORITES_DELETE = "DELETE FROM favorites WHERE user_id = %s AND recipe_id = %s"

# Day 5 query 5: AVG ignores unknown nutrition; unknown time contributes zero.
PREFERENCES = """
SELECT rc.name AS category, COUNT(*) AS favorite_count,
       ROUND(AVG(r.calories_per_serving), 1) AS avg_calories,
       ROUND(AVG(r.protein_g_per_serving), 1) AS avg_protein_g,
       ROUND(AVG(COALESCE(r.prep_minutes, 0) + COALESCE(r.cook_minutes, 0)), 1)
           AS avg_total_minutes
FROM users u
JOIN favorites f ON f.user_id = u.user_id
JOIN recipes r ON r.recipe_id = f.recipe_id
LEFT JOIN recipe_categories rc ON rc.category_id = r.category_id
WHERE u.user_id = %s
GROUP BY rc.name
ORDER BY favorite_count DESC, avg_protein_g DESC, rc.name
"""
