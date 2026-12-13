--now we'll look to select which columns should be included in the final clean data table

USE MedicationShortagesCanada;
GO
-- Verify the database is active.
SELECT DB_NAME() AS ActiveDatabase;
GO
-- Create a container to store medication shortage data. This would be the original data. I'll later create a table to store the cleaned data. The cleaned data will be used for analysis and reporting.
--but re-executing this query will attempt to create the schema again but it won't work because it already exisits. Same logic as before, add IF NULL, Begin and End
IF SCHEMA_ID('clean_data') IS NULL
BEGIN
    EXEC('CREATE SCHEMA clean_data');
END;
GO
--veryfying that the schema was created successfully. 
SELECT name
FROM sys.schemas
WHERE name = 'clean_data';

-- next is to select the relevant columsn guided by the primary research objectives:
--1. Identify recurring and prolonged medication shortage patterns
--2. Investigate factors associated with shortage patterns
--3. Identify potential medication supply vulnererabilities
-- can run the following query to get the column names
--**IMPORTANT**
SELECT name AS column_name
FROM sys.columns
WHERE object_id = OBJECT_ID('raw_data.shortage_reports')
ORDER BY column_id;

--Column1: id - retain
-- Column2: drug_current status - retain
SELECT DISTINCT [drug.current_status]
FROM raw_data.shortage_reports;

--Column 3: drug.id - retain

-- some columns have similar names/idea but I can verify if the values are the same or different. If they are the same, I can drop one of them. 

--Column 4: drug.drug_code - investigated, exclude
-- could drug code and drug id serve the same purposer as medication identifiers
SELECT COUNT(DISTINCT [drug.id]) AS unique_drug_ids,
       COUNT(DISTINCT [drug.drug_code]) AS unique_drug_codes
FROM raw_data.shortage_reports;

-- there were 13 fewer UNIQUE drug codes, I'd have to check if missing values could explain that difference
SELECT COUNT(DISTINCT [drug.id]) AS drugs_missing_code
FROM raw_data.shortage_reports
WHERE [drug.drug_code] IS NULL;

-- yes 13 unique drug IDs are associated with NULL drug codes
-- next is to determine if a drug ID could represent multiple drug codes, we want a one to one relationship in both directions because removing drug code will not affect distinguising medications with just drug id
SELECT [drug.id],
       COUNT(DISTINCT [drug.drug_code]) AS code_count
FROM raw_data.shortage_reports
GROUP BY [drug.id]
HAVING COUNT(DISTINCT [drug.drug_code]) > 1;

SELECT [drug.drug_code],
       COUNT(DISTINCT [drug.id]) AS id_count
FROM raw_data.shortage_reports
WHERE [drug.drug_code] IS NOT NULL
GROUP BY [drug.drug_code]
HAVING COUNT(DISTINCT [drug.id]) > 1;

--both results returned 0, so I will deem drug code as not needed

-- column 5: drug.updated_date - exclude
--column 6: drug.company.id - retain
--column 7: drug.company.created_date - exclude
--column 8: drug.company.updated_date - exclude
--column 9: drug.company.company_code--investigate, exclude
SELECT COUNT(DISTINCT [drug.company.id]) AS unique_company_ids,
       COUNT(DISTINCT [drug.company.company_code]) AS unique_company_codes
FROM raw_data.shortage_reports;

-- Since there is 1 fewer unique company code, investigate
-- whether a missing company code could explain the difference.

SELECT COUNT(DISTINCT [drug.company.id]) AS companies_missing_code
FROM raw_data.shortage_reports
WHERE [drug.company.company_code] IS NULL;

--yes there is 1
-- Verify whether a company ID is associated with multiple company codes.Verify the reverse relationship.

SELECT [drug.company.id],
       COUNT(DISTINCT [drug.company.company_code]) AS code_count
FROM raw_data.shortage_reports
GROUP BY [drug.company.id]
HAVING COUNT(DISTINCT [drug.company.company_code]) > 1;

SELECT [drug.company.company_code],
       COUNT(DISTINCT [drug.company.id]) AS id_count
FROM raw_data.shortage_reports
WHERE [drug.company.company_code] IS NOT NULL
GROUP BY [drug.company.company_code]
HAVING COUNT(DISTINCT [drug.company.id]) > 1;
--both returned 0,  so we can retain company ID and exlude company code

--Column 10: drug.company.mfr_code-investiage, same idea as column 9, exclude
SELECT COUNT(DISTINCT [drug.company.id]) AS unique_company_ids,
       COUNT(DISTINCT [drug.company.mfr_code]) AS unique_mfr_codes
FROM raw_data.shortage_reports;

-- Since there are 216 fewer unique manufacturer codes,
-- investigate whether missing values explain this difference.

SELECT COUNT(DISTINCT [drug.company.id]) AS companies_missing_mfr_code
FROM raw_data.shortage_reports
WHERE [drug.company.mfr_code] IS NULL;
-- Result: 216 unique company IDs are associated with NULL
-- manufacturer codes, potentially explaining the difference.

