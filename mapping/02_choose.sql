USE foodwise;

-- One primary USDA food per ingredient (ROW_NUMBER ranking), by priority:
--   1. where the name came from: synonym (curated) > original > cleaned;
--   2. not the exotic category 24 (American Indian/Alaska Native Foods);
--   3. an exact description match;
--   4. ", raw" in the description;
--   5. rule: exact > prefix > plural > reversed > spices;
--   6. the shortest description, then the smallest fdc_id.
DROP TABLE IF EXISTS map_choice;
CREATE TABLE map_choice AS
SELECT ingredient_name, fdc_id, description, match_method, name_source
FROM (
    SELECT c.ingredient_name, c.fdc_id, c.description, c.match_method, c.name_source,
           ROW_NUMBER() OVER (
               PARTITION BY c.ingredient_name
               ORDER BY FIELD(c.name_source, 'synonym', 'original', 'cleaned'),
                        (f.food_category_id = 24),
                        (c.match_method = 'exact') DESC,
                        (c.description LIKE '%, raw%') DESC,
                        FIELD(c.match_method, 'exact', 'prefix', 'plural', 'reversed', 'spices'),
                        CHAR_LENGTH(c.description),
                        c.fdc_id
           ) AS rn
    FROM map_candidates c
    JOIN food_items f ON f.fdc_id = c.fdc_id
) ranked
WHERE rn = 1;

SELECT name_source, ingredient_name, description, match_method
FROM map_choice
ORDER BY name_source, ingredient_name;
