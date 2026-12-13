-- run multiple verfications similar to file 04 to ensure all records are accounted for, AND to account for the missing data information noted in 07
USE MedicationShortagesCanada;
GO

-- Verify the number of records in the clean shortage reports table
SELECT COUNT(*) AS total_records
FROM [clean_data].[shortage_reports];

-- Verify the number of records in the clean drug ingredients table
SELECT COUNT(*) AS total_records
FROM [clean_data].[drug_ingredients];

-- Verify the number of columns in the clean shortage records table
SELECT COUNT (*) AS total_columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'clean_data'
    AND TABLE_NAME = 'shortage_reports';

-- Verify the number of columns in the clean ingredients records table

SELECT COUNT(*) AS total_columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'clean_data'
    AND TABLE_NAME = 'drug_ingredients';

-- Verify the number of unique report IDs
SELECT COUNT(DISTINCT id) AS unique_report_ids
FROM [clean_data].[shortage_reports];

-- Verify the number of unique ingredient association IDs
SELECT COUNT(DISTINCT drug_drug_ingredients_id) AS unique_association_ids
FROM [clean_data].[drug_ingredients];

-- Check for duplicate report IDs
SELECT id, COUNT(*) AS duplicate_count
FROM [clean_data].[shortage_reports]
GROUP BY id
HAVING COUNT(*) > 1;

-- Check for duplicate ingredient association IDs
SELECT drug_drug_ingredients_id, COUNT(*) AS duplicate_count
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NOT NULL
GROUP BY drug_drug_ingredients_id
HAVING COUNT(*) > 1;

-- Check for NULL report IDs
SELECT COUNT(*) AS null_report_ids
FROM [clean_data].[shortage_reports]
WHERE id IS NULL;

-- Check for NULL drug IDs in shortage reports
SELECT COUNT(*) AS null_drug_ids
FROM [clean_data].[shortage_reports]
WHERE [drug.id] IS NULL;

-- Check for NULL drug IDs in drug ingredients
SELECT COUNT(*) AS null_drug_ids
FROM [clean_data].[drug_ingredients]
WHERE drug_id IS NULL;

-- Check for NULL ingredient association IDs - expcted 13
SELECT COUNT(*) AS null_association_ids
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NULL;

-- Check for NULL ingredient IDs - expected 13
SELECT COUNT(*) AS null_ingredient_ids
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_ingredient_id IS NULL;

-- Verify the data types of the clean shortage reports table established in file 08
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    DATETIME_PRECISION,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'clean_data'
    AND TABLE_NAME = 'shortage_reports'
ORDER BY ORDINAL_POSITION;

-- Compare the expected data types from File 08 against the actual data types
SELECT
    expected.column_name,
    expected.data_type AS expected_data_type,
    actual.DATA_TYPE AS actual_data_type,
    expected.max_length AS expected_length,
    actual.CHARACTER_MAXIMUM_LENGTH AS actual_length,

    -- Return TRUE if all specified column properties match
    CASE
        WHEN expected.data_type = actual.DATA_TYPE
        AND ISNULL(expected.max_length, -2) = 
            ISNULL(actual.CHARACTER_MAXIMUM_LENGTH, -2)
        AND ISNULL(expected.datetime_precision, -1) = 
            ISNULL(actual.DATETIME_PRECISION, -1)
        AND expected.is_nullable = actual.IS_NULLABLE
        THEN 'TRUE'
        ELSE 'FALSE'
    END AS validation_result

