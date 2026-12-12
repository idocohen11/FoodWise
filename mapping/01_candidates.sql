USE foodwise;

-- =========================================================
-- 1. Synonyms: recipe name -> USDA description (or USDA-style name).
--    British names (aubergine -> eggplant), generic names that USDA
--    writes differently (coriander -> cilantro leaves, ginger -> ginger root).
-- =========================================================
DROP TABLE IF EXISTS map_synonyms;
CREATE TABLE map_synonyms (
    name      VARCHAR(150) NOT NULL,
    usda_name VARCHAR(500) NOT NULL,
    PRIMARY KEY (name)
);

INSERT INTO map_synonyms (name, usda_name) VALUES
('salt and pepper',     'Salt, table'),
('coarse salt',         'Salt, table'),
('coriander',           'Coriander (cilantro) leaves, raw'),
('ground coriander',    'Spices, coriander seed'),
('coriander seeds',     'Spices, coriander seed'),
('ginger',              'Ginger root, raw'),
('ground ginger',       'Spices, ginger, ground'),
('tomato paste',        'Tomato products, canned, paste, without salt added (Includes foods for USDA''s Food Distribution Program)'),
('tinned tomatoes',     'Tomatoes, red, ripe, canned, packed in tomato juice'),
('spring onion',        'Onions, spring or scallions (includes tops and bulb), raw'),
('red onion',           'Onions, raw'),
('bell peppers',        'Peppers, sweet, red, raw'),
('sweet pepper',        'Peppers, sweet, red, raw'),
('red peppers',         'Peppers, sweet, red, raw'),
('green pepper',        'Peppers, sweet, green, raw'),
('chilli',              'Peppers, hot chili, red, raw'),
('hot chilli',          'Peppers, hot chili, red, raw'),
('hot pepper',          'Peppers, hot chili, red, raw'),
('green chillies',      'Peppers, hot chili, green, raw'),
('chilli flakes',       'Spices, pepper, red or cayenne'),
('black peppercorns',   'Spices, pepper, black'),
('ghee',                'Butter, Clarified butter (ghee)'),
('soured cream',        'Cream, sour, cultured'),
('double cream',        'Cream, fluid, heavy whipping'),
('yoghurt',             'Yogurt, plain, whole milk'),
('thick yoghurt',       'Yogurt, plain, whole milk'),
('condensed milk',      'Milk, canned, condensed, sweetened'),
('parmesan',            'Cheese, parmesan, hard'),
('mozzarella',          'Cheese, mozzarella, whole milk'),
('dry yeast',           'Leavening agents, yeast, baker''s, active dry'),
('dried yeast',         'Leavening agents, yeast, baker''s, active dry'),
('baking powder',       'Leavening agents, baking powder, double-acting, sodium aluminum sulfate'),
('bicarbonate of soda', 'Leavening agents, baking soda'),
('cornflour',           'Cornstarch'),
('icing sugar',         'Sugars, powdered'),
('brown sugar',         'Sugars, brown'),
('vanilla',             'Vanilla extract'),
('cocoa powder',        'Cocoa, dry powder, unsweetened'),
('coconut milk',        'Nuts, coconut milk, canned (liquid expressed from grated meat and water)'),
('desiccated coconut',  'Nuts, coconut meat, dried (desiccated), not sweetened'),
('cinnamon stick',      'Spices, cinnamon, ground'),
('bay leaves',          'Spices, bay leaf'),
('bay leaf',            'Spices, bay leaf'),
('cardamom pods',       'Spices, cardamom'),
('ground cardamom',     'Spices, cardamom'),
('cloves',              'Spices, cloves, ground'),
('ground cloves',       'Spices, cloves, ground'),
('allspice berries',    'Spices, allspice, ground'),
('ground allspice',     'Spices, allspice, ground'),
('sweet paprika',       'Spices, paprika'),
('caraway seeds',       'Spices, caraway seed'),
('fenugreek seeds',     'Spices, fenugreek seed'),
('dill',                'Dill weed, fresh'),
('mint',                'Spearmint, fresh'),
('dried mint',          'Spearmint, dried'),
('lemongrass',          'Lemon grass (citronella), raw'),
('lemon zest',          'Lemon peel, raw'),
('orange zest',         'Orange peel, raw'),
('dry white wine',      'Alcoholic beverage, wine, table, white'),
('dry red wine',        'Alcoholic beverage, wine, table, red'),
('wine vinegar',        'Vinegar, red wine'),
('white vinegar',       'Vinegar, distilled'),
('light soy sauce',     'Soy sauce made from soy and wheat (shoyu)'),
('dark soy sauce',      'Soy sauce made from soy and wheat (shoyu)'),
('prawns',              'Crustaceans, shrimp, raw'),
('aubergines',          'Eggplant, raw'),
('aubergine',           'Eggplant, raw'),
('beetroot',            'Beets, raw'),
('green beans',         'Beans, snap, green, raw'),
('red beans',           'Beans, kidney, red, mature seeds, raw'),
('chickpeas',           'Chickpeas (garbanzo beans, bengal gram), mature seeds, raw'),
('basmati rice',        'Rice, white, long-grain, regular, raw, enriched'),
('long-grain rice',     'Rice, white, long-grain, regular, raw, enriched'),
('cooked rice',         'Rice, white, long-grain, regular, enriched, cooked'),
('rolled oats',         'Cereals, oats, regular and quick, not fortified, dry'),
('breadcrumbs',         'Bread, crumbs, dry, grated, plain'),
('filo pastry',         'Phyllo dough'),
('walnuts',             'Nuts, walnuts, english'),
('almonds',             'Nuts, almonds'),
('pistachios',          'Nuts, pistachio nuts, raw'),
('tahini',              'Seeds, sesame butter, tahini, from roasted and toasted kernels (most common type)'),
('black olives',        'Olives, ripe, canned (small-extra large)'),
('green olives',        'Olives, pickled, canned or bottled, green'),
('beef stock',          'Soup, stock, beef, home-prepared'),
('chicken stock',       'Soup, stock, chicken, home-prepared'),
('pork shoulder',       'Pork, fresh, shoulder, whole, separable lean and fat, raw'),
('pork belly',          'Pork, fresh, belly, raw'),
('minced pork',         'Pork, ground, 84% lean / 16% fat, raw'),
('chicken thigh',       'Chicken, broilers or fryers, thigh, meat and skin, raw'),
('egg whites',          'Egg, white, raw, fresh'),
('pickled herring',     'Fish, herring, Atlantic, pickled'),
('lettuce',             'Lettuce, green leaf, raw'),
-- meat on the bone: the weight includes bones, see map_weight_factors in 03_manual.sql
('lamb on the bone',    'Lamb, ground, raw'),
('mutton on the bone',  'Lamb, ground, raw'),
('beef on the bone',    'Beef, chuck, arm pot roast, separable lean and fat, trimmed to 1/8" fat, choice, raw'),
('chicken, jointed',    'Chicken, broilers or fryers, meat and skin, raw'),
('chicken, in pieces',  'Chicken, broilers or fryers, meat and skin, raw'),
('chicken on the bone', 'Chicken, broilers or fryers, meat and skin, raw'),
('chicken breasts on the bone', 'Chicken, broilers or fryers, breast, meat and skin, raw'),
('chicken drumsticks',  'Chicken, broilers or fryers, drumstick, meat and skin, raw'),
('chicken wings',       'Chicken, broilers or fryers, wing, meat and skin, raw'),
('boneless chicken thigh', 'Chicken, broilers or fryers, thigh, meat and skin, raw'),
('waxy potatoes',       'Potatoes, flesh and skin, raw');

