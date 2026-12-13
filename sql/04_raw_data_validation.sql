--vertifying that the records were imported successfully.
--verify the database is active.
USE MedicationShortagesCanada;
GO

SELECT DB_NAME() AS active_database;

--verify the table name
SELECT name
FROM sys.tables
WHERE schema_id = SCHEMA_ID('raw_data');

--verify the record count, column count and unique report ids
SELECT COUNT(*) AS total_records
FROM raw_data.shortage_reports;

SELECT COUNT(*) AS total_columns
FROM sys.columns
WHERE object_id = OBJECT_ID('raw_data.shortage_reports');

SELECT COUNT(DISTINCT id) AS unique_report_ids
FROM raw_data.shortage_reports;

--inspect the fist 100 records to ensure the data was imported correctly.
SELECT TOP 100 *
FROM raw_data.shortage_reports;

--verify drug ingredients table was imported successfully.
USE MedicationShortagesCanada;
GO

SELECT DB_NAME() AS active_database;

SELECT name
FROM sys.tables
WHERE schema_id = SCHEMA_ID('raw_data');

SELECT COUNT(*) AS total_records
FROM raw_data.drug_ingredients;

SELECT COUNT(*) AS total_columns
FROM sys.columns
WHERE object_id = OBJECT_ID('raw_data.drug_ingredients');

SELECT name AS column_name
FROM sys.columns
WHERE object_id = OBJECT_ID('raw_data.drug_ingredients')
ORDER BY column_id;

--drug_id is the medication id
--drug_drug_ingredients_id is the association id between the medication and the ingredient, the only one that won't repeat
--drug_drug_ingredients_ingredient_id is the ingredient id

-- run a distinct count query on these 3 columns because we want to identify which would be the best primary key for this table, and having duplicates in the primary key column would be a problem. 
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT drug_id) AS unique_drug_ids,
    COUNT(DISTINCT drug_drug_ingredients_id) AS unique_drug_ingredient_associated_ids,
    COUNT(DISTINCT drug_drug_ingredients_ingredient_id) AS unique_drug_ingredient_ids
FROM raw_data.drug_ingredients;
--the outputted result that of the 11,217 records, only 11,204 of them had dintinct drug-ingredient relationships
-- this means that the remaining 13 records could possibily be duplicates or missing identifiers, so I have to verify what these 13 records

-- Uing IS NULL and COUNT(*), you identified 13 records with missing association ids, not any duplicates That leaves 11,204 non-null association ids, which is the same as the number of unique drug-ingredient relationships. This means that the 13 records with missing association ids are not duplicates, but rather records that are missing this specific identifier.
-- so the association id would serve as the best primary key for this table for now. 
SELECT * 
FROM raw_data.drug_ingredients
WHERE drug_drug_ingredients_id IS NULL;

-- to verify we could join by drug id, I'd have to check the shortage report. We've already verified in drug table that there wre 9211 unique drug ids
--the output that came out was 9211 unique drug ids from the shortage reports, which is a good sign as well
SELECT COUNT(DISTINCT [drug.id]) AS unique_drug_ids
FROM raw_data.shortage_reports;

--Now we can do do join, specifcally a left join, The idea is we want to shortage (reports) table as left
-- and we want to identify drug IDs that exisit in shortage report but missing from drug igrendeitsn (rigtth)
-- the utput of the query was 0 results, which means that all the drug ids in the shortage reports table exist in the drug ingredients table. This is a good sign as well,  
SELECT sr.[drug.id], di.drug_id
FROM raw_data.shortage_reports as sr
LEFT JOIN raw_data.drug_ingredients as di
ON sr.[drug.id] = di.drug_id
WHERE di.drug_id IS NULL;

--do the same thing in reverse
-- the output of the query was 0 results 
SELECT sr.[drug.id], di.drug_id
FROM  raw_data.drug_ingredients as  di
LEFT JOIN raw_data.shortage_reports as sr
ON sr.[drug.id] = di.drug_id
WHERE sr.[drug.id] IS NULL;

-- want to also check for join cardinality, it means shortage reports could have multiple reports per drug, or drug ingredients could have multiple ingredients per drugs
-- so after joining, it could be that the result set has more records than the original tables, which is a sign of a many-to-many relationship. In other words, row multiplication
-- so cpare the number of records before and after the join, if the number of records after the join is greater than the number of records before the join, then we have a many-to-many relationship.
-- this output 36019 records, that's an additional 5,816 records. Before joining it was 30,203 records in the shortage reports.
SELECT count(*) AS total_records_after_join
FROM raw_data.shortage_reports as sr
LEFT JOIN raw_data.drug_ingredients as di
ON sr.[drug.id] = di.drug_id

--despite the increase, the original shortage reports are retained
SELECT count (DISTINCT sr.id) AS unique_shortage_reports_after_join
FROM raw_data.shortage_reports as sr
LEFT JOIN raw_data.drug_ingredients as di
ON sr.[drug.id] = di.drug_id

--data validation is complete. The next step would be to create a new schema and table for clean data. In this new one, we'll have appropriate data types, relevenat columns, and others