-- Manually define the expected column properties established in File 08
FROM (
    VALUES
        ('id', 'int', NULL, NULL, 'NO'),
        ('drug.current_status', 'nvarchar', 50, NULL, 'YES'),
        ('drug.id', 'int', NULL, NULL, 'YES'),
        ('drug.company.id', 'int', NULL, NULL, 'YES'),
        ('drug.company.name', 'nvarchar', 100, NULL, 'YES'),
        ('drug.brand_name', 'nvarchar', 150, NULL, 'YES'),
        ('drug.descriptor', 'nvarchar', 255, NULL, 'YES'),
        ('drug.pediatric_flag', 'bit', NULL, NULL, 'YES'),
        ('drug.number_of_ais', 'int', NULL, NULL, 'YES'),
        ('drug.ai_group_no', 'varchar', 10, NULL, 'YES'),
        ('created_date', 'datetimeoffset', NULL, 0, 'YES'),
        ('type.label', 'nvarchar', 50, NULL, 'YES'),
        ('din', 'varchar', 8, NULL, 'YES'),
        ('company_name', 'nvarchar', 100, NULL, 'YES'),
        ('atc_number', 'varchar', 10, NULL, 'YES'),
        ('atc_description', 'nvarchar', 255, NULL, 'YES'),
        ('anticipated_start_date', 'date', NULL, 0, 'YES'),
        ('estimated_end_date', 'date', NULL, 0, 'YES'),
        ('actual_start_date', 'date', NULL, 0, 'YES'),
        ('actual_end_date', 'date', NULL, 0, 'YES'),
        ('discontinuation_date', 'date', NULL, 0, 'YES'),
        ('anticipated_discontinuation_date', 'date', NULL, 0, 'YES'),
        ('decision_reversal', 'bit', NULL, NULL, 'YES'),
        ('shortage_reason.en_reason', 'nvarchar', 100, NULL, 'YES'),
        ('en_supply_disruption_mitigation', 'nvarchar', 1000, NULL, 'YES'),
        ('en_discontinuation_comments', 'nvarchar', -1, NULL, 'YES'),
        ('discontinuance_reason.en_reason', 'nvarchar', 50, NULL, 'YES'),
        ('updated_date', 'datetimeoffset', NULL, 0, 'YES'),
        ('status', 'nvarchar', 50, NULL, 'YES'),
        ('en_comments', 'nvarchar', -1, NULL, 'YES'),
        ('hc_en_comments', 'nvarchar', 500, NULL, 'YES'),
        ('en_drug_brand_name', 'nvarchar', 150, NULL, 'YES'),
        ('en_drug_common_name', 'nvarchar', 255, NULL, 'YES'),
        ('en_ingredients', 'nvarchar', -1, NULL, 'YES'),
        ('drug_strength', 'nvarchar', 500, NULL, 'YES'),
        ('drug_dosage_form', 'nvarchar', 100, NULL, 'YES'),
        ('drug_route', 'nvarchar', 255, NULL, 'YES'),
        ('drug_package_quantity', 'nvarchar', 255, NULL, 'YES'),
        ('resolved', 'bit', NULL, NULL, 'YES'),
        ('avoided', 'bit', NULL, NULL, 'YES'),
        ('advance', 'bit', NULL, NULL, 'YES'),
        ('late_submission', 'bit', NULL, NULL, 'YES'),
        ('shortage_duplicated', 'bit', NULL, NULL, 'YES'),
        ('discontinuance_duplicated', 'bit', NULL, NULL, 'YES'),
        ('discontinuation_duplication', 'bit', NULL, NULL, 'YES'),
        ('shortage_duplication', 'bit', NULL, NULL, 'YES'),
        ('tier_3', 'bit', NULL, NULL, 'YES')

-- Assign a table alias and column names to the manually defined values
) AS expected (
    column_name,
    data_type,
    max_length,
    datetime_precision,
    is_nullable
)

-- Match each expected column against the actual column metadata
-- LEFT JOIN ensures missing columns are also identified
LEFT JOIN INFORMATION_SCHEMA.COLUMNS AS actual
    ON expected.column_name = actual.COLUMN_NAME
    AND actual.TABLE_SCHEMA = 'clean_data'
    AND actual.TABLE_NAME = 'shortage_reports'

-- Display the results in the original table column order
ORDER BY actual.ORDINAL_POSITION;

-- Compare the expected and actual column properties of the drug ingredients table
SELECT
    expected.column_name,
    expected.data_type AS expected_data_type,
    actual.DATA_TYPE AS actual_data_type,
    expected.max_length AS expected_length,
    actual.CHARACTER_MAXIMUM_LENGTH AS actual_length,
    expected.numeric_precision AS expected_precision,
    actual.NUMERIC_PRECISION AS actual_precision,
    expected.numeric_scale AS expected_scale,
    actual.NUMERIC_SCALE AS actual_scale,

    -- Return TRUE if all specified column properties match
    CASE
        WHEN expected.data_type = actual.DATA_TYPE
        AND ISNULL(expected.max_length, -2) =
            ISNULL(actual.CHARACTER_MAXIMUM_LENGTH, -2)

        -- Verify numeric precision and scale, accounting for NULL values
        AND ISNULL(expected.numeric_precision, -1) =
            ISNULL(CAST(actual.NUMERIC_PRECISION AS INT), -1)
        AND ISNULL(expected.numeric_scale, -1) =
            ISNULL(actual.NUMERIC_SCALE, -1)

        AND expected.is_nullable = actual.IS_NULLABLE
        THEN 'TRUE'
        ELSE 'FALSE'
    END AS validation_result

