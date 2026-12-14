"""Presentation metadata from schema.sql. It cannot supply executable SQL."""


def table(name, pk, fk=(), fields=(), kind="table"):
    return {"name": name, "kind": kind, "primary_key": list(pk), "foreign_keys": list(fk),
            "fields": list(dict.fromkeys([*pk, *fk, *fields]))}


TABLES = [
    table("countries", ["country_code"], fields=["name"]),
    table("recipe_categories", ["category_id"], fields=["name"]),
    table("recipes", ["recipe_id"], ["country_code", "category_id"], ["name"]),
    table("recipe_steps", ["recipe_id", "step_no"], ["recipe_id"], ["instruction"]),
    table("users", ["user_id"], fields=["username"]),
    table("favorites", ["user_id", "recipe_id"], ["user_id", "recipe_id"]),
    table("recipe_ingredients", ["recipe_ingredient_id"], ["recipe_id", "ingredient_id"], ["quantity"]),
    table("ingredients", ["ingredient_id"], fields=["source_ingredient_id", "name"]),
    table("pantry", ["user_id", "ingredient_id"], ["user_id", "ingredient_id"], ["quantity"]),
    table("ingredient_food_map", ["ingredient_id", "fdc_id"], ["ingredient_id", "fdc_id"], ["weight_factor"]),
    table("food_categories", ["food_category_id"], fields=["name"]),
    table("food_items", ["fdc_id"], ["food_category_id"], ["description"]),
    table("food_nutrients", ["food_nutrient_id"], ["fdc_id", "nutrient_id"], ["amount"]),
    table("nutrients", ["nutrient_id"], fields=["name", "unit_name"]),
    table("units", ["unit_code"], fields=["unit_kind", "default_grams"]),
    table("food_portions", ["portion_id"], ["fdc_id", "unit_code"], ["gram_weight"]),
    # A view: a stored SELECT with no keys of its own (grams of each linked recipe line).
    table("recipe_line_grams", [], fields=["recipe_id", "recipe_ingredient_id", "fdc_id", "grams"], kind="view"),
    # A view: nutrition per serving, USDA or the recipe's own figures (nutrition_source).
    table("recipe_nutrition", [], fields=["recipe_id", "kcal", "protein_g", "nutrition_source"], kind="view"),
]


def edge(key, source, target, kind="foreign_key"):
    return {"id": key, "source": source, "target": target, "kind": kind}


RELATIONSHIPS = [
    edge("recipe_country", "recipes.country_code", "countries.country_code"),
    edge("recipe_category", "recipes.category_id", "recipe_categories.category_id"),
    edge("line_recipe", "recipe_ingredients.recipe_id", "recipes.recipe_id"),
    edge("line_ingredient", "recipe_ingredients.ingredient_id", "ingredients.ingredient_id"),
    edge("step_recipe", "recipe_steps.recipe_id", "recipes.recipe_id"),
    edge("pantry_user", "pantry.user_id", "users.user_id"),
    edge("pantry_ingredient", "pantry.ingredient_id", "ingredients.ingredient_id"),
    edge("favorite_user", "favorites.user_id", "users.user_id"),
    edge("favorite_recipe", "favorites.recipe_id", "recipes.recipe_id"),
    edge("food_category", "food_items.food_category_id", "food_categories.food_category_id"),
    edge("nutrient_food", "food_nutrients.fdc_id", "food_items.fdc_id"),
    edge("nutrient_kind", "food_nutrients.nutrient_id", "nutrients.nutrient_id"),
    edge("map_ingredient", "ingredient_food_map.ingredient_id", "ingredients.ingredient_id"),
    edge("map_food", "ingredient_food_map.fdc_id", "food_items.fdc_id"),
    edge("portion_food", "food_portions.fdc_id", "food_items.fdc_id"),
    edge("portion_unit", "food_portions.unit_code", "units.unit_code"),
    edge("pantry_unit", "pantry.unit", "units.unit_code"),
]