-- Check whether a company ID is associated with multiple manufacturer codes. Verify the reverse
SELECT [drug.company.id],
       COUNT(DISTINCT [drug.company.mfr_code]) AS mfr_count
FROM raw_data.shortage_reports
GROUP BY [drug.company.id]
HAVING COUNT(DISTINCT [drug.company.mfr_code]) > 1;

SELECT [drug.company.mfr_code],
       COUNT(DISTINCT [drug.company.id]) AS id_count
FROM raw_data.shortage_reports
WHERE [drug.company.mfr_code] IS NOT NULL
GROUP BY [drug.company.mfr_code]
HAVING COUNT(DISTINCT [drug.company.id]) > 1;
--both returned 0,  so we can retain company ID and exlude company manafacturer code

-- Columnn11: drug.company.name - retain
--column 12: drug.company.company_type - investigate, exclude
SELECT DISTINCT [drug.company.company_type]
FROM raw_data.shortage_reports;

--column 13: drug.company.address_mailing_flag - exclude
--coluumn 14: drug.company.address_billing_flag - exclude
--column 15: drug.company.address_notification_f1ag - exclude
--column 16: drug.company.adress_other - exclude
--column 17: drug.company.address_report_display - exclude
--column 18: drug.compnay.suite_number -exlude
--column 19: drug.company.street_name - exlude
--column 20: drug.company.province - exclude
 --column 21: drug.company.country - exlclude
 --column 22: drug.company.city - exclude
 --column 23: drug.company.postal_code-exlude
 --column 24: drug.company.post_office_box - exclude
 --column 25: drug.company.contact_information - exclucde
--Column26: drug.din - investigated, exclude
--drug.din does not provide any additional information that din doesn't alrady have, so we don't need to retain
-- it's called NULL-safe column comparison
-- 13 records have NULL values in drug.din, but not in din. All other records match. Therefore, retain din and exlcude drug.din since no DIN information will be lost. 
SELECT id, din, [drug.din], [drug.id]
FROM raw_data.shortage_reports
WHERE [din] <> [drug.din]
   OR ([din] IS NULL AND [drug.din] IS NOT NULL)
   OR ([din] IS NOT NULL AND [drug.din] IS NULL);
-- column 27: drug.brand_name - investigate -- retain
-- there are differences in branding, formatting and product details, best to retain both for useful info, but use drug.id for medication grouping
SELECT id, [drug.brand_name], en_drug_brand_name
FROM raw_data.shortage_reports
WHERE [drug.brand_name] <> en_drug_brand_name
   OR ([drug.brand_name] IS NULL AND en_drug_brand_name IS NOT NULL)
   OR ([drug.brand_name] IS NOT NULL AND en_drug_brand_name IS NULL);
--column 28: drug.brand_name_fr - exlude
--column 29: drug.description - investigate, retain, contains additional information about the medications, could help to interpret shortage patterns
SELECT DISTINCT [drug.descriptor]
FROM raw_data.shortage_reports;
--column 30: drug.pediatric flag - investigate, retain, only true and false, no null values, could help with investigated whether pediatric classification is associated with shortage pattern
SELECT DISTINCT [drug.pediatric_flag]
FROM raw_data.shortage_reports;

--column 31: drug.accession_number, investigate, exclude 
SELECT COUNT(DISTINCT [drug.id]) AS unique_drug_ids,
       COUNT(DISTINCT [drug.accession_number]) AS unique_accession_numbers
FROM raw_data.shortage_reports;
-- 7,221 difference. Inspect if missing values could explain difference
SELECT COUNT(DISTINCT [drug.id]) AS drugs_missing_accession
FROM raw_data.shortage_reports
WHERE [drug.accession_number] IS NULL;

--confirmed null values make up difference. lastly check if drug id is associated with multiple acession numbers. And the reverse relationship
SELECT [drug.id],
       COUNT(DISTINCT [drug.accession_number]) AS accession_count
FROM raw_data.shortage_reports
GROUP BY [drug.id]
HAVING COUNT(DISTINCT [drug.accession_number]) > 1;

SELECT [drug.accession_number],
       COUNT(DISTINCT [drug.id]) AS id_count
FROM raw_data.shortage_reports
WHERE [drug.accession_number] IS NOT NULL
GROUP BY [drug.accession_number]
HAVING COUNT(DISTINCT [drug.id]) > 1;
--both querries returened 0 rows, confirms one to one relationship, won't affect abilitiy to distinguish medications

-- column 32: drug.number_of_ais - retain, active ingredients
--column 33: drug.active ingredient_group_no -- retain
--column 34: created_date -- retain
--column 35: type.id - exclude
--column 36: type.label - retain (description, type ID was in numbers 1 and 2 to show same thing. Easier to read)
SELECT DISTINCT [type.id], [type.label]
FROM raw_data.shortage_reports
ORDER BY [type.id];

--column 37: din - retain
--column 38: company_name -- retain, different names, best to keep

SELECT id, [drug.company.id], [drug.company.name], company_name
FROM raw_data.shortage_reports
WHERE [drug.company.name] <> company_name
   OR ([drug.company.name] IS NULL AND company_name IS NOT NULL)
   OR ([drug.company.name] IS NOT NULL AND company_name IS NULL);

