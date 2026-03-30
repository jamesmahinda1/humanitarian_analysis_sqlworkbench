-- Humanitarian Program Impact Analysis
-- Advanced SQL Project


-- create database
CREATE DATABASE HumanitarianProgramDB;
USE HumanitarianProgramDB;


-- ================================
-- CREATING TABLES
-- ================================

CREATE TABLE jurisdiction_hierarchy (
    id INTEGER PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(30) NOT NULL UNIQUE,
    level VARCHAR(20) NOT NULL CHECK (level IN ('County','Sub-County','Village')),
    parent VARCHAR(30) NULL,
    FOREIGN KEY (parent) REFERENCES jurisdiction_hierarchy(name) ON DELETE CASCADE
);

CREATE TABLE village_locations (
    village_id INTEGER PRIMARY KEY AUTO_INCREMENT,
    village VARCHAR(30) NOT NULL UNIQUE,
    total_population INTEGER NOT NULL CHECK (total_population >= 0),
    FOREIGN KEY (village) REFERENCES jurisdiction_hierarchy(name) ON DELETE CASCADE
);

CREATE TABLE beneficiary_partner_data (
    partner_id INTEGER PRIMARY KEY AUTO_INCREMENT,
    partner VARCHAR(30) NOT NULL,
    village VARCHAR(30) NOT NULL,
    beneficiaries INTEGER NOT NULL CHECK (beneficiaries >= 0),
    beneficiary_type VARCHAR(30) NOT NULL CHECK (beneficiary_type IN ('Individuals','Households')),
    FOREIGN KEY (village) REFERENCES village_locations(village) ON DELETE CASCADE
);


-- ================================
-- INSERTING DATA
-- ================================

INSERT INTO jurisdiction_hierarchy (name, level, parent) VALUES
('Nairobi', 'County', NULL),
('Kiambu', 'County', NULL),
('Mombasa', 'County', NULL),
('Westlands', 'Sub-County', 'Nairobi'),
('Kasarani', 'Sub-County', 'Nairobi'),
('Lari', 'Sub-County', 'Kiambu'),
('Gatundu South', 'Sub-County', 'Kiambu'),
('Kisauni', 'Sub-County', 'Mombasa'),
('Likoni', 'Sub-County', 'Mombasa'),
('Parklands', 'Village', 'Westlands'),
('Kangemi', 'Village', 'Westlands'),
('Roysambu', 'Village', 'Kasarani'),
('Githurai', 'Village', 'Kasarani'),
('Kiamwangi', 'Village', 'Lari'),
('Lari Town', 'Village', 'Lari'),
('Kamwangi', 'Village', 'Gatundu South'),
('Kisauni Town', 'Village', 'Kisauni'),
('Mtopanga', 'Village', 'Kisauni'),
('Likoni Town', 'Village', 'Likoni'),
('Shika Adabu', 'Village', 'Likoni');

INSERT INTO village_locations (village, total_population) VALUES
('Parklands', 15000),
('Kangemi', 18000),
('Roysambu', 13000),
('Githurai', 12500),
('Kiamwangi', 12800),
('Lari Town', 9485),
('Kamwangi', 5212),
('Kisauni Town', 20500),
('Mtopanga', 15500),
('Likoni Town', 12000),
('Shika Adabu', 9000);

INSERT INTO beneficiary_partner_data (partner, village, beneficiaries, beneficiary_type) VALUES
('IRC', 'Parklands', 1450, 'Individuals'),
('NRC', 'Parklands', 50, 'Households'),
('SCI', 'Kangemi', 1123, 'Individuals'),
('IMC', 'Kangemi', 1245, 'Individuals'),
('CESVI', 'Roysambu', 5200, 'Individuals'),
('IMC', 'Githurai', 70, 'Households'),
('IRC', 'Githurai', 2100, 'Individuals'),
('SCI', 'Kiamwangi', 1800, 'Individuals'),
('IMC', 'Lari Town', 1340, 'Individuals'),
('CESVI', 'Kamwangi', 55, 'Households'),
('IRC', 'Kisauni Town', 4500, 'Individuals'),
('SCI', 'Kisauni Town', 1670, 'Individuals'),
('IMC', 'Mtopanga', 1340, 'Individuals'),
('CESVI', 'Likoni Town', 4090, 'Individuals'),
('IRC', 'Shika Adabu', 2930, 'Individuals'),
('SCI', 'Shika Adabu', 5200, 'Individuals');


