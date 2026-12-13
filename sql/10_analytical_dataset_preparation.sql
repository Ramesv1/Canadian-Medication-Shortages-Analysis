/*
File 10 - Analytical Dataset Preparation

Purpose:
Prepare the validated clean tables for statistical analysis in R.

Objectives:
- Create a separate schema for analytical datasets.
- Create a reusable view combining shortage reports with drug ingredients.
- Preserve the original granularity of both clean tables.
- Validate the record count and relationships within the analytical view.
- Account for additional rows resulting from multiple ingredient associations.

Expected Outcome:
Two validated clean tables and one analytical view, providing
the necessary datasets for report-level, medication-level,
and ingredient-level analysis.

Next Steps:
Complete Phase 2 (SQL) and transition into Phase 3 (R),
where exploratory data analysis, hypothesis testing, and
statistical modelling will be performed.
*/

USE MedicationShortagesCanada;
GO

-- Create a separate schema to organize analytical datasets
IF SCHEMA_ID('analytical_data') IS NULL
BEGIN
    EXEC('CREATE SCHEMA analytical_data');
END;

-- Verify that the analytical schema has been created
SELECT name
FROM sys.schemas
WHERE name = 'analytical_data';

-- Create a reusable analytical view combining reports and ingredients
GO

CREATE OR ALTER VIEW [analytical_data].[vw_report_ingredients] AS

SELECT
    sr.*,
    -- Include ingredient-specific information from the ingredients table
    di.drug_drug_ingredients_id,
    di.drug_drug_ingredients_ingredient_id,
    di.drug_drug_ingredients_ingredient_en_name,
    di.drug_drug_ingredients_strength,
    di.drug_drug_ingredients_strength_unit,
    di.drug_drug_ingredients_dosage_value,
    di.drug_drug_ingredients_dosage_unit

FROM [clean_data].[shortage_reports] AS sr
-- Preserve all shortage reports and their corresponding ingredients
LEFT JOIN [clean_data].[drug_ingredients] AS di
    ON sr.[drug.id] = di.drug_id;
GO

-- Verify the total number of records in the analytical view
SELECT COUNT(*) AS total_records
FROM [analytical_data].[vw_report_ingredients];

-- Verify the total number of columns in the analytical view
SELECT COUNT(*) AS total_columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'analytical_data'
    AND TABLE_NAME = 'vw_report_ingredients';

-- Verify that all unique shortage report IDs are preserved
SELECT COUNT(DISTINCT id) AS unique_report_ids
FROM [analytical_data].[vw_report_ingredients];

-- Verify that all unique drug IDs are preserved
SELECT COUNT(DISTINCT [drug.id]) AS unique_drug_ids
FROM [analytical_data].[vw_report_ingredients];

-- Verify that all unique ingredient association IDs are preserved
SELECT COUNT(DISTINCT drug_drug_ingredients_id) AS unique_association_ids
FROM [analytical_data].[vw_report_ingredients];

-- Verify that all unique active ingredient IDs are preserved
SELECT COUNT(DISTINCT drug_drug_ingredients_ingredient_id) AS unique_ingredient_ids
FROM [analytical_data].[vw_report_ingredients];

-- Verify the number of drugs with missing ingredient information
SELECT COUNT(DISTINCT [drug.id]) AS drugs_missing_ingredients
FROM [analytical_data].[vw_report_ingredients]
WHERE drug_drug_ingredients_id IS NULL;

-- Check for ingredient associations missing from the analytical view
SELECT DISTINCT di.drug_drug_ingredients_id
FROM [clean_data].[drug_ingredients] AS di
LEFT JOIN [analytical_data].[vw_report_ingredients] AS vi
    ON di.drug_drug_ingredients_id = vi.drug_drug_ingredients_id
WHERE di.drug_drug_ingredients_id IS NOT NULL
    AND vi.drug_drug_ingredients_id IS NULL;

/*
Final Summary:

- Successfully created the analytical_data schema.
- Created a reusable report-ingredient analytical view.
- Validated all 36,019 records and 54 columns.
- Preserved all 30,203 unique report IDs.
- Preserved all 9,211 unique drug IDs.
- Preserved all 11,204 populated ingredient association IDs.
- Preserved all 1,447 unique active ingredient IDs.
- Accounted for 13 drugs with missing ingredient information.
- No missing populated ingredient associations detected.

Analytical Considerations:
The analytical view contains multiple rows per report for
medications with multiple ingredient associations.
Distinct report IDs must be considered when calculating
shortage frequencies to prevent inflated counts.

Conclusion:
The datasets have passed the planned validation checks
and are ready for statistical analysis in R.

Phase 2 - SQL Data Preparation Complete.
*/