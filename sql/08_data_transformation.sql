-- restore original values from JSON: drug_ai_group_no, created_date, din, updated_date
-- apply date types determined frm 06
-- apply cleaning decisions established in 07, including retaining the three anomalous dates as NULL
-- create and populate permanent clean tables: shortage report and drug ingredients

USE MedicationShortagesCanada
GO


-- Retrieve the original JSON file
DECLARE @SourceJson NVARCHAR(MAX);

SELECT @SourceJson = BulkColumn
FROM OPENROWSET(
    BULK 'C:\SQLData\shortage_reports_progress.json',
    SINGLE_CLOB,
    CODEPAGE = '65001'
) AS source_file;

SELECT ISJSON(@SourceJson) AS valid_json;
-- stop execution if the JSON is invalid
IF ISNULL(ISJSON(@SourceJson), 0) <> 1
    THROW 51000, 'Invalid or missing source JSON.', 1;
-- if the table original values exisit, than delete a table
DROP TABLE IF EXISTS #OriginalValues;
--select all columns after returning the file and insert the records into the temporary table #original values
SELECT *
INTO #OriginalValues
FROM OPENJSON(@SourceJson)
-- column name, data tpe, JSON path
WITH (
    id INT '$.id',
    [drug.ai_group_no] NVARCHAR(MAX) '$.drug.ai_group_no',
    din NVARCHAR(MAX) '$.din',
    created_date NVARCHAR(MAX) '$.created_date',
    updated_date NVARCHAR(MAX) '$.updated_date'
);

-- check that the extraction worked, should be 30,203 reports
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT id) AS unique_report_ids
FROM #OriginalValues;

-- Check for unmatched report IDs
SELECT COUNT(*) AS unmatched_records
FROM raw_data.shortage_reports AS sr
LEFT JOIN #OriginalValues AS ov
--originalvalue ID is already an integer. Raw data table is currently nvarchar (max)
    ON CAST(sr.id AS INT) = ov.id
-- every report in the raw table should have a corresponding record after the join. NULL will check if that is not the case. I want -=0 returns
WHERE ov.id IS NULL;