--column 39: atc_number - retain
-- column 40: atc_description - retain
-- column 41: anticipated_start_date - retain 
-- column 42: estimated_end_date - retain
--column 43: hc_updated_date - exclude
--column 44: actual_start_date - retain
--column 45: actual_end_date - retain
-- column 46: discontinuation_date - retain
-- column 47: anticipated_discontinuation_date - retain
-- column 48: decision_reversal - retain
--column 49: shortage_reason.id - exclude
--column 50: shorage_reason.en_reason - retain
-- column 51: shorage_reason.fr_reason - exclude
--column 52: shortage_reason.active - exclude
-- column 53: en_supply_disruption_mitigation - retain
-- column 54: fr_supply_disruption_mitigation - exclude
-- column 55: en_discontiunation_comments = retain
-- column 56: fr_discontinuation_comments - exclude
-- column 57: discontinuance_reason.id - exlude

SELECT DISTINCT [discontinuance_reason.id],
       [discontinuance_reason.en_reason]
FROM raw_data.shortage_reports
ORDER BY [discontinuance_reason.id];

--column 58: disctontinuance_reason.en_reason - retain
-- column 59: discontinuance_reason.fr-reason - exclude
-- column 60: discontinuance_reason.active - exclude
SELECT DISTINCT [discontinuance_reason.active]
FROM raw_data.shortage_reports;
--column 61: updated_date - retain
--column 62: status - retain
SELECT DISTINCT [status]
FROM raw_data.shortage_reports;
-- column 63: en_comments - retain
-- column 64: fr_comments - exclude
-- column 65: hc_en_comments - retain
--column 66: hc_fr_comments - exclude
-- column 67: en_drug_brand_name - retain, checked on column 27
-- column 68: en_drug_common_name - retain
-- column 69: fr_drug_brand_name - exclude
-- column 70: fr_drug_common_name - exclude
-- column 71: en_ingredientns - retain
-- column 72: fr_ingredients - exclude
-- column 73: drug_strenght - retain
-- column 74: drug_dosage form - retain
-- column 75: drug_dosage_form_fr - exclude
-- column 76: drug_route - retain
-- column 77: drug_route_fr: exclude
-- column 78: drug_package_quantity - retain
-- column 79: resolved - retain
-- column 80: avoided - retain
-- column 81: advance - retain
-- column 82: late_submission - retain
-- column 83: shortage_duplicated - retain
--column 84: discontinuance duplicated - retain
-- column 85: draft - exclude, false is the only value, no variation, no reports are flagged as drafts
-- column 86: discontinuation_duplication - retain
SELECT DISTINCT [discontinuance_duplicated],
                [discontinuation_duplication]
FROM raw_data.shortage_reports;
--column 87: shortage_diplication - retain
SELECT DISTINCT [shortage_duplicated],
                [shortage_duplication]
FROM raw_data.shortage_reports;

--column 88: unknown_estiamated_end_date - exclude, could not determine definition
-- column 89: marker_a1 - exclude
-- column 90: marker_a2 - exclude
-- column 91: marker_b3 - exclude
-- column 92: late_marker_disabled - exclude
-- column 93: marker_a3 - exclude

--column 94: tier_3 - retain, identifies tier 3 shortages
SELECT DISTINCT [tier_3]
FROM raw_data.shortage_reports;

SELECT DISTINCT [status], [avoided]
FROM raw_data.shortage_reports
ORDER BY [status];

-- repeat the same relevancy check for the drug_ingredients table
SELECT column_id, name AS column_name
FROM sys.columns
WHERE object_id = OBJECT_ID('raw_data.drug_ingredients')
ORDER BY column_id;

-- column 1: drug_id - retain
-- column 2: drug_drug_ingredients_id - retain
-- column 3: drug_drug_ingredients_ingredient_id - retain
-- column 4: drug_drug_ingredients_ingredient_ingredient_code - exclude
-- column 5: drug_drug_ingredients_ingredient_en_name - retain
-- column 6: drug_drug_ingredients_ingredient_fr_name - exclude
-- column 7: drug_drug_ingredients_ingredient_supplied_ind - exclude
-- column 8: drug_drug_ingredients_strength - retain
-- column 9: drug_drug_ingredients_strength_unit - retain
-- column 10: drug_drug_ingredients_strength_type - exclude, all values are null, no other information to help with analysis
SELECT DISTINCT [drug_drug_ingredients_strength_type]
FROM raw_data.drug_ingredients;

-- column 11: drug_drug_ingredients_dosage_value - retain
SELECT DISTINCT [drug_drug_ingredients_dosage_value] 
FROM raw_data.drug_ingredients;

-- column 12: drug_drug_ingredients_dosage_unit - retain
SELECT DISTINCT [drug_drug_ingredients_dosage_unit]
FROM raw_data.drug_ingredients;

-- column 13: drug_drug_ingredients_base - exclude
SELECT DISTINCT [drug_drug_ingredients_base]
FROM raw_data.drug_ingredients;