# Actual equijoins that are NOT direct FK constraints, distinguished in the UI.
QUERY_JOINS = [
    edge("line_pantry", "recipe_ingredients.ingredient_id", "pantry.ingredient_id", "query_join"),
    edge("ingredient_pantry", "ingredients.ingredient_id", "pantry.ingredient_id", "query_join"),
    edge("line_unit", "recipe_ingredients.unit", "units.unit_code", "query_join"),
    edge("line_grams_recipe", "recipe_line_grams.recipe_id", "recipes.recipe_id", "query_join"),
    edge("line_grams_nutrients", "food_nutrients.fdc_id", "recipe_line_grams.fdc_id", "query_join"),
    edge("nutrition_recipe", "recipe_nutrition.recipe_id", "recipes.recipe_id", "query_join"),
    edge("pantry_food", "pantry.ingredient_id", "ingredient_food_map.ingredient_id", "query_join"),
    edge("pantry_portion", "pantry.unit", "food_portions.unit_code", "query_join"),
    edge("line_food", "recipe_ingredients.ingredient_id", "ingredient_food_map.ingredient_id", "query_join"),
    edge("line_portion", "recipe_ingredients.unit", "food_portions.unit_code", "query_join"),
]


def step(title, description, tables, joins=(), clauses=()):
    return {"title": title, "description": description, "tables": tables,
            "relationships": list(joins), "clauses": list(clauses)}