-- Manually define the expected column properties from File 08
FROM (
    VALUES
        ('drug_id', 'int', NULL, 10, 0, 'NO'),
        ('drug_drug_ingredients_id', 'int', NULL, 10, 0, 'YES'),
        ('drug_drug_ingredients_ingredient_id', 'int', NULL, 10, 0, 'YES'),
        ('drug_drug_ingredients_ingredient_en_name', 'nvarchar', 150, NULL, NULL, 'YES'),
        ('drug_drug_ingredients_strength', 'decimal', NULL, 18, 6, 'YES'),
        ('drug_drug_ingredients_strength_unit', 'nvarchar', 25, NULL, NULL, 'YES'),
        ('drug_drug_ingredients_dosage_value', 'decimal', NULL, 18, 6, 'YES'),
        ('drug_drug_ingredients_dosage_unit', 'nvarchar', 25, NULL, NULL, 'YES')

-- Assign column names to the manually defined values
) AS expected (
    column_name,
    data_type,
    max_length,
    numeric_precision,
    numeric_scale,
    is_nullable
)

-- Match expected columns against the actual column metadata
LEFT JOIN INFORMATION_SCHEMA.COLUMNS AS actual
    ON expected.column_name = actual.COLUMN_NAME
    AND actual.TABLE_SCHEMA = 'clean_data'
    AND actual.TABLE_NAME = 'drug_ingredients'

-- Display results in the original table column order
ORDER BY actual.ORDINAL_POSITION;

-- 
-- Retrieve the original JSON file for validation, plan is to 
-- repeat the extraction form 08 using a seperate temporary table
-- than compare it to clean shortage report table to ensure the leading zeroes were retained, and account for UTC offset
DECLARE @SourceJson NVARCHAR(MAX);

SELECT @SourceJson = BulkColumn
FROM OPENROWSET(
    BULK 'C:\SQLData\shortage_reports_progress.json',
    SINGLE_CLOB,
    CODEPAGE = '65001'
) AS source_file;

-- Verify that the retrieved JSON is valid
SELECT ISJSON(@SourceJson) AS valid_json;

-- Stop execution if the JSON is invalid
IF ISNULL(ISJSON(@SourceJson), 0) <> 1
    THROW 51000, 'Invalid or missing source JSON.', 1;

-- Remove the temporary table if it already exists
DROP TABLE IF EXISTS #ValidationOriginalValues;

-- Extract the original values of the four restored columns
SELECT *
INTO #ValidationOriginalValues
FROM OPENJSON(@SourceJson)
WITH (
    id INT '$.id',
    [drug.ai_group_no] NVARCHAR(MAX) '$.drug.ai_group_no',
    din NVARCHAR(MAX) '$.din',
    created_date NVARCHAR(MAX) '$.created_date',
    updated_date NVARCHAR(MAX) '$.updated_date'
);

-- Verify the number of extracted records and unique report IDs
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT id) AS unique_report_ids
FROM #ValidationOriginalValues;

-- Check for discrepancies between original and restored DIN values
SELECT
    sr.id,
    ov.din AS original_din,
    sr.din AS restored_din
FROM [clean_data].[shortage_reports] AS sr
INNER JOIN #ValidationOriginalValues AS ov
    ON sr.id = ov.id

-- Account for empty strings intentionally converted to NULL
-- Return records where the original and restored values differ
WHERE ISNULL(NULLIF(ov.din, ''), '') 
    <> ISNULL(sr.din, '');

-- Check for discrepancies between original and restored AI group numbers
SELECT
    sr.id,
    ov.[drug.ai_group_no] AS original_ai_group_no,
    sr.[drug.ai_group_no] AS restored_ai_group_no
FROM [clean_data].[shortage_reports] AS sr
INNER JOIN #ValidationOriginalValues AS ov
    ON sr.id = ov.id

-- Compare the original and restored values, accounting for NULLs
WHERE ISNULL(ov.[drug.ai_group_no], '')
    <> ISNULL(sr.[drug.ai_group_no], '');

-- Check for discrepancies between original and restored creation timestamps
SELECT
    sr.id,
    ov.created_date AS original_created_date,
    sr.created_date AS restored_created_date
FROM [clean_data].[shortage_reports] AS sr
INNER JOIN #ValidationOriginalValues AS ov
    ON sr.id = ov.id

-- Compare the original local date and time, excluding the UTC offset
WHERE CAST(CAST(ov.created_date AS DATETIMEOFFSET(7)) AS DATETIME2(7))
    <> CAST(sr.created_date AS DATETIME2(7))

-- Compare the original and restored UTC offsets separately
OR DATEPART(TZOFFSET, CAST(ov.created_date AS DATETIMEOFFSET(7)))
    <> DATEPART(TZOFFSET, sr.created_date)

-- Check for unexpected NULL values in either direction
OR (NULLIF(TRIM(ov.created_date), '') IS NOT NULL AND sr.created_date IS NULL)
OR (NULLIF(TRIM(ov.created_date), '') IS NULL AND sr.created_date IS NOT NULL);

