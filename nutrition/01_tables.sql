-- Units of measure and USDA portion weights.
-- Run once before load_portions.py (re-running clears both tables).
USE foodwise;

DROP TABLE IF EXISTS food_portions;
DROP TABLE IF EXISTS units;

-- Recipe units and how to turn them into grams.
-- default_grams: grams per 1 unit when no USDA portion is known
--   mass   – exact;
--   volume – millilitres, assuming 1 ml ≈ 1 g;
--   count  – weight depends on the food (taken from food_portions);
--            sprig defaults to 1 g, as USDA gives for parsley (10 sprigs = 10 g);
--   negligible – 0 (a pinch, "to taste").
CREATE TABLE units (
    unit_code     VARCHAR(20)   NOT NULL,
    unit_kind     ENUM('mass', 'volume', 'count', 'negligible') NOT NULL,
    default_grams DECIMAL(10,3) NULL,

    CONSTRAINT pk_units PRIMARY KEY (unit_code)
) ENGINE=InnoDB;

INSERT INTO units (unit_code, unit_kind, default_grams) VALUES
    ('g',       'mass',       1),
    ('kg',      'mass',       1000),
    ('ml',      'volume',     1),
    ('l',       'volume',     1000),
    ('tbsp',    'volume',     15),
    ('tsp',     'volume',     5),
    ('piece',   'count',      NULL),
    ('clove',   'count',      NULL),
    ('sprig',   'count',      1),
    ('slice',   'count',      NULL),
    ('pinch',   'negligible', 0),
    ('toTaste', 'negligible', 0);

-- USDA SR Legacy food_portion.csv: "1 medium onion = 110 g", "1 tbsp butter = 14.2 g".
-- unit_code marks the one portion that stands for a recipe unit for this food
-- (filled by 02_assign_units.sql); UNIQUE allows only one such portion per food and unit.
CREATE TABLE food_portions (
    portion_id  BIGINT        NOT NULL,
    fdc_id      BIGINT        NOT NULL,
    seq_num     SMALLINT      NOT NULL,
    amount      DECIMAL(8,3)  NOT NULL,
    modifier    VARCHAR(100)  NOT NULL,
    gram_weight DECIMAL(9,2)  NOT NULL,
    unit_code   VARCHAR(20)   NULL,

    CONSTRAINT pk_food_portions PRIMARY KEY (portion_id),
    CONSTRAINT uq_food_portions_unit UNIQUE (fdc_id, unit_code),
    CONSTRAINT fk_food_portions_food
        FOREIGN KEY (fdc_id) REFERENCES food_items(fdc_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_food_portions_unit
        FOREIGN KEY (unit_code) REFERENCES units(unit_code)
) ENGINE=InnoDB;