DEFINITIONS = {
    "pantry_match": {
        "name": "Pantry Match",
        "description": "Rank recipes by how many of the foods they need are in demo_user's pantry, matching through the USDA food and comparing amounts in grams.",
        "source": "backend/sql/queries.py · PANTRY_MATCH (Day 5 query 1, by food)",
        "concepts": ["CTE", "COALESCE", "LEFT JOIN", "CASE", "GROUP BY", "SUM(condition)", "ROUND"],
        "tables": ["recipes", "recipe_ingredients", "ingredient_food_map", "units", "food_portions", "pantry"],
        "relationships": ["line_recipe", "line_food", "line_unit", "line_portion", "pantry_food", "pantry_unit", "pantry_portion"],
        "parameters": {},
        "user_lookup": True,
        "steps": [
            step("What each recipe needs", "CTE food_needs: one row per recipe and food. food_key is the primary USDA food, or minus the ingredient ID when there is none, so Onions, Red onion and Large onions become one food. Grams come from units and USDA portions.", ["recipe_ingredients", "ingredient_food_map", "units", "food_portions"], ["line_food", "line_unit", "line_portion"], ["food_needs AS", "COALESCE(fm.fdc_id, -ri.ingredient_id)", "needed_grams"]),
            step("What the pantry holds", "CTE pantry_stock: the same food_key and grams for demo_user's pantry items.", ["pantry", "ingredient_food_map", "units", "food_portions"], ["pantry_food", "pantry_unit", "pantry_portion"], ["pantry_stock AS", "WHERE p.user_id", "have_grams"]),
            step("Compare food by food", "LEFT JOIN keeps every needed food. CASE gives missing, short (both amounts known, not enough) or covered. Pinches and 'to taste' lines are skipped.", ["recipe_ingredients", "pantry"], clauses=["LEFT JOIN pantry_stock", "WHEN s.food_key IS NULL", "NOT n.is_basic"]),
            step("Count per recipe", "Group by recipe and count covered and missing foods with SUM over conditions.", ["recipes"], ["line_recipe"], ["GROUP BY", "SUM(st.status = 'covered')"]),
            step("Rank the results", "Highest match first, then fewer missing foods, fewer foods in total, name, and recipe ID.", ["recipes"], clauses=["ORDER BY", "pantry_match_percent DESC", "LIMIT"]),
            step("Inspect the real plan", "The diagram is a logical explanation. MySQL may choose a different physical order; inspect EXPLAIN ANALYZE below.", ["recipes", "recipe_ingredients", "pantry"]),
        ],
    },
    "missing_ingredients": {
        "name": "What to Buy",
        "description": "List the foods a recipe needs that demo_user's pantry lacks or has too little of, with grams to buy.",
        "source": "backend/sql/queries.py · MISSING_INGREDIENTS (Day 5 query 2, by food)",
        "concepts": ["CTE", "LEFT JOIN", "Anti-join", "CASE", "COALESCE"],
        "tables": ["recipe_ingredients", "ingredient_food_map", "units", "food_portions", "pantry"],
        "relationships": ["line_food", "line_unit", "line_portion", "pantry_food", "pantry_unit", "pantry_portion"],
        "parameters": {"recipe_id": {"label": "Recipe ID (blank: best partially matched recipe)", "type": "integer", "default": None, "min": 1}},
        "user_lookup": True,
        "steps": [
            step("Needs and stock by food", "The same two CTEs as Pantry Match: grams needed per food, grams in the pantry per food.", ["recipe_ingredients", "ingredient_food_map", "pantry"], ["line_food", "pantry_food"], ["food_needs AS", "pantry_stock AS"]),
            step("Select a recipe", "Use a bound recipe ID. The default is selected from real pantry recommendations.", ["recipe_ingredients"], clauses=["WHERE n.recipe_id"]),
            step("Keep missing and short foods", "LEFT JOIN to the stock; keep foods with no pantry row (missing) or too few grams (short). Pinches and 'to taste' lines are skipped.", ["recipe_ingredients", "pantry"], clauses=["LEFT JOIN pantry_stock", "<> 'covered'", "NOT n.is_basic"]),
            step("How much to buy", "Needed grams minus pantry grams, when every amount is known.", ["recipe_ingredients", "pantry"], clauses=["to_buy_grams", "ORDER BY"]),
        ],
    },
    "smart_filter": {
        "name": "Smart Recipe Filter",
        "description": "Combine time, nutrition, country, category, and name filters inside MySQL.",
        "source": "backend/sql/queries.py · RECIPE_SEARCH (Day 5 query 3)",
        "concepts": ["LEFT JOIN", "VIEW", "Parameterized filters", "COALESCE", "ORDER BY"],
        "tables": ["recipes", "countries", "recipe_categories", "recipe_nutrition"],
        "relationships": ["recipe_country", "recipe_category", "nutrition_recipe"],
        "parameters": {
            "name": {"label": "Recipe name", "type": "text", "default": None, "max_length": 200},
            "country": {"label": "Country name or code", "type": "text", "default": None, "max_length": 100},
            "category": {"label": "Category", "type": "text", "default": None, "max_length": 100},
            "max_minutes": {"label": "Maximum total minutes", "type": "number", "default": 60, "min": 0},
            "max_calories": {"label": "Maximum calories", "type": "number", "default": 700, "min": 0},
            "min_protein": {"label": "Minimum protein (g)", "type": "number", "default": 10, "min": 0},
            "max_fat": {"label": "Maximum fat (g)", "type": "number", "default": None, "min": 0},
            "max_carbs": {"label": "Maximum carbs (g)", "type": "number", "default": None, "min": 0},
        },
        "steps": [
            step("Read recipes", "Start with the recipe columns.", ["recipes"], clauses=["SELECT", "FROM recipes"]),
            step("Attach country and category", "LEFT JOIN keeps recipes even if optional country/category metadata is absent.", ["recipes", "countries", "recipe_categories"], ["recipe_country", "recipe_category"], ["LEFT JOIN"]),
            step("Attach nutrition per serving", "The view recipe_nutrition gives USDA values when at least 80% of the lines are counted and they are within 2x of the recipe's calories; otherwise the recipe's own figures.", ["recipes", "recipe_nutrition"], ["nutrition_recipe"], ["LEFT JOIN recipe_nutrition"]),
            step("Apply optional filters", "NULL disables a filter. Known filters use bound values; missing prep/cook time contributes zero, matching the app.", ["recipes", "countries", "recipe_categories"], clauses=["WHERE", "AND (", "COALESCE"]),
            step("Order and limit", "Rank by protein descending, time ascending, calories ascending, then recipe ID. Return a bounded result.", ["recipes", "recipe_nutrition"], clauses=["ORDER BY", "LIMIT"]),
        ],
    },
    "top_ingredients_country": {
        "name": "Top Ingredients by Country",
        "description": "Aggregate ingredient usage, then rank within each country using a window function.",
        "source": "Day 5 query 4 · unchanged CTE/ranking logic, outer demo LIMIT 20",
        "concepts": ["CTE", "JOIN", "GROUP BY", "COUNT(DISTINCT)", "DENSE_RANK", "PARTITION BY"],
        "tables": ["countries", "recipes", "recipe_ingredients", "ingredients"],
        "relationships": ["recipe_country", "line_recipe", "line_ingredient"],
        "parameters": {},
        "steps": [
            step("Follow country to ingredients", "Join each country to recipes, ingredient lines, and ingredient names.", ["countries", "recipes", "recipe_ingredients", "ingredients"], ["recipe_country", "line_recipe", "line_ingredient"], ["FROM countries", "JOIN"]),
            step("Aggregate usage in a CTE", "Count distinct recipes using each ingredient ID within each country.", ["countries", "recipes", "ingredients"], clauses=["WITH ingredient_usage", "COUNT(DISTINCT", "GROUP BY"]),
            step("Rank within country", "DENSE_RANK partitions by country. Day 5's ordering also includes ingredient name, so different names break equal-usage ties.", ["countries", "ingredients"], clauses=["ranked AS", "DENSE_RANK", "PARTITION BY", "ORDER BY recipes_using"]),
            step("Keep the top five ranks", "Filter to rank 5 or less per country, then sort. The preview's outer LIMIT applies after ranking.", ["countries", "ingredients"], clauses=["WHERE ingredient_rank", "ORDER BY country", "LIMIT"]),
        ],
    },
    "favorite_preferences": {
        "name": "Favorites Preferences",
        "description": "Group demo_user's favorites by category and calculate average nutrition and total time.",
        "source": "backend/sql/queries.py · PREFERENCES (Day 5 query 5)",
        "concepts": ["JOIN", "LEFT JOIN", "GROUP BY", "COUNT", "AVG", "COALESCE"],
        "tables": ["users", "favorites", "recipes", "recipe_categories"],
        "relationships": ["favorite_user", "favorite_recipe", "recipe_category"],
        "parameters": {},
        "user_lookup": True,
        "steps": [
            step("Select this user's favorites", "Use demo_user's resolved ID. Join users to saved recipe IDs.", ["users", "favorites"], ["favorite_user"], ["FROM users", "JOIN favorites", "WHERE u.user_id"]),
            step("Read recipes and categories", "Join nutrition/time data; keep uncategorized recipes with a LEFT JOIN.", ["favorites", "recipes", "recipe_categories"], ["favorite_recipe", "recipe_category"], ["JOIN recipes", "LEFT JOIN recipe_categories"]),
            step("Group and calculate averages", "COUNT counts favorites. AVG ignores NULL nutrition; missing time is COALESCE'd to zero.", ["recipes", "recipe_categories"], clauses=["COUNT(", "AVG(", "COALESCE", "GROUP BY"]),
            step("Order category preferences", "Highest favorite count first; protein and category break ties.", ["recipe_categories"], clauses=["ORDER BY"]),
        ],
    },
    "usda_comparison": {
        "name": "USDA Nutrition Comparison",
        "description": "Pivot USDA nutrient rows into macro columns and compare high-protein food items.",
        "source": "Day 5 query 6 · bound protein/LIMIT; equivalent nutrient-name filter before aggregation",
        "concepts": ["CTE", "JOIN", "LEFT JOIN", "GROUP BY", "MAX(CASE WHEN)", "Conditional aggregation"],
        "tables": ["food_items", "food_categories", "food_nutrients", "nutrients"],
        "relationships": ["food_category", "nutrient_food", "nutrient_kind"],
        "parameters": {"min_protein": {"label": "Minimum USDA protein (g)", "type": "number", "default": 20, "min": 0}},
        "steps": [
            step("Read food items and categories", "LEFT JOIN retains food items without a category.", ["food_items", "food_categories"], ["food_category"], ["FROM food_items", "LEFT JOIN food_categories"]),
            step("Join nutrient measurements", "Follow food_nutrients to nutrient names and units. Skip unrelated nutrient names: they contribute NULL to every displayed macro and cannot satisfy the final protein filter.", ["food_items", "food_nutrients", "nutrients"], ["nutrient_food", "nutrient_kind"], ["JOIN food_nutrients", "JOIN nutrients", "WHERE n.name"]),
            step("Pivot with conditional aggregation", "MAX(CASE WHEN...) extracts each macro. Energy uses the KCAL unit; group one row per food in the CTE.", ["food_items", "food_nutrients", "nutrients"], clauses=["WITH food_macros", "MAX(CASE", "THEN fn.amount", "GROUP BY"]),
            step("Filter and compare", "Filter the aggregated protein column, then rank protein descending and calories ascending. These are USDA food values, not recipe-serving nutrition.", ["food_items", "food_nutrients"], clauses=["WHERE protein_g", "ORDER BY protein_g", "LIMIT"]),
        ],
    },
    "recipe_nutrition": {
        "name": "Recipe Nutrition from USDA",
        "description": "Rank recipes by protein per serving, calculated from USDA values of their ingredients.",
        "source": "backend/sql/queries.py · RECIPE_PROTEIN_RANKING (view recipe_line_grams)",
        "concepts": ["VIEW", "JOIN", "Conditional aggregation", "COUNT(DISTINCT CASE)", "Correlated subquery", "HAVING", "NULLIF"],
        "tables": ["recipes", "recipe_line_grams", "food_nutrients", "recipe_ingredients", "units"],
        "relationships": ["line_grams_recipe", "line_grams_nutrients", "line_recipe", "line_unit"],
        "parameters": {},
        "steps": [
            step("Read grams from the view", "recipe_line_grams already turns each linked recipe line into grams: quantity × USDA portion weight (or the unit's default) × weight_factor.", ["recipes", "recipe_line_grams"], ["line_grams_recipe"], ["FROM recipes", "JOIN recipe_line_grams"]),
            step("Attach USDA nutrients", "Each line's food gets its four macro rows (per 100 g): energy 1008, protein 1003, fat 1004, carbohydrate 1005.", ["recipe_line_grams", "food_nutrients"], ["line_grams_nutrients"], ["JOIN food_nutrients", "fn.nutrient_id IN"]),
            step("Pivot and divide by servings", "Group by recipe. SUM(CASE ...) adds grams × amount / 100 for one nutrient at a time; NULLIF avoids division by zero servings.", ["recipes", "recipe_line_grams", "food_nutrients"], clauses=["SUM(CASE", "NULLIF(", "GROUP BY"]),
            step("Measure coverage", "Count lines with a weight (DISTINCT, because each line now has four nutrient rows) and, in a correlated subquery, all lines except pinches and 'to taste'.", ["recipe_line_grams", "recipe_ingredients", "units"], ["line_recipe", "line_unit"], ["COUNT(DISTINCT CASE", "SELECT COUNT(*)", "unit_kind <> 'negligible'"]),
            step("Keep reliable results and rank", "HAVING drops recipes with less than 80% of lines counted, then the highest protein per serving comes first.", ["recipes"], clauses=["HAVING", "ORDER BY protein_g DESC", "LIMIT"]),
        ],
    },
}