-- ================================
-- TASK 1: Aggregates & GROUP BY
-- ================================

-- total beneficiaries per partner (households x6)
SELECT partner,
    SUM(CASE WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
        ELSE beneficiaries END) AS total_individuals
FROM beneficiary_partner_data
GROUP BY partner;

-- villages served per partner
SELECT partner, COUNT(DISTINCT village) AS villages_served
FROM beneficiary_partner_data
GROUP BY partner;

-- average beneficiaries per village
SELECT village,
    AVG(CASE WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
        ELSE beneficiaries END) AS avg_beneficiaries
FROM beneficiary_partner_data
GROUP BY village;

-- partners with more than 5000 beneficiaries
SELECT partner,
    SUM(CASE WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
        ELSE beneficiaries END) AS total_individuals
FROM beneficiary_partner_data
GROUP BY partner
HAVING total_individuals > 5000;

-- villages with more than one partner
SELECT village, COUNT(DISTINCT partner) AS num_partners
FROM beneficiary_partner_data
GROUP BY village
HAVING num_partners > 1;


-- ================================
-- TASK 2: Joins & UNION
-- ================================

-- coverage per village
SELECT vl.village, vl.total_population,
    SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
        ELSE bp.beneficiaries END) AS total_beneficiaries,
    ROUND(SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
        ELSE bp.beneficiaries END) / vl.total_population * 100, 2) AS coverage_pct
FROM village_locations vl
INNER JOIN beneficiary_partner_data bp ON vl.village = bp.village
GROUP BY vl.village, vl.total_population;

-- all villages including ones with no partners
SELECT vl.village, bp.partner, 'Has Partner' AS status
FROM village_locations vl
LEFT JOIN beneficiary_partner_data bp ON vl.village = bp.village
WHERE bp.partner IS NOT NULL
UNION
SELECT vl.village, 'No Partner', 'Unserved'
FROM village_locations vl
LEFT JOIN beneficiary_partner_data bp ON vl.village = bp.village
WHERE bp.partner IS NULL;


-- ================================
-- TASK 3: Subqueries
-- ================================

-- villages with above average coverage
SELECT village, coverage_pct
FROM (
    SELECT vl.village,
        ROUND(SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) / vl.total_population * 100, 2) AS coverage_pct
    FROM village_locations vl
    INNER JOIN beneficiary_partner_data bp ON vl.village = bp.village
    GROUP BY vl.village, vl.total_population
) AS coverage_table
WHERE coverage_pct > (
    SELECT AVG(coverage_pct) FROM (
        SELECT ROUND(SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) / vl.total_population * 100, 2) AS coverage_pct
        FROM village_locations vl
        INNER JOIN beneficiary_partner_data bp ON vl.village = bp.village
        GROUP BY vl.village, vl.total_population
    ) AS avg_table
);

-- partners above average beneficiaries
SELECT partner,
    SUM(CASE WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
        ELSE beneficiaries END) AS total_individuals
FROM beneficiary_partner_data
GROUP BY partner
HAVING total_individuals > (
    SELECT AVG(partner_total) FROM (
        SELECT SUM(CASE WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
            ELSE beneficiaries END) AS partner_total
        FROM beneficiary_partner_data
        GROUP BY partner
    ) AS avg_table
);


-- ================================
-- TASK 4: CTEs
-- ================================

WITH sub_county_summary AS (
    SELECT jh_sc.name AS sub_county, jh_c.name AS county,
        SUM(vl.total_population) AS total_population,
        SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) AS total_beneficiaries
    FROM jurisdiction_hierarchy jh_v
    JOIN jurisdiction_hierarchy jh_sc ON jh_v.parent = jh_sc.name
    JOIN jurisdiction_hierarchy jh_c ON jh_sc.parent = jh_c.name
    JOIN village_locations vl ON jh_v.name = vl.village
    LEFT JOIN beneficiary_partner_data bp ON vl.village = bp.village
    WHERE jh_v.level = 'Village'
    GROUP BY jh_sc.name, jh_c.name
)
SELECT sub_county, county, total_population, total_beneficiaries,
    ROUND(total_beneficiaries / total_population * 100, 2) AS coverage_pct,
    RANK() OVER (ORDER BY total_beneficiaries DESC) AS coverage_rank
