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
('Tomato',          'Tomatoes, red, ripe, raw, year round average'),
('Tomatoes',        'Tomatoes, red, ripe, raw, year round average'),
('Yellow potatoes', 'Potatoes, flesh and skin, raw');

-- Проверка опечаток: эти описания не нашлись в USDA. Должно быть пусто.
SELECT m.ingredient_name, m.description AS not_found
FROM map_manual m
LEFT JOIN food_items f ON f.description = m.description
WHERE f.fdc_id IS NULL;

-- Итог: ручной выбор имеет приоритет, остальные берём из map_choice.
DROP TABLE IF EXISTS map_final;
CREATE TABLE map_final AS
SELECT m.ingredient_name, f.fdc_id, f.description, 'manual' AS match_method
FROM map_manual m
JOIN food_items f ON f.description = m.description
UNION ALL
SELECT c.ingredient_name, c.fdc_id, c.description, c.match_method
FROM map_choice c
WHERE NOT EXISTS (SELECT 1 FROM map_manual m
                  WHERE m.ingredient_name = c.ingredient_name);

SELECT match_method, COUNT(*) AS ingredients
FROM map_final
GROUP BY match_method;
