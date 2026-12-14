-- Pantry units become units.unit_code values (g, kg, ml, l, tbsp, tsp, piece, ...),
-- so pantry amounts can be converted to grams and compared with recipe needs.
-- Free-text units that match a code (ignoring case and spaces) are kept,
-- a few common spellings are translated, anything else becomes NULL (amount unknown).
USE foodwise;

UPDATE pantry p
LEFT JOIN units u ON u.unit_code = TRIM(p.unit)
SET p.unit = CASE
        WHEN u.unit_code IS NOT NULL THEN u.unit_code
        WHEN LOWER(TRIM(p.unit)) IN ('gram', 'grams', 'gr') THEN 'g'
        WHEN LOWER(TRIM(p.unit)) IN ('kilogram', 'kilograms', 'kilo') THEN 'kg'
        WHEN LOWER(TRIM(p.unit)) IN ('milliliter', 'milliliters', 'millilitre') THEN 'ml'
        WHEN LOWER(TRIM(p.unit)) IN ('liter', 'liters', 'litre', 'litres') THEN 'l'
        WHEN LOWER(TRIM(p.unit)) IN ('pcs', 'pc', 'pieces', 'unit', 'units') THEN 'piece'
        WHEN LOWER(TRIM(p.unit)) IN ('tablespoon', 'tablespoons') THEN 'tbsp'
        WHEN LOWER(TRIM(p.unit)) IN ('teaspoon', 'teaspoons') THEN 'tsp'
        ELSE NULL
    END
WHERE p.unit IS NOT NULL;

ALTER TABLE pantry
    MODIFY unit VARCHAR(20) NULL,
    ADD CONSTRAINT fk_pantry_unit
        FOREIGN KEY (unit)
        REFERENCES units(unit_code)
        ON UPDATE CASCADE
        ON DELETE SET NULL;