-- safeguard to stop execution if the original record or matching IDs are incorrect
IF (SELECT COUNT(*) FROM #OriginalValues) <> 30203
    OR (SELECT COUNT(DISTINCT id) FROM #OriginalValues) <> 30203
    OR EXISTS (
        SELECT 1
        FROM [raw_data].[shortage_reports] AS sr
        LEFT JOIN #OriginalValues AS ov
            ON CAST(sr.id AS INT) = ov.id
        WHERE ov.id IS NULL
    )
    THROW 51001, 'Original report validation failed.', 1;
-- Create the empty clean shortage reports table, same concpt as file 02
IF OBJECT_ID('clean_data.shortage_reports', 'U') IS NULL
BEGIN
CREATE TABLE [clean_data].[shortage_reports] (
    -- ID: int must be in integer, not null - every report must have an ID, PRIMARY KEy - every report ID msut be unique
    id INT NOT NULL PRIMARY KEY,
    [drug.current_status] NVARCHAR(50),
    [drug.id] INT,
    [drug.company.id] INT,
    [drug.company.name] NVARCHAR(100),
    [drug.brand_name] NVARCHAR(150),
    [drug.descriptor] NVARCHAR(255),
    [drug.pediatric_flag] BIT,
    [drug.number_of_ais] INT,
    [drug.ai_group_no] VARCHAR(10),
    created_date DATETIMEOFFSET(0),
    [type.label] NVARCHAR(50),
    din VARCHAR(8),     
    company_name NVARCHAR(100),
    atc_number VARCHAR(10),
    atc_description NVARCHAR(255),
    anticipated_start_date DATE,
    estimated_end_date DATE,
    actual_start_date DATE,
    actual_end_date DATE,
    discontinuation_date DATE,
    anticipated_discontinuation_date DATE,
    decision_reversal BIT,
    [shortage_reason.en_reason] NVARCHAR(100),
    en_supply_disruption_mitigation NVARCHAR(1000),
    en_discontinuation_comments NVARCHAR(MAX),
    [discontinuance_reason.en_reason] NVARCHAR(50),
    updated_date DATETIMEOFFSET(0),
    status NVARCHAR(50),
    en_comments NVARCHAR(MAX),
    hc_en_comments NVARCHAR(500),
    en_drug_brand_name NVARCHAR(150),
    en_drug_common_name NVARCHAR(255),
    en_ingredients NVARCHAR(MAX),
    drug_strength NVARCHAR(500),
    drug_dosage_form NVARCHAR(100),
    drug_route NVARCHAR(255),
    drug_package_quantity NVARCHAR(255),
    resolved BIT,
    avoided BIT,
    advance BIT,
    late_submission BIT,
    shortage_duplicated BIT,
    discontinuance_duplicated BIT,
    discontinuation_duplication BIT,
    shortage_duplication BIT,
    tier_3 BIT
)
END;
--verify column count
SELECT COUNT(*) AS total_columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'clean_data'
    AND TABLE_NAME = 'shortage_reports';

-- destination
IF NOT EXISTS (
    SELECT 1 FROM [clean_data].[shortage_reports]
)
BEGIN
INSERT INTO [clean_data].[shortage_reports] (
    id,
    [drug.current_status],
    [drug.id],
    [drug.company.id],
    [drug.company.name],
    [drug.brand_name],
    [drug.descriptor],
    [drug.pediatric_flag],
    [drug.number_of_ais],
    [drug.ai_group_no],
    created_date,
    [type.label],
    din,
    company_name,
    atc_number,
    atc_description,
    anticipated_start_date,
    estimated_end_date,
    actual_start_date,
    actual_end_date,
    discontinuation_date,
    anticipated_discontinuation_date,
    decision_reversal,
    [shortage_reason.en_reason],
    en_supply_disruption_mitigation,
    en_discontinuation_comments,
    [discontinuance_reason.en_reason],
    updated_date,
    status,
    en_comments,
    hc_en_comments,
    en_drug_brand_name,
    en_drug_common_name,
    en_ingredients,
    drug_strength,
    drug_dosage_form,
    drug_route,
    drug_package_quantity,
    resolved,
    avoided,
    advance,
    late_submission,
    shortage_duplicated,
    discontinuance_duplicated,
    discontinuation_duplication,
    shortage_duplication,
    tier_3
)
-- the values going into the destination
-- sr for tranfering the exisiting raw value
-- ov for the original value from JSON temporary table created instead of the raw table to account for the error in conversions from 07
--TRIM to remove surroudning spaces, NULLIF will convert the empty strings to prevent unintended values to be created during data type conversion, so it'll stay as NULL
SELECT
    CAST(sr.id AS INT),
    sr.[drug.current_status],
    CAST(NULLIF(TRIM(sr.[drug.id]), '') AS INT),
    CAST(NULLIF(TRIM(sr.[drug.company.id]), '') AS INT),
    sr.[drug.company.name],
    sr.[drug.brand_name],
    sr.[drug.descriptor],
    CAST(NULLIF(TRIM(sr.[drug.pediatric_flag]), '') AS BIT),
    CAST(NULLIF(TRIM(sr.[drug.number_of_ais]), '') AS INT),
    ov.[drug.ai_group_no],
    CAST(NULLIF(TRIM(ov.created_date), '') AS DATETIMEOFFSET(0)),
    sr.[type.label],
    NULLIF(ov.din, ''),
    sr.company_name,
    sr.atc_number,
    sr.atc_description,
    CAST(NULLIF(TRIM(sr.anticipated_start_date), '') AS DATE),
    CAST(NULLIF(TRIM(sr.estimated_end_date), '') AS DATE),
    CAST(NULLIF(TRIM(sr.actual_start_date), '') AS DATE),
    CAST(NULLIF(TRIM(sr.actual_end_date), '') AS DATE),
    CAST(NULLIF(TRIM(sr.discontinuation_date), '') AS DATE),
    CAST(NULLIF(TRIM(sr.anticipated_discontinuation_date), '') AS DATE),
    CAST(NULLIF(TRIM(sr.decision_reversal), '') AS BIT),
    sr.[shortage_reason.en_reason],
    sr.en_supply_disruption_mitigation,
    sr.en_discontinuation_comments,
    sr.[discontinuance_reason.en_reason],
    CAST(NULLIF(TRIM(ov.updated_date), '') AS DATETIMEOFFSET(0)),
    sr.status,
    sr.en_comments,
    sr.hc_en_comments,
    sr.en_drug_brand_name,
    sr.en_drug_common_name,
    sr.en_ingredients,
    sr.drug_strength,
    sr.drug_dosage_form,
    sr.drug_route,
    sr.drug_package_quantity,
    CAST(NULLIF(TRIM(sr.resolved), '') AS BIT),
    CAST(NULLIF(TRIM(sr.avoided), '') AS BIT),
    CAST(NULLIF(TRIM(sr.advance), '') AS BIT),
    CAST(NULLIF(TRIM(sr.late_submission), '') AS BIT),
    CAST(NULLIF(TRIM(sr.shortage_duplicated), '') AS BIT),
    CAST(NULLIF(TRIM(sr.discontinuance_duplicated), '') AS BIT),
    CAST(NULLIF(TRIM(sr.discontinuation_duplication), '') AS BIT),
    CAST(NULLIF(TRIM(sr.shortage_duplication), '') AS BIT),
    CAST(NULLIF(TRIM(sr.tier_3), '') AS BIT)

FROM [raw_data].[shortage_reports] AS sr
INNER JOIN #OriginalValues AS ov
    ON CAST(sr.id AS INT) = ov.id;
END;

--verify the number of inserted records
-- Verify the number of inserted records
SELECT COUNT(*) AS total_records
FROM [clean_data].[shortage_reports];

-- Same process but for the clean ingredients table
-- Create the clean drug ingredients table
IF OBJECT_ID('clean_data.drug_ingredients', 'U') IS NULL
BEGIN
CREATE TABLE [clean_data].[drug_ingredients] (
    drug_id INT NOT NULL,
    drug_drug_ingredients_id INT,
    drug_drug_ingredients_ingredient_id INT,
    drug_drug_ingredients_ingredient_en_name NVARCHAR(150),
    drug_drug_ingredients_strength DECIMAL(18,6),
    drug_drug_ingredients_strength_unit NVARCHAR(25),
    drug_drug_ingredients_dosage_value DECIMAL(18,6),
    drug_drug_ingredients_dosage_unit NVARCHAR(25)
)
END;
--verify
SELECT COUNT(*) AS total_columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'clean_data'
    AND TABLE_NAME = 'drug_ingredients';

-- Populate the clean drug ingredients table
IF NOT EXISTS (
    SELECT 1 FROM [clean_data].[drug_ingredients]
)
BEGIN

    INSERT INTO [clean_data].[drug_ingredients] (
        drug_id,
        drug_drug_ingredients_id,
        drug_drug_ingredients_ingredient_id,
        drug_drug_ingredients_ingredient_en_name,
        drug_drug_ingredients_strength,
        drug_drug_ingredients_strength_unit,
        drug_drug_ingredients_dosage_value,
        drug_drug_ingredients_dosage_unit
    )
    SELECT
        CAST(drug_id AS INT),
        CAST(NULLIF(TRIM(drug_drug_ingredients_id), '') AS INT),
        CAST(NULLIF(TRIM(drug_drug_ingredients_ingredient_id), '') AS INT),
        drug_drug_ingredients_ingredient_en_name,
        CAST(NULLIF(TRIM(drug_drug_ingredients_strength), '') AS DECIMAL(18,6)),
        drug_drug_ingredients_strength_unit,
        CAST(NULLIF(TRIM(drug_drug_ingredients_dosage_value), '') AS DECIMAL(18,6)),
        drug_drug_ingredients_dosage_unit
    FROM [raw_data].[drug_ingredients];

END;
--verify, accounted for
SELECT COUNT(*) AS total_records
FROM [clean_data].[drug_ingredients];