FROM sub_county_summary;


-- ================================
-- TASK 5: Window Functions
-- ================================

-- rank partners by total beneficiaries
SELECT partner, total_individuals,
    RANK() OVER (ORDER BY total_individuals DESC) AS rnk
FROM (
    SELECT partner,
        SUM(CASE WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
            ELSE beneficiaries END) AS total_individuals
    FROM beneficiary_partner_data
    GROUP BY partner
) AS totals;

-- rank sub-counties within each county
SELECT jh_sc.name AS sub_county, jh_c.name AS county,
    SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
        ELSE bp.beneficiaries END) AS total_beneficiaries,
    RANK() OVER (PARTITION BY jh_c.name ORDER BY
        SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
        ELSE bp.beneficiaries END) DESC) AS rank_in_county
FROM jurisdiction_hierarchy jh_v
JOIN jurisdiction_hierarchy jh_sc ON jh_v.parent = jh_sc.name
JOIN jurisdiction_hierarchy jh_c ON jh_sc.parent = jh_c.name
JOIN village_locations vl ON jh_v.name = vl.village
JOIN beneficiary_partner_data bp ON vl.village = bp.village
WHERE jh_v.level = 'Village'
GROUP BY jh_sc.name, jh_c.name;

-- top partner per sub-county using ROW_NUMBER
SELECT sub_county, county, partner, total_beneficiaries
FROM (
    SELECT jh_sc.name AS sub_county, jh_c.name AS county, bp.partner,
        SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) AS total_beneficiaries,
        ROW_NUMBER() OVER (PARTITION BY jh_sc.name ORDER BY
            SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) DESC) AS rn
    FROM jurisdiction_hierarchy jh_v
    JOIN jurisdiction_hierarchy jh_sc ON jh_v.parent = jh_sc.name
    JOIN jurisdiction_hierarchy jh_c ON jh_sc.parent = jh_c.name
    JOIN village_locations vl ON jh_v.name = vl.village
    JOIN beneficiary_partner_data bp ON vl.village = bp.village
    WHERE jh_v.level = 'Village'
    GROUP BY jh_sc.name, jh_c.name, bp.partner
) ranked
WHERE rn = 1;


-- ================================
-- TASK 6: Views
-- ================================

CREATE VIEW district_summary AS
SELECT jh_sc.name AS sub_county, jh_c.name AS county,
    SUM(vl.total_population) AS total_population,
    SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
        ELSE bp.beneficiaries END) AS total_beneficiaries,
    ROUND(SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
        ELSE bp.beneficiaries END) / SUM(vl.total_population) * 100, 2) AS coverage_pct,
    COUNT(DISTINCT bp.partner) AS num_partners
FROM jurisdiction_hierarchy jh_v
JOIN jurisdiction_hierarchy jh_sc ON jh_v.parent = jh_sc.name
JOIN jurisdiction_hierarchy jh_c ON jh_sc.parent = jh_c.name
JOIN village_locations vl ON jh_v.name = vl.village
LEFT JOIN beneficiary_partner_data bp ON vl.village = bp.village
WHERE jh_v.level = 'Village'
GROUP BY jh_sc.name, jh_c.name;

SELECT * FROM district_summary;

CREATE VIEW partner_summary AS
SELECT bp.partner,
    COUNT(DISTINCT bp.village) AS villages_served,
    COUNT(DISTINCT jh_sc.name) AS sub_counties_reached,
    SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
        ELSE bp.beneficiaries END) AS total_beneficiaries
FROM beneficiary_partner_data bp
JOIN village_locations vl ON bp.village = vl.village
JOIN jurisdiction_hierarchy jh_v ON vl.village = jh_v.name
JOIN jurisdiction_hierarchy jh_sc ON jh_v.parent = jh_sc.name
JOIN jurisdiction_hierarchy jh_c ON jh_sc.parent = jh_c.name
GROUP BY bp.partner;