-- Check for discrepancies between original and restored update timestamps
SELECT
    sr.id,
    ov.updated_date AS original_updated_date,
    sr.updated_date AS restored_updated_date
FROM [clean_data].[shortage_reports] AS sr
INNER JOIN #ValidationOriginalValues AS ov
    ON sr.id = ov.id

-- Compare the original local date and time, excluding the UTC offset
WHERE CAST(CAST(NULLIF(TRIM(ov.updated_date), '') AS DATETIMEOFFSET(7)) AS DATETIME2(7))
    <> CAST(sr.updated_date AS DATETIME2(7))

-- Compare the original and restored UTC offsets separately
OR DATEPART(TZOFFSET, CAST(NULLIF(TRIM(ov.updated_date), '') AS DATETIMEOFFSET(7)))
    <> DATEPART(TZOFFSET, sr.updated_date)

-- Check for unexpected NULL values in either direction
OR (NULLIF(TRIM(ov.updated_date), '') IS NOT NULL AND sr.updated_date IS NULL)
OR (NULLIF(TRIM(ov.updated_date), '') IS NULL AND sr.updated_date IS NOT NULL);

-- Tansformation accuracy validation
-- Check for clean shortage reports without a matching original JSON record
SELECT sr.id
FROM [clean_data].[shortage_reports] AS sr
LEFT JOIN #ValidationOriginalValues AS ov
    ON sr.id = ov.id
WHERE ov.id IS NULL;

-- Reverse the join to check for original JSON records missing from the clean table
SELECT ov.id
FROM #ValidationOriginalValues AS ov
LEFT JOIN [clean_data].[shortage_reports] AS sr
    ON ov.id = sr.id
WHERE sr.id IS NULL;

-- Check for raw shortage reports missing from the clean table
SELECT sr.id
FROM [raw_data].[shortage_reports] AS sr
LEFT JOIN [clean_data].[shortage_reports] AS cr
    ON CAST(sr.id AS INT) = cr.id
WHERE cr.id IS NULL;

-- Check for clean shortage reports missing from the raw table
SELECT cr.id
FROM [clean_data].[shortage_reports] AS cr
LEFT JOIN [raw_data].[shortage_reports] AS sr
    ON cr.id = CAST(sr.id AS INT)
WHERE sr.id IS NULL;0

-- Check for discrepancies following integer data type conversions
SELECT
    cr.id,
    sr.[drug.id] AS raw_drug_id,
    cr.[drug.id] AS clean_drug_id,
    sr.[drug.company.id] AS raw_company_id,
    cr.[drug.company.id] AS clean_company_id,
    sr.[drug.number_of_ais] AS raw_number_of_ais,
    cr.[drug.number_of_ais] AS clean_number_of_ais
FROM [raw_data].[shortage_reports] AS sr
INNER JOIN [clean_data].[shortage_reports] AS cr
    ON CAST(sr.id AS INT) = cr.id

-- Convert raw values to integers using the same logic as File 08
-- EXCEPT returns a row if any of the corresponding values differ
WHERE EXISTS (
    SELECT
        CAST(NULLIF(TRIM(sr.[drug.id]), '') AS INT),
        CAST(NULLIF(TRIM(sr.[drug.company.id]), '') AS INT),
        CAST(NULLIF(TRIM(sr.[drug.number_of_ais]), '') AS INT)
    EXCEPT
    SELECT
        cr.[drug.id],
        cr.[drug.company.id],
        cr.[drug.number_of_ais]
);

-- Check integer conversions for records with populated ingredient association IDs
SELECT
    cr.drug_drug_ingredients_id,
    sr.drug_id AS raw_drug_id,
    cr.drug_id AS clean_drug_id,
    sr.drug_drug_ingredients_ingredient_id AS raw_ingredient_id,
    cr.drug_drug_ingredients_ingredient_id AS clean_ingredient_id
FROM [raw_data].[drug_ingredients] AS sr
INNER JOIN [clean_data].[drug_ingredients] AS cr
    ON CAST(NULLIF(TRIM(sr.drug_drug_ingredients_id), '') AS INT)
        = cr.drug_drug_ingredients_id

-- Compare the converted raw integer values against the clean values
WHERE EXISTS (
    SELECT
        CAST(NULLIF(TRIM(sr.drug_id), '') AS INT),
        CAST(NULLIF(TRIM(sr.drug_drug_ingredients_ingredient_id), '') AS INT)
    EXCEPT
    SELECT
        cr.drug_id,
        cr.drug_drug_ingredients_ingredient_id
);

-- Check for raw ingredient association IDs missing from the clean table
SELECT sr.drug_drug_ingredients_id
FROM [raw_data].[drug_ingredients] AS sr
LEFT JOIN [clean_data].[drug_ingredients] AS cr
    ON CAST(NULLIF(TRIM(sr.drug_drug_ingredients_id), '') AS INT)
        = cr.drug_drug_ingredients_id
