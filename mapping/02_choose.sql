USE foodwise;

DROP TABLE IF EXISTS map_choice;
CREATE TABLE map_choice AS
SELECT ingredient_name, fdc_id, description, match_method
FROM (
    SELECT c.ingredient_name, c.fdc_id, c.description, c.match_method,
           ROW_NUMBER() OVER (
               PARTITION BY c.ingredient_name
               ORDER BY (f.food_category_id = 24),
                        (c.description LIKE '%, raw%') DESC,
                        FIELD(c.match_method, 'prefix', 'plural', 'reversed'),
                        CHAR_LENGTH(c.description),
                        c.fdc_id
           ) AS rn
    FROM map_candidates c
    JOIN food_items f ON f.fdc_id = c.fdc_id
) ranked
WHERE rn = 1;

SELECT ingredient_name, description, match_method
FROM map_choice
ORDER BY ingredient_name;
