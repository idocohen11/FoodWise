USE foodwise;

DROP TABLE IF EXISTS map_manual;
CREATE TABLE map_manual (
    ingredient_name VARCHAR(150) PRIMARY KEY,
    description     VARCHAR(500) NOT NULL
);

INSERT INTO map_manual (ingredient_name, description) VALUES
('Avocado',         'Avocados, raw, all commercial varieties'),
('Boiled potatoes', 'Potatoes, boiled, cooked in skin, flesh, without salt'),
('Eggs',            'Egg, whole, raw, fresh'),
('Hazelnuts',       'Nuts, hazelnuts or filberts'),
('Mayonnaise',      'Salad dressing, mayonnaise, regular'),
('Milk',            'Milk, whole, 3.25% milkfat, with added vitamin D'),
('Mushrooms',       'Mushrooms, white, raw'),
('Oranges',         'Oranges, raw, all commercial varieties'),
('Potatoes',        'Potatoes, flesh and skin, raw'),
('Prunes',          'Plums, dried (prunes), uncooked'),
('Raw potatoes',    'Potatoes, flesh and skin, raw'),
('Sesame seeds',    'Seeds, sesame seeds, whole, dried'),
('Soy sauce',       'Soy sauce made from soy and wheat (shoyu)'),
('Spaghetti',       'Pasta, dry, enriched'),
('Sugar',           'Sugars, granulated'),
('Tomatoes',        'Tomatoes, red, ripe, raw, year round average'),
('Yellow potatoes', 'Potatoes, flesh and skin, raw'),
-- added 09.12 after ingredients are identified by name
('Bacon',           'Pork, cured, bacon, unprepared'),
('Beef',            'Beef, ground, 80% lean meat / 20% fat, raw'),
('Black pepper',    'Spices, pepper, black'),
('Bread',           'Bread, white, commercially prepared (includes soft bread crumbs)'),
('Chicken',         'Chicken, broilers or fryers, meat and skin, raw'),
('Chicken breast',  'Chicken, broiler or fryers, breast, skinless, boneless, meat only, raw'),
('Cream',           'Cream, fluid, heavy whipping'),
('Egg yolks',       'Egg, yolk, raw, fresh'),
('Flour',           'Wheat flour, white, all-purpose, enriched, bleached'),
('Guanciale',       'Pork, cured, bacon, unprepared'),
('Mutton',          'Lamb, ground, raw'),
('Oil',             'Oil, soybean, salad or cooking'),
('Pecorino romano', 'Cheese, romano'),
('Pita bread',      'Bread, pita, white, enriched'),
('Plain flour',     'Wheat flour, white, all-purpose, enriched, bleached'),
('Pork',            'Pork, fresh, shoulder, whole, separable lean and fat, raw'),
('Pork loin',       'Pork, fresh, loin, whole, separable lean and fat, raw'),
('Split peas',      'Peas, green, split, mature seeds, raw'),
('Vegetable oil',   'Oil, soybean, salad or cooking'),
('Wheat flour',     'Wheat flour, white, all-purpose, enriched, bleached'),
('White bread',     'Bread, white, commercially prepared (includes soft bread crumbs)');

-- Доля веса ингредиента, которая действительно съедается (по умолчанию 1),
-- и предел съеденного на порцию (NULL — без предела).
-- Допущения: при жарке впитывается около четверти масла, но не больше 25 г на порцию
-- (во фритюре впитывание зависит от количества еды, а не от объёма масла в кастрюле);
-- кости — около 30% веса мяса на кости (крылья — около 45%, грудка на кости — около 20%).
DROP TABLE IF EXISTS map_weight_factors;
CREATE TABLE map_weight_factors (
    ingredient_name       VARCHAR(150) PRIMARY KEY,
    weight_factor         DECIMAL(4,3) NOT NULL,
    max_grams_per_serving DECIMAL(6,1) NULL,
    reason                VARCHAR(100) NOT NULL
);