WHERE NULLIF(TRIM(sr.drug_drug_ingredients_id), '') IS NOT NULL
    AND cr.drug_drug_ingredients_id IS NULL;

-- Check for clean ingredient association IDs missing from the raw table
SELECT cr.drug_drug_ingredients_id
FROM [clean_data].[drug_ingredients] AS cr
LEFT JOIN [raw_data].[drug_ingredients] AS sr
    ON cr.drug_drug_ingredients_id
        = CAST(NULLIF(TRIM(sr.drug_drug_ingredients_id), '') AS INT)
WHERE cr.drug_drug_ingredients_id IS NOT NULL
    AND sr.drug_drug_ingredients_id IS NULL;

-- Check for NULL association records missing from the clean table
SELECT
    CAST(NULLIF(TRIM(drug_id), '') AS INT),
    CAST(NULLIF(TRIM(drug_drug_ingredients_ingredient_id), '') AS INT)
FROM [raw_data].[drug_ingredients]
WHERE NULLIF(TRIM(drug_drug_ingredients_id), '') IS NULL

EXCEPT

SELECT
    drug_id,
    drug_drug_ingredients_ingredient_id
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NULL;

-- Reverse the comparison to identify unexpected records in the clean table
SELECT
    drug_id,
    drug_drug_ingredients_ingredient_id
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NULL

EXCEPT

SELECT
    CAST(NULLIF(TRIM(drug_id), '') AS INT),
    CAST(NULLIF(TRIM(drug_drug_ingredients_ingredient_id), '') AS INT)
FROM [raw_data].[drug_ingredients]
WHERE NULLIF(TRIM(drug_drug_ingredients_id), '') IS NULL;

-- Check for discrepancies following Boolean data type conversions
SELECT cr.id
FROM [raw_data].[shortage_reports] AS sr
INNER JOIN [clean_data].[shortage_reports] AS cr
    ON CAST(sr.id AS INT) = cr.id

-- Convert the raw Boolean values using the same logic as File 08
-- EXCEPT identifies differences, including unexpected NULL values
WHERE EXISTS (
    SELECT
        CAST(NULLIF(TRIM(sr.[drug.pediatric_flag]), '') AS BIT),
        CAST(NULLIF(TRIM(sr.decision_reversal), '') AS BIT),
        CAST(NULLIF(TRIM(sr.resolved), '') AS BIT),
        CAST(NULLIF(TRIM(sr.avoided), '') AS BIT),
        CAST(NULLIF(TRIM(sr.advance), '') AS BIT),
        CAST(NULLIF(TRIM(sr.late_submission), '') AS BIT),
        CAST(NULLIF(TRIM(sr.shortage_duplicated), '') AS BIT),
        CAST(NULLIF(TRIM(sr.discontinuance_duplicated), '') AS BIT),
        CAST(NULLIF(TRIM(sr.discontinuation_duplication), '') AS BIT),
        CAST(NULLIF(TRIM(sr.shortage_duplication), '') AS BIT),
        CAST(NULLIF(TRIM(sr.tier_3), '') AS BIT)
    EXCEPT
    SELECT
        cr.[drug.pediatric_flag],
        cr.decision_reversal,
        cr.resolved,
        cr.avoided,
        cr.advance,
        cr.late_submission,
        cr.shortage_duplicated,
        cr.discontinuance_duplicated,
        cr.discontinuation_duplication,
        cr.shortage_duplication,
        cr.tier_3
);

-- Check for discrepancies following calendar date conversions
SELECT cr.id
FROM [raw_data].[shortage_reports] AS sr
INNER JOIN [clean_data].[shortage_reports] AS cr
    ON CAST(sr.id AS INT) = cr.id

-- Compare the converted raw dates against the clean dates
-- EXCEPT accounts for differences in values and NULLs
WHERE EXISTS (
    SELECT
        CAST(NULLIF(TRIM(sr.anticipated_start_date), '') AS DATE),
        CAST(NULLIF(TRIM(sr.estimated_end_date), '') AS DATE),
        CAST(NULLIF(TRIM(sr.actual_start_date), '') AS DATE),
        CAST(NULLIF(TRIM(sr.actual_end_date), '') AS DATE),
        CAST(NULLIF(TRIM(sr.discontinuation_date), '') AS DATE),
        CAST(NULLIF(TRIM(sr.anticipated_discontinuation_date), '') AS DATE)
    EXCEPT
    SELECT
        cr.anticipated_start_date,
        cr.estimated_end_date,
        cr.actual_start_date,
        cr.actual_end_date,
        cr.discontinuation_date,
        cr.anticipated_discontinuation_date
);