-- =========================================================
-- 2. Name variants to search with.
--    original – the ingredient name as is;
--    synonym  – from map_synonyms (looked up by the original or the cleaned name);
--    cleaned  – without descriptive words ("Warm water" -> "water",
--               "Oil for frying" -> "oil", "Cucumbers" -> "cucumber",
--               "Ripe tomatoes" -> "tomato", "Lettuce leaves" -> "lettuce leaf").
-- =========================================================
DROP TABLE IF EXISTS map_variants;
CREATE TABLE map_variants (
    ingredient_name VARCHAR(150) NOT NULL,
    variant         VARCHAR(500) NOT NULL,
    name_source     VARCHAR(10)  NOT NULL,
    PRIMARY KEY (ingredient_name, name_source)
);

INSERT INTO map_variants
SELECT name, name, 'original' FROM ingredients;

INSERT INTO map_variants
SELECT name, cleaned, 'cleaned'
FROM (
    SELECT name,
           CASE WHEN step2 REGEXP 'ves$'   THEN CONCAT(LEFT(step2, CHAR_LENGTH(step2) - 3), 'f')
                WHEN step2 REGEXP 'oes$'   THEN LEFT(step2, CHAR_LENGTH(step2) - 2)
                WHEN step2 REGEXP '[^s]s$' THEN LEFT(step2, CHAR_LENGTH(step2) - 1)
                ELSE step2 END AS cleaned
    FROM (
        SELECT name,
               TRIM(REGEXP_REPLACE(
                   REGEXP_REPLACE(
                       REGEXP_REPLACE(LOWER(name), ' (for|to|as|in) .*$', ''),
                       '\\b(warm|cold|hot|iced|boiling|lukewarm|fresh|freshly|dried|dry|ground|minced|chopped|neutral|cooked|large|small|ripe|plain|thick|roasted|whole|finely|grated|smoked)\\b',
                       ''),
                   ' +', ' ')) AS step2
        FROM ingredients
    ) a
) b
WHERE cleaned <> '' AND cleaned <> name;

