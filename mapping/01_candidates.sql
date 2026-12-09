USE foodwise;

DROP TABLE IF EXISTS map_candidates;
CREATE TABLE map_candidates (
    ingredient_name VARCHAR(150) NOT NULL,
    fdc_id          BIGINT       NOT NULL,
    description     VARCHAR(500) NOT NULL,
    match_method    VARCHAR(20)  NOT NULL,
    PRIMARY KEY (ingredient_name, fdc_id)
);

-- 1) prefix: "Lentils" -> "Lentils, raw"
INSERT IGNORE INTO map_candidates
SELECT DISTINCT i.name, f.fdc_id, f.description, 'prefix'
FROM ingredients i JOIN food_items f
  ON f.description LIKE CONCAT(i.name, ',%');

-- 2) plural: "Onion" -> "Onions, raw"
INSERT IGNORE INTO map_candidates
SELECT DISTINCT i.name, f.fdc_id, f.description, 'plural'
FROM ingredients i JOIN food_items f
  ON f.description LIKE CONCAT(i.name, 's,%')
  OR f.description LIKE CONCAT(i.name, 'es,%');

-- 3) reversed: "Olive oil" -> "Oil, olive"
INSERT IGNORE INTO map_candidates
SELECT DISTINCT i.name, f.fdc_id, f.description, 'reversed'
FROM ingredients i JOIN food_items f
  ON i.name LIKE '% %'
 AND f.description LIKE CONCAT(
       SUBSTRING_INDEX(i.name, ' ', -1), ', ',
       LEFT(i.name, CHAR_LENGTH(i.name) - CHAR_LENGTH(SUBSTRING_INDEX(i.name, ' ', -1)) - 1),
       '%');

SELECT match_method, COUNT(DISTINCT ingredient_name) AS ingredients, COUNT(*) AS pairs
FROM map_candidates GROUP BY match_method;