-- Verify that the three known anomalous dates remain NULL
SELECT
    id,
    anticipated_start_date,
    estimated_end_date,

    -- Return TRUE if the affected date remains NULL
    CASE
        WHEN id = 5865 AND anticipated_start_date IS NULL
            THEN 'TRUE'
        WHEN id = 108101 AND estimated_end_date IS NULL
            THEN 'TRUE'
        WHEN id = 121203 AND anticipated_start_date IS NULL
            THEN 'TRUE'
        ELSE 'FALSE'
    END AS validation_result

FROM [clean_data].[shortage_reports]
WHERE id IN (5865, 108101, 121203);

-- Check for discrepancies following decimal data type conversions
SELECT
    cr.drug_drug_ingredients_id,
    sr.drug_drug_ingredients_strength AS raw_strength,
    cr.drug_drug_ingredients_strength AS clean_strength,
    sr.drug_drug_ingredients_dosage_value AS raw_dosage,
    cr.drug_drug_ingredients_dosage_value AS clean_dosage
FROM [raw_data].[drug_ingredients] AS sr
INNER JOIN [clean_data].[drug_ingredients] AS cr
    ON CAST(NULLIF(TRIM(sr.drug_drug_ingredients_id), '') AS INT)
        = cr.drug_drug_ingredients_id

-- Compare values using higher decimal precision to detect rounding
-- EXCEPT also identifies unexpected NULL differences
WHERE EXISTS (
    SELECT
        CAST(NULLIF(TRIM(sr.drug_drug_ingredients_strength), '') AS DECIMAL(38,18)),
        CAST(NULLIF(TRIM(sr.drug_drug_ingredients_dosage_value), '') AS DECIMAL(38,18))
    EXCEPT
    SELECT
        CAST(cr.drug_drug_ingredients_strength AS DECIMAL(38,18)),
        CAST(cr.drug_drug_ingredients_dosage_value AS DECIMAL(38,18))
);

-- Verify decimal values for records with NULL association IDs
SELECT
    CAST(drug_id AS INT),
    CAST(NULLIF(TRIM(drug_drug_ingredients_strength), '') AS DECIMAL(38,18)),
    CAST(NULLIF(TRIM(drug_drug_ingredients_dosage_value), '') AS DECIMAL(38,18))
FROM [raw_data].[drug_ingredients]
WHERE NULLIF(TRIM(drug_drug_ingredients_id), '') IS NULL

EXCEPT

SELECT
    drug_id,
    CAST(drug_drug_ingredients_strength AS DECIMAL(38,18)),
    CAST(drug_drug_ingredients_dosage_value AS DECIMAL(38,18))
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NULL;

-- Reverse the comparison to identify unexpected values in the clean table
SELECT
    drug_id,
    CAST(drug_drug_ingredients_strength AS DECIMAL(38,18)),
    CAST(drug_drug_ingredients_dosage_value AS DECIMAL(38,18))
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NULL

EXCEPT

SELECT
    CAST(drug_id AS INT),
    CAST(NULLIF(TRIM(drug_drug_ingredients_strength), '') AS DECIMAL(38,18)),
    CAST(NULLIF(TRIM(drug_drug_ingredients_dosage_value), '') AS DECIMAL(38,18))
FROM [raw_data].[drug_ingredients]
WHERE NULLIF(TRIM(drug_drug_ingredients_id), '') IS NULL;

-- Check for discrepancies in text values transferred from raw to clean
SELECT cr.id
FROM [raw_data].[shortage_reports] AS sr
INNER JOIN [clean_data].[shortage_reports] AS cr
    ON CAST(sr.id AS INT) = cr.id