INSERT INTO map_variants
SELECT i.name, MIN(s.usda_name), 'synonym'
FROM ingredients i
LEFT JOIN map_variants c ON c.ingredient_name = i.name AND c.name_source = 'cleaned'
JOIN map_synonyms s      ON s.name = i.name OR s.name = c.variant
GROUP BY i.name;

-- =========================================================
-- 3. Candidate USDA foods for every variant.
-- =========================================================
DROP TABLE IF EXISTS map_candidates;
CREATE TABLE map_candidates (
    ingredient_name VARCHAR(150) NOT NULL,
    fdc_id          BIGINT       NOT NULL,
    description     VARCHAR(500) NOT NULL,
    match_method    VARCHAR(20)  NOT NULL,
    name_source     VARCHAR(10)  NOT NULL,
    PRIMARY KEY (ingredient_name, fdc_id, name_source)
);

-- exact: the whole description equals the variant ("Honey", "Cornstarch")
INSERT IGNORE INTO map_candidates
SELECT v.ingredient_name, f.fdc_id, f.description, 'exact', v.name_source
FROM map_variants v
JOIN food_items f ON f.description = v.variant;

-- prefix: "Garlic" -> "Garlic, raw"
INSERT IGNORE INTO map_candidates
SELECT v.ingredient_name, f.fdc_id, f.description, 'prefix', v.name_source
FROM map_variants v
JOIN food_items f ON f.description LIKE CONCAT(v.variant, ',%');

-- plural: "Onion" -> "Onions, raw"
INSERT IGNORE INTO map_candidates
SELECT v.ingredient_name, f.fdc_id, f.description, 'plural', v.name_source
FROM map_variants v
JOIN food_items f
  ON f.description LIKE CONCAT(v.variant, 's,%')
  OR f.description LIKE CONCAT(v.variant, 'es,%');

-- reversed: "Black beans" -> "Beans, black, ..."
INSERT IGNORE INTO map_candidates
SELECT v.ingredient_name, f.fdc_id, f.description, 'reversed', v.name_source
FROM map_variants v
JOIN food_items f
  ON v.variant LIKE '% %'
 AND f.description LIKE CONCAT(
        SUBSTRING_INDEX(v.variant, ' ', -1), ', ',
        LEFT(v.variant, CHAR_LENGTH(v.variant) - CHAR_LENGTH(SUBSTRING_INDEX(v.variant, ' ', -1)) - 1),
        '%');

-- spices: "Turmeric" -> "Spices, turmeric, ground", "Cumin seed" -> "Spices, cumin seed"
INSERT IGNORE INTO map_candidates
SELECT v.ingredient_name, f.fdc_id, f.description, 'spices', v.name_source
FROM map_variants v
JOIN food_items f ON f.description LIKE CONCAT('Spices, ', v.variant, '%');

-- Check: synonyms whose USDA name finds nothing (typos). Should be empty.
SELECT s.name, s.usda_name AS not_found
FROM map_synonyms s
WHERE NOT EXISTS (SELECT 1 FROM food_items f
                  WHERE f.description = s.usda_name
                     OR f.description LIKE CONCAT(s.usda_name, ',%'));

SELECT name_source, match_method,
       COUNT(DISTINCT ingredient_name) AS ingredients, COUNT(*) AS pairs
FROM map_candidates
GROUP BY name_source, match_method
ORDER BY name_source, match_method;