SELECT * FROM partner_summary;


-- ================================
-- TASK 7: Triggers
-- ================================

CREATE TABLE insert_log (
    log_id INTEGER PRIMARY KEY AUTO_INCREMENT,
    log_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    partner VARCHAR(30),
    village VARCHAR(30),
    message VARCHAR(255)
);

DELIMITER $$

CREATE TRIGGER trg_log_insert
AFTER INSERT ON beneficiary_partner_data
FOR EACH ROW
BEGIN
    INSERT INTO insert_log (partner, village, message)
    VALUES (NEW.partner, NEW.village,
        CONCAT('New record added for ', NEW.partner, ' in ', NEW.village));
END$$

CREATE TRIGGER trg_prevent_negative
BEFORE INSERT ON beneficiary_partner_data
FOR EACH ROW
BEGIN
    IF NEW.beneficiaries < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'beneficiaries cannot be negative';
    END IF;
END$$

DELIMITER ;


-- ================================
-- TASK 8: Stored Procedures
-- ================================

DELIMITER $$

CREATE PROCEDURE GetPartnerReport(IN p_partner VARCHAR(30))
BEGIN
    WITH totals AS (
        SELECT partner,
            COUNT(DISTINCT village) AS villages_served,
            SUM(CASE WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
                ELSE beneficiaries END) AS total_beneficiaries
        FROM beneficiary_partner_data
        GROUP BY partner
    )
    SELECT t.partner, t.villages_served, t.total_beneficiaries,
        RANK() OVER (ORDER BY t.total_beneficiaries DESC) AS overall_rank
    FROM totals t
    WHERE t.partner = p_partner;
END$$

CREATE PROCEDURE GetDistrictImpact(IN p_district VARCHAR(30))
BEGIN
    SELECT jh_sc.name AS sub_county, jh_c.name AS county,
        SUM(vl.total_population) AS district_population,
        SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) AS total_beneficiaries,
        ROUND(SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) / SUM(vl.total_population) * 100, 2) AS coverage_pct,
        COUNT(DISTINCT bp.partner) AS num_partners
    FROM jurisdiction_hierarchy jh_v
    JOIN jurisdiction_hierarchy jh_sc ON jh_v.parent = jh_sc.name
    JOIN jurisdiction_hierarchy jh_c ON jh_sc.parent = jh_c.name
    JOIN village_locations vl ON jh_v.name = vl.village
    LEFT JOIN beneficiary_partner_data bp ON vl.village = bp.village
    WHERE jh_v.level = 'Village' AND jh_sc.name = p_district
    GROUP BY jh_sc.name, jh_c.name;
END$$

DELIMITER ;

CALL GetPartnerReport('IRC');
CALL GetDistrictImpact('Kasarani');


-- ================================
-- TASK 9: Bonus
-- ================================

-- partners in more than 3 villages
SELECT partner, COUNT(DISTINCT village) AS villages_served
FROM beneficiary_partner_data
GROUP BY partner
HAVING villages_served > 3;

-- sub-counties with more than 10000 beneficiaries
SELECT sub_county, county, total_beneficiaries
FROM district_summary
WHERE total_beneficiaries > 10000;

-- dominant partner per sub-county
SELECT sub_county, county, partner, total_beneficiaries
FROM (
    SELECT jh_sc.name AS sub_county, jh_c.name AS county, bp.partner,
        SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) AS total_beneficiaries,
        RANK() OVER (PARTITION BY jh_sc.name ORDER BY
            SUM(CASE WHEN bp.beneficiary_type = 'Households' THEN bp.beneficiaries * 6
            ELSE bp.beneficiaries END) DESC) AS rnk
    FROM jurisdiction_hierarchy jh_v
    JOIN jurisdiction_hierarchy jh_sc ON jh_v.parent = jh_sc.name
    JOIN jurisdiction_hierarchy jh_c ON jh_sc.parent = jh_c.name
    JOIN village_locations vl ON jh_v.name = vl.village
    JOIN beneficiary_partner_data bp ON vl.village = bp.village
    WHERE jh_v.level = 'Village'
    GROUP BY jh_sc.name, jh_c.name, bp.partner
) ranked
WHERE rnk = 1;