-- Convert text values to binary for an exact character comparison
-- EXCEPT identifies differences, including unexpected NULL values
WHERE EXISTS (
    SELECT
        CAST(sr.[drug.current_status] AS VARBINARY(MAX)),
        CAST(sr.[drug.company.name] AS VARBINARY(MAX)),
        CAST(sr.[drug.brand_name] AS VARBINARY(MAX)),
        CAST(sr.[drug.descriptor] AS VARBINARY(MAX)),
        CAST(sr.[type.label] AS VARBINARY(MAX)),
        CAST(sr.company_name AS VARBINARY(MAX)),
        CAST(sr.atc_number AS VARBINARY(MAX)),
        CAST(sr.atc_description AS VARBINARY(MAX)),
        CAST(sr.[shortage_reason.en_reason] AS VARBINARY(MAX)),
        CAST(sr.en_supply_disruption_mitigation AS VARBINARY(MAX)),
        CAST(sr.en_discontinuation_comments AS VARBINARY(MAX)),
        CAST(sr.[discontinuance_reason.en_reason] AS VARBINARY(MAX)),
        CAST(sr.status AS VARBINARY(MAX)),
        CAST(sr.en_comments AS VARBINARY(MAX)),
        CAST(sr.hc_en_comments AS VARBINARY(MAX)),
        CAST(sr.en_drug_brand_name AS VARBINARY(MAX)),
        CAST(sr.en_drug_common_name AS VARBINARY(MAX)),
        CAST(sr.en_ingredients AS VARBINARY(MAX)),
        CAST(sr.drug_strength AS VARBINARY(MAX)),
        CAST(sr.drug_dosage_form AS VARBINARY(MAX)),
        CAST(sr.drug_route AS VARBINARY(MAX)),
        CAST(sr.drug_package_quantity AS VARBINARY(MAX))
    EXCEPT
    SELECT
        CAST(cr.[drug.current_status] AS VARBINARY(MAX)),
        CAST(cr.[drug.company.name] AS VARBINARY(MAX)),
        CAST(cr.[drug.brand_name] AS VARBINARY(MAX)),
        CAST(cr.[drug.descriptor] AS VARBINARY(MAX)),
        CAST(cr.[type.label] AS VARBINARY(MAX)),
        CAST(cr.company_name AS VARBINARY(MAX)),

        -- Convert VARCHAR to NVARCHAR before the binary comparison
        -- Both values must use the same character encoding
        CAST(CAST(cr.atc_number AS NVARCHAR(MAX)) AS VARBINARY(MAX)),

        CAST(cr.atc_description AS VARBINARY(MAX)),
        CAST(cr.[shortage_reason.en_reason] AS VARBINARY(MAX)),
        CAST(cr.en_supply_disruption_mitigation AS VARBINARY(MAX)),
        CAST(cr.en_discontinuation_comments AS VARBINARY(MAX)),
        CAST(cr.[discontinuance_reason.en_reason] AS VARBINARY(MAX)),
        CAST(cr.status AS VARBINARY(MAX)),
        CAST(cr.en_comments AS VARBINARY(MAX)),
        CAST(cr.hc_en_comments AS VARBINARY(MAX)),
        CAST(cr.en_drug_brand_name AS VARBINARY(MAX)),
        CAST(cr.en_drug_common_name AS VARBINARY(MAX)),
        CAST(cr.en_ingredients AS VARBINARY(MAX)),
        CAST(cr.drug_strength AS VARBINARY(MAX)),
        CAST(cr.drug_dosage_form AS VARBINARY(MAX)),
        CAST(cr.drug_route AS VARBINARY(MAX)),
        CAST(cr.drug_package_quantity AS VARBINARY(MAX))
);

-- Check for text discrepancies in records with populated association IDs
SELECT cr.drug_drug_ingredients_id
FROM [raw_data].[drug_ingredients] AS sr
INNER JOIN [clean_data].[drug_ingredients] AS cr
    ON CAST(NULLIF(TRIM(sr.drug_drug_ingredients_id), '') AS INT)
        = cr.drug_drug_ingredients_id

-- Convert both sets of text values to the same character encoding
-- Use binary comparisons to identify exact character differences
WHERE EXISTS (
    SELECT
        CAST(CAST(sr.drug_drug_ingredients_ingredient_en_name AS NVARCHAR(MAX)) AS VARBINARY(MAX)),
        CAST(CAST(sr.drug_drug_ingredients_strength_unit AS NVARCHAR(MAX)) AS VARBINARY(MAX)),
        CAST(CAST(sr.drug_drug_ingredients_dosage_unit AS NVARCHAR(MAX)) AS VARBINARY(MAX))
    EXCEPT
    SELECT
        CAST(cr.drug_drug_ingredients_ingredient_en_name AS VARBINARY(MAX)),
        CAST(cr.drug_drug_ingredients_strength_unit AS VARBINARY(MAX)),
        CAST(cr.drug_drug_ingredients_dosage_unit AS VARBINARY(MAX))
);

-- Check text preservation for records with NULL association IDs
SELECT
    CAST(drug_id AS INT),
    CAST(CAST(drug_drug_ingredients_ingredient_en_name AS NVARCHAR(MAX)) AS VARBINARY(MAX)),
    CAST(CAST(drug_drug_ingredients_strength_unit AS NVARCHAR(MAX)) AS VARBINARY(MAX)),
    CAST(CAST(drug_drug_ingredients_dosage_unit AS NVARCHAR(MAX)) AS VARBINARY(MAX))
FROM [raw_data].[drug_ingredients]
WHERE NULLIF(TRIM(drug_drug_ingredients_id), '') IS NULL

EXCEPT