INSERT INTO map_weight_factors (ingredient_name, weight_factor, max_grams_per_serving, reason) VALUES
('Oil for frying',              0.250, 25, 'frying: about a quarter is absorbed, at most 25 g per serving'),
('Butter for frying',           0.250, 25, 'frying: about a quarter is absorbed, at most 25 g per serving'),
('Ghee for frying',             0.250, 25, 'frying: about a quarter is absorbed, at most 25 g per serving'),
('Whole chicken',               0.700, NULL, 'bones about 30% of the weight'),
('Chicken, jointed',            0.700, NULL, 'bones about 30% of the weight'),
('Chicken, in pieces',          0.700, NULL, 'bones about 30% of the weight'),
('Chicken on the bone',         0.700, NULL, 'bones about 30% of the weight'),
('Chicken drumsticks',          0.700, NULL, 'bones about 30% of the weight'),
('Chicken breasts on the bone', 0.800, NULL, 'bones about 20% of the weight'),
('Chicken wings',               0.550, NULL, 'bones about 45% of the weight'),
('Lamb on the bone',            0.700, NULL, 'bones about 30% of the weight'),
('Mutton on the bone',          0.700, NULL, 'bones about 30% of the weight'),
('Beef on the bone',            0.700, NULL, 'bones about 30% of the weight');

-- Проверка опечаток: эти описания не нашлись в USDA. Должно быть пусто.
SELECT m.ingredient_name, m.description AS not_found
FROM map_manual m
LEFT JOIN food_items f ON f.description = m.description
WHERE f.fdc_id IS NULL;

-- Итог собираем по приоритету; каждый шаг добавляет только ингредиенты, которых ещё нет.
DROP TABLE IF EXISTS map_final;
CREATE TABLE map_final (
    ingredient_name VARCHAR(150) NOT NULL PRIMARY KEY,
    fdc_id          BIGINT       NOT NULL,
    description     VARCHAR(500) NOT NULL,
    match_method    VARCHAR(30)  NOT NULL
);

-- 1) ручной выбор
INSERT INTO map_final
SELECT m.ingredient_name, f.fdc_id, f.description, 'manual'
FROM map_manual m
JOIN food_items f ON f.description = m.description;

-- 2) автоматический выбор по исходному названию или синониму
INSERT INTO map_final
SELECT c.ingredient_name, c.fdc_id, c.description,
       CASE c.name_source WHEN 'synonym' THEN 'synonym' ELSE c.match_method END
FROM map_choice c
WHERE c.name_source IN ('synonym', 'original')
  AND NOT EXISTS (SELECT 1 FROM map_final m WHERE m.ingredient_name = c.ingredient_name);

-- 3) наследование: очищенное название совпадает с уже связанным ингредиентом
--    ("Warm water" -> как "Water", "Minced beef" -> как "Beef",
--     "Egg for glazing" -> как "Eggs": очищенное название в единственном числе)
INSERT IGNORE INTO map_final
SELECT v.ingredient_name, p.fdc_id, p.description, 'inherited'
FROM map_variants v
JOIN (SELECT * FROM map_final) p
  ON p.ingredient_name IN (v.variant, CONCAT(v.variant, 's'), CONCAT(v.variant, 'es'))
WHERE v.name_source = 'cleaned'
  AND NOT EXISTS (SELECT 1 FROM map_final m WHERE m.ingredient_name = v.ingredient_name);

-- 4) автоматический выбор по очищенному названию
INSERT INTO map_final
SELECT c.ingredient_name, c.fdc_id, c.description, CONCAT('cleaned_', c.match_method)
FROM map_choice c
WHERE c.name_source = 'cleaned'
  AND NOT EXISTS (SELECT 1 FROM map_final m WHERE m.ingredient_name = c.ingredient_name);

SELECT match_method, COUNT(*) AS ingredients
FROM map_final
GROUP BY match_method
ORDER BY ingredients DESC;

-- Проверка: коэффициенты для ингредиентов, которых нет в итоговом списке. Должно быть пусто.
SELECT w.ingredient_name AS factor_without_mapping
FROM map_weight_factors w
WHERE NOT EXISTS (SELECT 1 FROM map_final m WHERE m.ingredient_name = w.ingredient_name);