SELECT
    drug_id,
    CAST(drug_drug_ingredients_ingredient_en_name AS VARBINARY(MAX)),
    CAST(drug_drug_ingredients_strength_unit AS VARBINARY(MAX)),
    CAST(drug_drug_ingredients_dosage_unit AS VARBINARY(MAX))
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NULL;

-- Reverse the comparison to identify unexpected text values in the clean table
SELECT
    drug_id,
    CAST(drug_drug_ingredients_ingredient_en_name AS VARBINARY(MAX)),
    CAST(drug_drug_ingredients_strength_unit AS VARBINARY(MAX)),
    CAST(drug_drug_ingredients_dosage_unit AS VARBINARY(MAX))
FROM [clean_data].[drug_ingredients]
WHERE drug_drug_ingredients_id IS NULL

EXCEPT

SELECT
    CAST(drug_id AS INT),
    CAST(CAST(drug_drug_ingredients_ingredient_en_name AS NVARCHAR(MAX)) AS VARBINARY(MAX)),
    CAST(CAST(drug_drug_ingredients_strength_unit AS NVARCHAR(MAX)) AS VARBINARY(MAX)),
    CAST(CAST(drug_drug_ingredients_dosage_unit AS NVARCHAR(MAX)) AS VARBINARY(MAX))
FROM [raw_data].[drug_ingredients]
WHERE NULLIF(TRIM(drug_drug_ingredients_id), '') IS NULL;

-- Verify exact preservation of DIN and AI group numbers from the original JSON
SELECT
    cr.id,
    ov.din AS original_din,
    cr.din AS clean_din,
    ov.[drug.ai_group_no] AS original_ai_group_no,
    cr.[drug.ai_group_no] AS clean_ai_group_no
FROM [clean_data].[shortage_reports] AS cr
INNER JOIN #ValidationOriginalValues AS ov
    ON cr.id = ov.id

-- Account for empty DIN values intentionally converted to NULL
-- Compare both columns using consistent character encoding
WHERE EXISTS (
    SELECT
        CAST(NULLIF(ov.din, '') AS VARBINARY(MAX)),
        CAST(ov.[drug.ai_group_no] AS VARBINARY(MAX))
    EXCEPT
    SELECT
        CAST(CAST(cr.din AS NVARCHAR(MAX)) AS VARBINARY(MAX)),
        CAST(CAST(cr.[drug.ai_group_no] AS NVARCHAR(MAX)) AS VARBINARY(MAX))
);

-- Verify the number of distinct drug IDs in the clean shortage reports table
SELECT COUNT(DISTINCT [drug.id]) AS unique_drug_ids
FROM [clean_data].[shortage_reports];

-- Verify the number of distinct drug IDs in the clean drug ingredients table
SELECT COUNT(DISTINCT drug_id) AS unique_drug_ids
FROM [clean_data].[drug_ingredients];

-- Check for drug IDs in shortage reports without matching ingredient records
SELECT DISTINCT sr.[drug.id]
FROM [clean_data].[shortage_reports] AS sr
LEFT JOIN [clean_data].[drug_ingredients] AS di
    ON sr.[drug.id] = di.drug_id
WHERE di.drug_id IS NULL;

-- Check for drug IDs in drug ingredients without matching shortage reports
SELECT DISTINCT di.drug_id
FROM [clean_data].[drug_ingredients] AS di
LEFT JOIN [clean_data].[shortage_reports] AS sr
    ON di.drug_id = sr.[drug.id]
WHERE sr.[drug.id] IS NULL;

-- Verify the total number of records after joining both clean tables
SELECT COUNT(*) AS total_joined_records
FROM [clean_data].[shortage_reports] AS sr
LEFT JOIN [clean_data].[drug_ingredients] AS di
    ON sr.[drug.id] = di.drug_id;

-- Verify that all unique shortage report IDs are preserved after the join
SELECT COUNT(DISTINCT sr.id) AS unique_report_ids
FROM [clean_data].[shortage_reports] AS sr
LEFT JOIN [clean_data].[drug_ingredients] AS di
    ON sr.[drug.id] = di.drug_id;

/*
Validation Summary:

- All 30,203 shortage reports and 11,217 ingredient records preserved.
- All 55 retained columns match the schema established in File 08.
- No unexpected duplicate or missing identifiers detected.
- All four restored JSON columns successfully validated.
- No unintended discrepancies detected in data type conversions.
- No text truncation or decimal rounding discrepancies detected.
- Three known anomalous dates remain NULL as intended.
- All 13 missing ingredient associations preserved.
- Both tables contain 9,211 distinct matching drug IDs.
- Joining both tables produces 36,019 records while preserving
  all 30,203 unique report IDs.

Conclusion:
The clean tables have passed the planned validation checks
and are ready for analytical dataset preparation in File 10.
*/