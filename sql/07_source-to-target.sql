/*
Purpose:
Compare the original JSON data against the imported SQL tables
to identify any information lost or modified during data preparation.

Findings:
- Record counts and unique identifiers passed validation.
- Leading zeros were lost in DINs and AI group numbers.
- UTC offsets were removed from timestamps.
- Calendar dates were preserved.
- Three anomalous dates were converted to NULL.
- Other differences were primarily capitalization, whitespace,
  and empty strings converted to NULL.

Next Steps:
Restore the original DINs (column 37), AI group numbers(Column 33), and timestamps (column 34 and column 61).
Retain acceptable formatting changes and anomalous dates as NULL.
Proceed with data type conversions and populate the clean_data
tables in File 08.
*/




-- Source-to-target reconciliation: original JSON versus the imported raw tables.
-- This script is read-only against raw_data; all working data is held in temp tables.


USE MedicationShortagesCanada;
GO

SET NOCOUNT ON;

/* 1. Configuration and prerequisites */
DECLARE @SourcePath nvarchar(4000) =
    N'C:\SQLData\shortage_reports_progress.json';
DECLARE @ExpectedReports int = 30203;
DECLARE @ExpectedIngredients int = 11217;
DECLARE @CompatibilityLevel int;
DECLARE @BulkSql nvarchar(max);
DECLARE @BulkLoadErrorMessage nvarchar(2048);
DECLARE @SourceJson nvarchar(max);
DECLARE @CanCompare bit = 1;

SELECT @CompatibilityLevel = compatibility_level
FROM sys.databases
WHERE name = DB_NAME();

IF @CompatibilityLevel < 130
BEGIN
    ;THROW 51000, 'OPENJSON requires database compatibility level 130 or higher.', 1;
END;

IF OBJECT_ID(N'raw_data.shortage_reports', N'U') IS NULL
   OR OBJECT_ID(N'raw_data.drug_ingredients', N'U') IS NULL
BEGIN
    ;THROW 51001, 'Both expected raw_data tables must exist before reconciliation.', 1;
END;

IF OBJECT_ID('tempdb..#JsonDocument') IS NOT NULL DROP TABLE #JsonDocument;
IF OBJECT_ID('tempdb..#SourceReports') IS NOT NULL DROP TABLE #SourceReports;
IF OBJECT_ID('tempdb..#SourceDrugCoverage') IS NOT NULL DROP TABLE #SourceDrugCoverage;
IF OBJECT_ID('tempdb..#SourceIngredientRows') IS NOT NULL DROP TABLE #SourceIngredientRows;
IF OBJECT_ID('tempdb..#SourceIngredients') IS NOT NULL DROP TABLE #SourceIngredients;
IF OBJECT_ID('tempdb..#ImportedIngredients') IS NOT NULL DROP TABLE #ImportedIngredients;
IF OBJECT_ID('tempdb..#RecordCounts') IS NOT NULL DROP TABLE #RecordCounts;
IF OBJECT_ID('tempdb..#KeyIssues') IS NOT NULL DROP TABLE #KeyIssues;
IF OBJECT_ID('tempdb..#Differences') IS NOT NULL DROP TABLE #Differences;

/* 2. Read the original UTF-8 JSON file from the SQL Server host */
CREATE TABLE #JsonDocument (JsonText nvarchar(max) NOT NULL);

-- OPENROWSET reads on the SQL Server host; its service account must have file read access.
-- Use a UNC path if SQL Server is remote. OPENROWSET requires a path literal,
-- so insert the safely quoted path with dynamic SQL.
SET @BulkSql =
    N'INSERT INTO #JsonDocument (JsonText)
      SELECT CONVERT(nvarchar(max), BulkColumn)
      FROM OPENROWSET(BULK '''
    + REPLACE(@SourcePath, N'''', N'''''')
    + N''', SINGLE_CLOB, CODEPAGE = ''65001'') AS source_file;';

BEGIN TRY
    EXEC sys.sp_executesql @BulkSql;
END TRY
BEGIN CATCH
    SET @BulkLoadErrorMessage = LEFT
    (
        CONCAT
        (
            N'OPENROWSET could not read the source file on the SQL Server host: ',
            @SourcePath,
            N'. Verify that the path exists on that host and that the SQL Server service account has read permission. Original error: ',
            ERROR_MESSAGE()
        ),
        2048
    );
    ;THROW 51003, @BulkLoadErrorMessage, 1;
END CATCH;

SELECT @SourceJson = JsonText
FROM #JsonDocument;

IF @SourceJson IS NULL OR ISJSON(@SourceJson) <> 1
BEGIN
    ;THROW 51002, 'The source file is empty or is not valid JSON.', 1;
END;

/* 3. Extract the 47 retained shortage-report columns as text */
CREATE TABLE #SourceReports
(
    [id] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.current_status] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.id] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.company.id] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.company.name] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.brand_name] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.descriptor] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.pediatric_flag] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.number_of_ais] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug.ai_group_no] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [created_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [type.label] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [din] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [company_name] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [atc_number] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [atc_description] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [anticipated_start_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [estimated_end_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [actual_start_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [actual_end_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [discontinuation_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [anticipated_discontinuation_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [decision_reversal] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [shortage_reason.en_reason] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [en_supply_disruption_mitigation] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [en_discontinuation_comments] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [discontinuance_reason.en_reason] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [updated_date] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [status] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [en_comments] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [hc_en_comments] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [en_drug_brand_name] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [en_drug_common_name] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [en_ingredients] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug_strength] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug_dosage_form] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug_route] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [drug_package_quantity] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [resolved] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [avoided] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [advance] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [late_submission] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [shortage_duplicated] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [discontinuance_duplicated] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [discontinuation_duplication] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [shortage_duplication] nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    [tier_3] nvarchar(max) COLLATE DATABASE_DEFAULT NULL
);

-- OPENJSON WITH returns scalar values as NVARCHAR(MAX); no date or numeric casts are applied.
INSERT INTO #SourceReports
SELECT
    p.[id],
    p.[drug.current_status],
    p.[drug.id],
    p.[drug.company.id],
    p.[drug.company.name],
    p.[drug.brand_name],
    p.[drug.descriptor],
    p.[drug.pediatric_flag],
    p.[drug.number_of_ais],
    p.[drug.ai_group_no],
    p.[created_date],
    p.[type.label],
    p.[din],
    p.[company_name],
    p.[atc_number],
    p.[atc_description],
    p.[anticipated_start_date],
    p.[estimated_end_date],
    p.[actual_start_date],
    p.[actual_end_date],
    p.[discontinuation_date],
    p.[anticipated_discontinuation_date],
    p.[decision_reversal],
    p.[shortage_reason.en_reason],
    p.[en_supply_disruption_mitigation],
    p.[en_discontinuation_comments],
    p.[discontinuance_reason.en_reason],
    p.[updated_date],
    p.[status],
    p.[en_comments],
    p.[hc_en_comments],
    p.[en_drug_brand_name],
    p.[en_drug_common_name],
    p.[en_ingredients],
    p.[drug_strength],
    p.[drug_dosage_form],
    p.[drug_route],
    p.[drug_package_quantity],
    p.[resolved],
    p.[avoided],
    p.[advance],
    p.[late_submission],
    p.[shortage_duplicated],
    p.[discontinuance_duplicated],
    p.[discontinuation_duplication],
    p.[shortage_duplication],
    p.[tier_3]
FROM OPENJSON(@SourceJson) AS report
CROSS APPLY OPENJSON(report.value)
WITH
(
    [id] nvarchar(max) '$.id',
    [drug.current_status] nvarchar(max) '$.drug.current_status',
    [drug.id] nvarchar(max) '$.drug.id',
    [drug.company.id] nvarchar(max) '$.drug.company.id',
    [drug.company.name] nvarchar(max) '$.drug.company.name',
    [drug.brand_name] nvarchar(max) '$.drug.brand_name',
    [drug.descriptor] nvarchar(max) '$.drug.descriptor',
    [drug.pediatric_flag] nvarchar(max) '$.drug.pediatric_flag',
    [drug.number_of_ais] nvarchar(max) '$.drug.number_of_ais',
    [drug.ai_group_no] nvarchar(max) '$.drug.ai_group_no',
    [created_date] nvarchar(max) '$.created_date',
    [type.label] nvarchar(max) '$.type.label',
    [din] nvarchar(max) '$.din',
    [company_name] nvarchar(max) '$.company_name',
    [atc_number] nvarchar(max) '$.atc_number',
    [atc_description] nvarchar(max) '$.atc_description',
    [anticipated_start_date] nvarchar(max) '$.anticipated_start_date',
    [estimated_end_date] nvarchar(max) '$.estimated_end_date',
    [actual_start_date] nvarchar(max) '$.actual_start_date',
    [actual_end_date] nvarchar(max) '$.actual_end_date',
    [discontinuation_date] nvarchar(max) '$.discontinuation_date',
    [anticipated_discontinuation_date] nvarchar(max) '$.anticipated_discontinuation_date',
    [decision_reversal] nvarchar(max) '$.decision_reversal',
    [shortage_reason.en_reason] nvarchar(max) '$.shortage_reason.en_reason',
    [en_supply_disruption_mitigation] nvarchar(max) '$.en_supply_disruption_mitigation',
    [en_discontinuation_comments] nvarchar(max) '$.en_discontinuation_comments',
    [discontinuance_reason.en_reason] nvarchar(max) '$.discontinuance_reason.en_reason',
    [updated_date] nvarchar(max) '$.updated_date',
    [status] nvarchar(max) '$.status',
    [en_comments] nvarchar(max) '$.en_comments',
    [hc_en_comments] nvarchar(max) '$.hc_en_comments',
    [en_drug_brand_name] nvarchar(max) '$.en_drug_brand_name',
    [en_drug_common_name] nvarchar(max) '$.en_drug_common_name',
    [en_ingredients] nvarchar(max) '$.en_ingredients',
    [drug_strength] nvarchar(max) '$.drug_strength',
    [drug_dosage_form] nvarchar(max) '$.drug_dosage_form',
    [drug_route] nvarchar(max) '$.drug_route',
    [drug_package_quantity] nvarchar(max) '$.drug_package_quantity',
    [resolved] nvarchar(max) '$.resolved',
    [avoided] nvarchar(max) '$.avoided',
    [advance] nvarchar(max) '$.advance',
    [late_submission] nvarchar(max) '$.late_submission',
    [shortage_duplicated] nvarchar(max) '$.shortage_duplicated',
    [discontinuance_duplicated] nvarchar(max) '$.discontinuance_duplicated',
    [discontinuation_duplication] nvarchar(max) '$.discontinuation_duplication',
    [shortage_duplication] nvarchar(max) '$.shortage_duplication',
    [tier_3] nvarchar(max) '$.tier_3'
) AS p;

/* 4. Extract ingredient relationships and deduplicate repeats across shortage reports */
-- OUTER APPLY retains each report's drug even when its ingredient array is empty or NULL.
SELECT
    p.drug_id,
    MAX(CASE WHEN ingredient_row.[key] IS NULL THEN 0 ELSE 1 END) AS has_ingredient_record
INTO #SourceDrugCoverage
FROM OPENJSON(@SourceJson) AS report
CROSS APPLY OPENJSON(report.value)
WITH
(
    drug_id nvarchar(max) '$.drug.id',
    ingredient_array nvarchar(max) '$.drug.drug_ingredients' AS JSON
) AS p
OUTER APPLY OPENJSON(p.ingredient_array) AS ingredient_row
GROUP BY p.drug_id;

SELECT
    p.drug_id,
    i.[id] AS drug_drug_ingredients_id,
    i.ingredient_id AS drug_drug_ingredients_ingredient_id,
    i.ingredient_en_name AS drug_drug_ingredients_ingredient_en_name,
    i.strength AS drug_drug_ingredients_strength,
    i.strength_unit AS drug_drug_ingredients_strength_unit,
    i.dosage_value AS drug_drug_ingredients_dosage_value,
    i.dosage_unit AS drug_drug_ingredients_dosage_unit
INTO #SourceIngredientRows
FROM OPENJSON(@SourceJson) AS report
CROSS APPLY OPENJSON(report.value)
WITH
(
    drug_id nvarchar(max) '$.drug.id',
    ingredient_array nvarchar(max) '$.drug.drug_ingredients' AS JSON
) AS p
OUTER APPLY OPENJSON(p.ingredient_array) AS ingredient_row
OUTER APPLY OPENJSON(ingredient_row.value)
WITH
(
    [id] nvarchar(max) '$.id',
    ingredient_id nvarchar(max) '$.ingredient.id',
    ingredient_en_name nvarchar(max) '$.ingredient.en_name',
    strength nvarchar(max) '$.strength',
    strength_unit nvarchar(max) '$.strength_unit',
    dosage_value nvarchar(max) '$.dosage_value',
    dosage_unit nvarchar(max) '$.dosage_unit'
) AS i
WHERE ingredient_row.[key] IS NOT NULL;

-- Binary collation plus each value's byte length keeps capitalization and trailing
-- spaces distinct while collapsing only exact repeats across shortage reports.
SELECT
    drug_id COLLATE DATABASE_DEFAULT AS drug_id,
    drug_drug_ingredients_id COLLATE DATABASE_DEFAULT AS drug_drug_ingredients_id,
    drug_drug_ingredients_ingredient_id COLLATE DATABASE_DEFAULT AS drug_drug_ingredients_ingredient_id,
    drug_drug_ingredients_ingredient_en_name COLLATE DATABASE_DEFAULT AS drug_drug_ingredients_ingredient_en_name,
    drug_drug_ingredients_strength COLLATE DATABASE_DEFAULT AS drug_drug_ingredients_strength,
    drug_drug_ingredients_strength_unit COLLATE DATABASE_DEFAULT AS drug_drug_ingredients_strength_unit,
    drug_drug_ingredients_dosage_value COLLATE DATABASE_DEFAULT AS drug_drug_ingredients_dosage_value,
    drug_drug_ingredients_dosage_unit COLLATE DATABASE_DEFAULT AS drug_drug_ingredients_dosage_unit
INTO #SourceIngredients
FROM
(
    SELECT DISTINCT
        drug_id COLLATE Latin1_General_100_BIN2 AS drug_id,
        DATALENGTH(drug_id) AS drug_id_length,
        drug_drug_ingredients_id COLLATE Latin1_General_100_BIN2 AS drug_drug_ingredients_id,
        DATALENGTH(drug_drug_ingredients_id) AS association_id_length,
        drug_drug_ingredients_ingredient_id COLLATE Latin1_General_100_BIN2 AS drug_drug_ingredients_ingredient_id,
        DATALENGTH(drug_drug_ingredients_ingredient_id) AS ingredient_id_length,
        drug_drug_ingredients_ingredient_en_name COLLATE Latin1_General_100_BIN2 AS drug_drug_ingredients_ingredient_en_name,
        DATALENGTH(drug_drug_ingredients_ingredient_en_name) AS ingredient_name_length,
        drug_drug_ingredients_strength COLLATE Latin1_General_100_BIN2 AS drug_drug_ingredients_strength,
        DATALENGTH(drug_drug_ingredients_strength) AS strength_length,
        drug_drug_ingredients_strength_unit COLLATE Latin1_General_100_BIN2 AS drug_drug_ingredients_strength_unit,
        DATALENGTH(drug_drug_ingredients_strength_unit) AS strength_unit_length,
        drug_drug_ingredients_dosage_value COLLATE Latin1_General_100_BIN2 AS drug_drug_ingredients_dosage_value,
        DATALENGTH(drug_drug_ingredients_dosage_value) AS dosage_value_length,
        drug_drug_ingredients_dosage_unit COLLATE Latin1_General_100_BIN2 AS drug_drug_ingredients_dosage_unit,
        DATALENGTH(drug_drug_ingredients_dosage_unit) AS dosage_unit_length
    FROM #SourceIngredientRows
) AS exact_rows;

INSERT INTO #SourceIngredients
(
    drug_id,
    drug_drug_ingredients_id,
    drug_drug_ingredients_ingredient_id,
    drug_drug_ingredients_ingredient_en_name,
    drug_drug_ingredients_strength,
    drug_drug_ingredients_strength_unit,
    drug_drug_ingredients_dosage_value,
    drug_drug_ingredients_dosage_unit
)
SELECT drug_id,
       NULL,
       NULL,
       NULL,
       NULL,
       NULL,
       NULL,
       NULL
FROM #SourceDrugCoverage
WHERE has_ingredient_record = 0;

-- Normalize imported SQL values to text in a temp table so mixed SQL data types
-- cannot coerce the original JSON strings during comparisons.
CREATE TABLE #ImportedIngredients
(
    drug_id nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    drug_drug_ingredients_id nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    drug_drug_ingredients_ingredient_id nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    drug_drug_ingredients_ingredient_en_name nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    drug_drug_ingredients_strength nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    drug_drug_ingredients_strength_unit nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    drug_drug_ingredients_dosage_value nvarchar(max) COLLATE DATABASE_DEFAULT NULL,
    drug_drug_ingredients_dosage_unit nvarchar(max) COLLATE DATABASE_DEFAULT NULL
);

INSERT INTO #ImportedIngredients
SELECT CONVERT(nvarchar(max), drug_id),
       CONVERT(nvarchar(max), drug_drug_ingredients_id),
       CONVERT(nvarchar(max), drug_drug_ingredients_ingredient_id),
       CONVERT(nvarchar(max), drug_drug_ingredients_ingredient_en_name),
       CONVERT(nvarchar(max), drug_drug_ingredients_strength),
       CONVERT(nvarchar(max), drug_drug_ingredients_strength_unit),
       CONVERT(nvarchar(max), drug_drug_ingredients_dosage_value),
       CONVERT(nvarchar(max), drug_drug_ingredients_dosage_unit)
FROM raw_data.drug_ingredients;

/* 5. Record counts and matching-key safeguards */
CREATE TABLE #RecordCounts
(
    table_name sysname NOT NULL,
    source_count bigint NOT NULL,
    imported_count bigint NOT NULL,
    expected_count bigint NOT NULL
);

INSERT INTO #RecordCounts (table_name, source_count, imported_count, expected_count)
SELECT N'raw_data.shortage_reports',
       (SELECT COUNT_BIG(*) FROM #SourceReports),
       (SELECT COUNT_BIG(*) FROM raw_data.shortage_reports),
       @ExpectedReports
UNION ALL
SELECT N'raw_data.drug_ingredients',
       (SELECT COUNT_BIG(*) FROM #SourceIngredients),
       (SELECT COUNT_BIG(*) FROM #ImportedIngredients),
       @ExpectedIngredients;

CREATE TABLE #KeyIssues
(
    table_name sysname NOT NULL,
    issue_type nvarchar(80) NOT NULL,
    matching_key nvarchar(max) NULL,
    affected_records bigint NOT NULL
);

INSERT INTO #KeyIssues
SELECT N'raw_data.shortage_reports', N'SourceNullReportId', N'<NULL>', COUNT_BIG(*)
FROM #SourceReports
WHERE [id] IS NULL
HAVING COUNT_BIG(*) > 0
UNION ALL
SELECT N'raw_data.shortage_reports', N'ImportedNullReportId', N'<NULL>', COUNT_BIG(*)
FROM raw_data.shortage_reports
WHERE [id] IS NULL
HAVING COUNT_BIG(*) > 0;

INSERT INTO #KeyIssues
SELECT N'raw_data.shortage_reports', N'DuplicateSourceReportId', [id], COUNT_BIG(*)
FROM #SourceReports
GROUP BY [id]
HAVING COUNT_BIG(*) > 1
UNION ALL
SELECT N'raw_data.shortage_reports', N'DuplicateImportedReportId', [id], COUNT_BIG(*)
FROM raw_data.shortage_reports
GROUP BY [id]
HAVING COUNT_BIG(*) > 1;

INSERT INTO #KeyIssues
SELECT N'raw_data.drug_ingredients', N'DuplicateSourceAssociationId',
       drug_drug_ingredients_id, COUNT_BIG(*)
FROM #SourceIngredients
WHERE drug_drug_ingredients_id IS NOT NULL
GROUP BY drug_drug_ingredients_id
HAVING COUNT_BIG(*) > 1
UNION ALL
SELECT N'raw_data.drug_ingredients', N'DuplicateImportedAssociationId',
       drug_drug_ingredients_id, COUNT_BIG(*)
FROM #ImportedIngredients
WHERE drug_drug_ingredients_id IS NOT NULL
GROUP BY drug_drug_ingredients_id
HAVING COUNT_BIG(*) > 1;

-- drug_id is the fallback key for NULL association IDs; both sides must have
-- a non-NULL, unique drug_id within those rows before comparison is allowed.
INSERT INTO #KeyIssues
SELECT N'raw_data.drug_ingredients', N'SourceNullAssociationMissingDrugId',
       N'<NULL>', COUNT_BIG(*)
FROM #SourceIngredients
WHERE drug_drug_ingredients_id IS NULL
  AND drug_id IS NULL
HAVING COUNT_BIG(*) > 0
UNION ALL
SELECT N'raw_data.drug_ingredients', N'ImportedNullAssociationMissingDrugId',
       N'<NULL>', COUNT_BIG(*)
FROM #ImportedIngredients
WHERE drug_drug_ingredients_id IS NULL
  AND drug_id IS NULL
HAVING COUNT_BIG(*) > 0;

INSERT INTO #KeyIssues
SELECT N'raw_data.drug_ingredients', N'DuplicateSourceNullAssociationDrugId',
       drug_id, COUNT_BIG(*)
FROM #SourceIngredients
WHERE drug_drug_ingredients_id IS NULL
  AND drug_id IS NOT NULL
GROUP BY drug_id
HAVING COUNT_BIG(*) > 1
UNION ALL
SELECT N'raw_data.drug_ingredients', N'DuplicateImportedNullAssociationDrugId',
       drug_id, COUNT_BIG(*)
FROM #ImportedIngredients
WHERE drug_drug_ingredients_id IS NULL
  AND drug_id IS NOT NULL
GROUP BY drug_id
HAVING COUNT_BIG(*) > 1;

IF EXISTS (SELECT 1 FROM #KeyIssues)
    SET @CanCompare = 0;

/* 6. Prepare consolidated cell-level differences */
CREATE TABLE #Differences
(
    table_name sysname NOT NULL,
    record_identifier nvarchar(max) NOT NULL,
    original_record_identifier nvarchar(max) NULL,
    imported_record_identifier nvarchar(max) NULL,
    column_name sysname NOT NULL,
    discrepancy_type nvarchar(80) NOT NULL,
    interpretation nvarchar(100) NOT NULL,
    original_json_value nvarchar(max) NULL,
    imported_sql_value nvarchar(max) NULL
);

IF @CanCompare = 1
BEGIN
    /* Unmatched report rows: expose all retained values, not just the key. */
    INSERT INTO #Differences
    SELECT N'raw_data.shortage_reports',
           s.[id], s.[id], NULL, v.column_name, N'MissingRecordInImported',
           N'Potential information loss', v.original_value, NULL
    FROM #SourceReports AS s
    LEFT JOIN raw_data.shortage_reports AS t
      ON CONVERT(varbinary(max), s.[id]) = CONVERT(varbinary(max), t.[id])
    CROSS APPLY (VALUES
        (N'id', s.[id]), (N'drug.current_status', s.[drug.current_status]),
        (N'drug.id', s.[drug.id]), (N'drug.company.id', s.[drug.company.id]),
        (N'drug.company.name', s.[drug.company.name]), (N'drug.brand_name', s.[drug.brand_name]),
        (N'drug.descriptor', s.[drug.descriptor]), (N'drug.pediatric_flag', s.[drug.pediatric_flag]),
        (N'drug.number_of_ais', s.[drug.number_of_ais]), (N'drug.ai_group_no', s.[drug.ai_group_no]),
        (N'created_date', s.[created_date]), (N'type.label', s.[type.label]),
        (N'din', s.[din]), (N'company_name', s.[company_name]),
        (N'atc_number', s.[atc_number]), (N'atc_description', s.[atc_description]),
        (N'anticipated_start_date', s.[anticipated_start_date]),
        (N'estimated_end_date', s.[estimated_end_date]), (N'actual_start_date', s.[actual_start_date]),
        (N'actual_end_date', s.[actual_end_date]), (N'discontinuation_date', s.[discontinuation_date]),
        (N'anticipated_discontinuation_date', s.[anticipated_discontinuation_date]),
        (N'decision_reversal', s.[decision_reversal]), (N'shortage_reason.en_reason', s.[shortage_reason.en_reason]),
        (N'en_supply_disruption_mitigation', s.[en_supply_disruption_mitigation]),
        (N'en_discontinuation_comments', s.[en_discontinuation_comments]),
        (N'discontinuance_reason.en_reason', s.[discontinuance_reason.en_reason]),
        (N'updated_date', s.[updated_date]), (N'status', s.[status]),
        (N'en_comments', s.[en_comments]), (N'hc_en_comments', s.[hc_en_comments]),
        (N'en_drug_brand_name', s.[en_drug_brand_name]), (N'en_drug_common_name', s.[en_drug_common_name]),
        (N'en_ingredients', s.[en_ingredients]), (N'drug_strength', s.[drug_strength]),
        (N'drug_dosage_form', s.[drug_dosage_form]), (N'drug_route', s.[drug_route]),
        (N'drug_package_quantity', s.[drug_package_quantity]), (N'resolved', s.[resolved]),
        (N'avoided', s.[avoided]), (N'advance', s.[advance]), (N'late_submission', s.[late_submission]),
        (N'shortage_duplicated', s.[shortage_duplicated]),
        (N'discontinuance_duplicated', s.[discontinuance_duplicated]),
        (N'discontinuation_duplication', s.[discontinuation_duplication]),
        (N'shortage_duplication', s.[shortage_duplication]), (N'tier_3', s.[tier_3])
    ) AS v(column_name, original_value)
    WHERE t.[id] IS NULL;

    INSERT INTO #Differences
    SELECT N'raw_data.shortage_reports',
           t.[id], NULL, t.[id], v.column_name, N'AdditionalRecordInImported',
           N'Unexpected imported record', NULL, v.imported_value
    FROM raw_data.shortage_reports AS t
    LEFT JOIN #SourceReports AS s
      ON CONVERT(varbinary(max), s.[id]) = CONVERT(varbinary(max), t.[id])
    CROSS APPLY (VALUES
        (N'id', t.[id]), (N'drug.current_status', t.[drug.current_status]),
        (N'drug.id', t.[drug.id]), (N'drug.company.id', t.[drug.company.id]),
        (N'drug.company.name', t.[drug.company.name]), (N'drug.brand_name', t.[drug.brand_name]),
        (N'drug.descriptor', t.[drug.descriptor]), (N'drug.pediatric_flag', t.[drug.pediatric_flag]),
        (N'drug.number_of_ais', t.[drug.number_of_ais]), (N'drug.ai_group_no', t.[drug.ai_group_no]),
        (N'created_date', t.[created_date]), (N'type.label', t.[type.label]),
        (N'din', t.[din]), (N'company_name', t.[company_name]),
        (N'atc_number', t.[atc_number]), (N'atc_description', t.[atc_description]),
        (N'anticipated_start_date', t.[anticipated_start_date]),
        (N'estimated_end_date', t.[estimated_end_date]), (N'actual_start_date', t.[actual_start_date]),
        (N'actual_end_date', t.[actual_end_date]), (N'discontinuation_date', t.[discontinuation_date]),
        (N'anticipated_discontinuation_date', t.[anticipated_discontinuation_date]),
        (N'decision_reversal', t.[decision_reversal]), (N'shortage_reason.en_reason', t.[shortage_reason.en_reason]),
        (N'en_supply_disruption_mitigation', t.[en_supply_disruption_mitigation]),
        (N'en_discontinuation_comments', t.[en_discontinuation_comments]),
        (N'discontinuance_reason.en_reason', t.[discontinuance_reason.en_reason]),
        (N'updated_date', t.[updated_date]), (N'status', t.[status]),
        (N'en_comments', t.[en_comments]), (N'hc_en_comments', t.[hc_en_comments]),
        (N'en_drug_brand_name', t.[en_drug_brand_name]), (N'en_drug_common_name', t.[en_drug_common_name]),
        (N'en_ingredients', t.[en_ingredients]), (N'drug_strength', t.[drug_strength]),
        (N'drug_dosage_form', t.[drug_dosage_form]), (N'drug_route', t.[drug_route]),
        (N'drug_package_quantity', t.[drug_package_quantity]), (N'resolved', t.[resolved]),
        (N'avoided', t.[avoided]), (N'advance', t.[advance]), (N'late_submission', t.[late_submission]),
        (N'shortage_duplicated', t.[shortage_duplicated]),
        (N'discontinuance_duplicated', t.[discontinuance_duplicated]),
        (N'discontinuation_duplication', t.[discontinuation_duplication]),
        (N'shortage_duplication', t.[shortage_duplication]), (N'tier_3', t.[tier_3])
    ) AS v(column_name, imported_value)
    WHERE s.[id] IS NULL;

    /* Matched reports: one VALUES list drives all 47 column comparisons. */
    INSERT INTO #Differences
    SELECT N'raw_data.shortage_reports',
           s.[id], s.[id], t.[id], v.column_name,
           CASE
               WHEN DATALENGTH(v.original_value) = 0 AND v.imported_value IS NULL THEN N'EmptyStringToNULL'
               WHEN v.original_value IS NULL AND DATALENGTH(v.imported_value) = 0 THEN N'NULLToEmptyString'
               WHEN v.original_value IS NULL THEN N'AdditionalValueInImported'
               WHEN v.imported_value IS NULL THEN N'MissingValueInImported'
               WHEN DATALENGTH(v.imported_value) = 0 THEN N'EmptyStringInImported'
               WHEN v.column_name IN
                    (N'id', N'drug.id', N'drug.company.id', N'drug.ai_group_no', N'din', N'atc_number')
                    AND v.original_value NOT LIKE N'%[^0-9]%'
                    AND v.imported_value NOT LIKE N'%[^0-9]%'
                    AND LEFT(v.original_value, 1) = N'0'
                    AND LEFT(v.imported_value, 1) <> N'0'
                    AND DATALENGTH(v.imported_value) > 0
                    AND TRY_CONVERT(decimal(38, 0), v.original_value)
                        = TRY_CONVERT(decimal(38, 0), v.imported_value) THEN N'LeadingZeroLoss'
               WHEN v.column_name IN (N'created_date', N'updated_date')
                    AND (v.original_value LIKE N'%Z'
                     OR v.original_value LIKE N'%[-+][0-9][0-9]:[0-9][0-9]')
                    AND v.imported_value NOT LIKE N'%Z'
                    AND v.imported_value NOT LIKE N'%[-+][0-9][0-9]:[0-9][0-9]'
                    THEN N'UtcOffsetRemoved'
               WHEN DATALENGTH(UPPER(v.original_value)) = DATALENGTH(UPPER(v.imported_value))
                    AND UPPER(v.original_value) COLLATE Latin1_General_100_BIN2
                        = UPPER(v.imported_value) COLLATE Latin1_General_100_BIN2 THEN N'CaseOnlyChange'
               WHEN DATALENGTH(LTRIM(RTRIM(v.original_value))) = DATALENGTH(LTRIM(RTRIM(v.imported_value)))
                    AND LTRIM(RTRIM(v.original_value)) COLLATE Latin1_General_100_BIN2
                        = LTRIM(RTRIM(v.imported_value)) COLLATE Latin1_General_100_BIN2
                    THEN N'WhitespaceOnlyChange'
               WHEN v.original_value NOT LIKE N'%[^0-9.+-]%'
                    AND v.imported_value NOT LIKE N'%[^0-9.+-]%'
                    AND (CHARINDEX(N'.', v.original_value) = 0
                         OR LEN(v.original_value) - CHARINDEX(N'.', v.original_value) <= 18)
                    AND (CHARINDEX(N'.', v.imported_value) = 0
                         OR LEN(v.imported_value) - CHARINDEX(N'.', v.imported_value) <= 18)
                    AND TRY_CONVERT(decimal(38, 18), v.original_value)
                    = TRY_CONVERT(decimal(38, 18), v.imported_value)
                    THEN N'NumericFormattingOnly'
               WHEN DATALENGTH(v.original_value) > DATALENGTH(v.imported_value)
                    AND CONVERT(varbinary(max), LEFT(v.original_value, LEN(v.imported_value)))
                        = CONVERT(varbinary(max), v.imported_value) THEN N'PossibleTruncation'
               ELSE N'OtherValueChange'
           END,
           CASE
               WHEN v.column_name IN
                    (N'id', N'drug.id', N'drug.company.id', N'drug.ai_group_no', N'din', N'atc_number')
                    AND v.original_value NOT LIKE N'%[^0-9]%'
                    AND v.imported_value NOT LIKE N'%[^0-9]%'
                    AND LEFT(v.original_value, 1) = N'0'
                    AND LEFT(v.imported_value, 1) <> N'0'
                    AND DATALENGTH(v.imported_value) > 0
                    AND TRY_CONVERT(decimal(38, 0), v.original_value)
                        = TRY_CONVERT(decimal(38, 0), v.imported_value)
                    THEN N'Potential information loss'
               WHEN v.column_name IN (N'created_date', N'updated_date')
                    AND (v.original_value LIKE N'%Z'
                     OR v.original_value LIKE N'%[-+][0-9][0-9]:[0-9][0-9]')
                    AND v.imported_value NOT LIKE N'%Z'
                    AND v.imported_value NOT LIKE N'%[-+][0-9][0-9]:[0-9][0-9]'
                    THEN N'Potential information loss'
               WHEN DATALENGTH(v.original_value) = 0 OR v.imported_value IS NULL
                    OR DATALENGTH(v.imported_value) = 0
                    OR (DATALENGTH(v.original_value) > DATALENGTH(v.imported_value)
                        AND CONVERT(varbinary(max), LEFT(v.original_value, LEN(v.imported_value)))
                            = CONVERT(varbinary(max), v.imported_value))
                    THEN N'Potential information loss'
               WHEN (DATALENGTH(UPPER(v.original_value)) = DATALENGTH(UPPER(v.imported_value))
                     AND UPPER(v.original_value) COLLATE Latin1_General_100_BIN2
                         = UPPER(v.imported_value) COLLATE Latin1_General_100_BIN2)
                    OR (DATALENGTH(LTRIM(RTRIM(v.original_value))) = DATALENGTH(LTRIM(RTRIM(v.imported_value)))
                        AND LTRIM(RTRIM(v.original_value)) COLLATE Latin1_General_100_BIN2
                            = LTRIM(RTRIM(v.imported_value)) COLLATE Latin1_General_100_BIN2)
                    OR (v.original_value NOT LIKE N'%[^0-9.+-]%'
                        AND v.imported_value NOT LIKE N'%[^0-9.+-]%'
                        AND (CHARINDEX(N'.', v.original_value) = 0
                             OR LEN(v.original_value) - CHARINDEX(N'.', v.original_value) <= 18)
                        AND (CHARINDEX(N'.', v.imported_value) = 0
                             OR LEN(v.imported_value) - CHARINDEX(N'.', v.imported_value) <= 18)
                        AND TRY_CONVERT(decimal(38, 18), v.original_value)
                            = TRY_CONVERT(decimal(38, 18), v.imported_value))
                    THEN N'Formatting-only; review context'
               ELSE N'Potential information loss or semantic change'
           END,
           v.original_value, v.imported_value
    FROM #SourceReports AS s
    INNER JOIN raw_data.shortage_reports AS t
      ON CONVERT(varbinary(max), s.[id]) = CONVERT(varbinary(max), t.[id])
    CROSS APPLY (VALUES
        (N'id', s.[id], t.[id]), (N'drug.current_status', s.[drug.current_status], t.[drug.current_status]),
        (N'drug.id', s.[drug.id], t.[drug.id]), (N'drug.company.id', s.[drug.company.id], t.[drug.company.id]),
        (N'drug.company.name', s.[drug.company.name], t.[drug.company.name]),
        (N'drug.brand_name', s.[drug.brand_name], t.[drug.brand_name]),
        (N'drug.descriptor', s.[drug.descriptor], t.[drug.descriptor]),
        (N'drug.pediatric_flag', s.[drug.pediatric_flag], t.[drug.pediatric_flag]),
        (N'drug.number_of_ais', s.[drug.number_of_ais], t.[drug.number_of_ais]),
        (N'drug.ai_group_no', s.[drug.ai_group_no], t.[drug.ai_group_no]),
        (N'created_date', s.[created_date], t.[created_date]), (N'type.label', s.[type.label], t.[type.label]),
        (N'din', s.[din], t.[din]), (N'company_name', s.[company_name], t.[company_name]),
        (N'atc_number', s.[atc_number], t.[atc_number]), (N'atc_description', s.[atc_description], t.[atc_description]),
        (N'anticipated_start_date', s.[anticipated_start_date], t.[anticipated_start_date]),
        (N'estimated_end_date', s.[estimated_end_date], t.[estimated_end_date]),
        (N'actual_start_date', s.[actual_start_date], t.[actual_start_date]),
        (N'actual_end_date', s.[actual_end_date], t.[actual_end_date]),
        (N'discontinuation_date', s.[discontinuation_date], t.[discontinuation_date]),
        (N'anticipated_discontinuation_date', s.[anticipated_discontinuation_date], t.[anticipated_discontinuation_date]),
        (N'decision_reversal', s.[decision_reversal], t.[decision_reversal]),
        (N'shortage_reason.en_reason', s.[shortage_reason.en_reason], t.[shortage_reason.en_reason]),
        (N'en_supply_disruption_mitigation', s.[en_supply_disruption_mitigation], t.[en_supply_disruption_mitigation]),
        (N'en_discontinuation_comments', s.[en_discontinuation_comments], t.[en_discontinuation_comments]),
        (N'discontinuance_reason.en_reason', s.[discontinuance_reason.en_reason], t.[discontinuance_reason.en_reason]),
        (N'updated_date', s.[updated_date], t.[updated_date]), (N'status', s.[status], t.[status]),
        (N'en_comments', s.[en_comments], t.[en_comments]), (N'hc_en_comments', s.[hc_en_comments], t.[hc_en_comments]),
        (N'en_drug_brand_name', s.[en_drug_brand_name], t.[en_drug_brand_name]),
        (N'en_drug_common_name', s.[en_drug_common_name], t.[en_drug_common_name]),
        (N'en_ingredients', s.[en_ingredients], t.[en_ingredients]),
        (N'drug_strength', s.[drug_strength], t.[drug_strength]),
        (N'drug_dosage_form', s.[drug_dosage_form], t.[drug_dosage_form]),
        (N'drug_route', s.[drug_route], t.[drug_route]),
        (N'drug_package_quantity', s.[drug_package_quantity], t.[drug_package_quantity]),
        (N'resolved', s.[resolved], t.[resolved]), (N'avoided', s.[avoided], t.[avoided]),
        (N'advance', s.[advance], t.[advance]), (N'late_submission', s.[late_submission], t.[late_submission]),
        (N'shortage_duplicated', s.[shortage_duplicated], t.[shortage_duplicated]),
        (N'discontinuance_duplicated', s.[discontinuance_duplicated], t.[discontinuance_duplicated]),
        (N'discontinuation_duplication', s.[discontinuation_duplication], t.[discontinuation_duplication]),
        (N'shortage_duplication', s.[shortage_duplication], t.[shortage_duplication]),
        (N'tier_3', s.[tier_3], t.[tier_3])
    ) AS v(column_name, original_value, imported_value)
    WHERE (v.original_value IS NULL AND v.imported_value IS NOT NULL)
       OR (v.original_value IS NOT NULL AND v.imported_value IS NULL)
       OR (v.original_value IS NOT NULL AND v.imported_value IS NOT NULL
           AND (DATALENGTH(v.original_value) <> DATALENGTH(v.imported_value)
                OR CONVERT(varbinary(max), v.original_value)
                   <> CONVERT(varbinary(max), v.imported_value)));

    /* Ingredient key: association ID, with a unique drug_id fallback for NULL IDs. */
    INSERT INTO #Differences
    SELECT N'raw_data.drug_ingredients',
           CONCAT(N'association=', COALESCE(s.drug_drug_ingredients_id, N'<NULL>'),
                  N'; drug=', COALESCE(s.drug_id, N'<NULL>'),
                  N'; ingredient=', COALESCE(s.drug_drug_ingredients_ingredient_id, N'<NULL>')),
           CONCAT(N'association=', COALESCE(s.drug_drug_ingredients_id, N'<NULL>'),
                  N'; drug=', COALESCE(s.drug_id, N'<NULL>'),
                  N'; ingredient=', COALESCE(s.drug_drug_ingredients_ingredient_id, N'<NULL>')),
           CONCAT(N'association=', COALESCE(t.drug_drug_ingredients_id, N'<NULL>'),
                  N'; drug=', COALESCE(t.drug_id, N'<NULL>'),
                  N'; ingredient=', COALESCE(t.drug_drug_ingredients_ingredient_id, N'<NULL>')),
           v.column_name,
           CASE
               WHEN DATALENGTH(v.original_value) = 0 AND v.imported_value IS NULL THEN N'EmptyStringToNULL'
               WHEN v.original_value IS NULL AND DATALENGTH(v.imported_value) = 0 THEN N'NULLToEmptyString'
               WHEN v.original_value IS NULL THEN N'AdditionalValueInImported'
               WHEN v.imported_value IS NULL THEN N'MissingValueInImported'
               WHEN DATALENGTH(v.imported_value) = 0 THEN N'EmptyStringInImported'
               WHEN v.column_name IN
                    (N'drug_id', N'drug_drug_ingredients_id', N'drug_drug_ingredients_ingredient_id')
                    AND v.original_value NOT LIKE N'%[^0-9]%'
                    AND v.imported_value NOT LIKE N'%[^0-9]%'
                    AND LEFT(v.original_value, 1) = N'0'
                    AND LEFT(v.imported_value, 1) <> N'0'
                    AND DATALENGTH(v.imported_value) > 0
                    AND TRY_CONVERT(decimal(38, 0), v.original_value)
                        = TRY_CONVERT(decimal(38, 0), v.imported_value) THEN N'LeadingZeroLoss'
               WHEN DATALENGTH(UPPER(v.original_value)) = DATALENGTH(UPPER(v.imported_value))
                    AND UPPER(v.original_value) COLLATE Latin1_General_100_BIN2
                        = UPPER(v.imported_value) COLLATE Latin1_General_100_BIN2 THEN N'CaseOnlyChange'
               WHEN DATALENGTH(LTRIM(RTRIM(v.original_value))) = DATALENGTH(LTRIM(RTRIM(v.imported_value)))
                    AND LTRIM(RTRIM(v.original_value)) COLLATE Latin1_General_100_BIN2
                        = LTRIM(RTRIM(v.imported_value)) COLLATE Latin1_General_100_BIN2
                    THEN N'WhitespaceOnlyChange'
               WHEN v.original_value NOT LIKE N'%[^0-9.+-]%'
                    AND v.imported_value NOT LIKE N'%[^0-9.+-]%'
                    AND (CHARINDEX(N'.', v.original_value) = 0
                         OR LEN(v.original_value) - CHARINDEX(N'.', v.original_value) <= 18)
                    AND (CHARINDEX(N'.', v.imported_value) = 0
                         OR LEN(v.imported_value) - CHARINDEX(N'.', v.imported_value) <= 18)
                    AND TRY_CONVERT(decimal(38, 18), v.original_value)
                    = TRY_CONVERT(decimal(38, 18), v.imported_value)
                    THEN N'NumericFormattingOnly'
               WHEN DATALENGTH(v.original_value) > DATALENGTH(v.imported_value)
                    AND CONVERT(varbinary(max), LEFT(v.original_value, LEN(v.imported_value)))
                        = CONVERT(varbinary(max), v.imported_value) THEN N'PossibleTruncation'
               ELSE N'OtherValueChange'
           END,
           CASE
               WHEN v.column_name IN
                    (N'drug_id', N'drug_drug_ingredients_id', N'drug_drug_ingredients_ingredient_id')
                    AND v.original_value NOT LIKE N'%[^0-9]%'
                    AND v.imported_value NOT LIKE N'%[^0-9]%'
                    AND LEFT(v.original_value, 1) = N'0'
                    AND LEFT(v.imported_value, 1) <> N'0'
                    AND DATALENGTH(v.imported_value) > 0
                    AND TRY_CONVERT(decimal(38, 0), v.original_value)
                        = TRY_CONVERT(decimal(38, 0), v.imported_value)
                    THEN N'Potential information loss'
               WHEN DATALENGTH(v.original_value) = 0 OR v.imported_value IS NULL
                    OR DATALENGTH(v.imported_value) = 0
                    OR (DATALENGTH(v.original_value) > DATALENGTH(v.imported_value)
                        AND CONVERT(varbinary(max), LEFT(v.original_value, LEN(v.imported_value)))
                            = CONVERT(varbinary(max), v.imported_value))
                    THEN N'Potential information loss'
               WHEN (DATALENGTH(UPPER(v.original_value)) = DATALENGTH(UPPER(v.imported_value))
                     AND UPPER(v.original_value) COLLATE Latin1_General_100_BIN2
                         = UPPER(v.imported_value) COLLATE Latin1_General_100_BIN2)
                    OR (DATALENGTH(LTRIM(RTRIM(v.original_value))) = DATALENGTH(LTRIM(RTRIM(v.imported_value)))
                        AND LTRIM(RTRIM(v.original_value)) COLLATE Latin1_General_100_BIN2
                            = LTRIM(RTRIM(v.imported_value)) COLLATE Latin1_General_100_BIN2)
                    OR (v.original_value NOT LIKE N'%[^0-9.+-]%'
                        AND v.imported_value NOT LIKE N'%[^0-9.+-]%'
                        AND (CHARINDEX(N'.', v.original_value) = 0
                             OR LEN(v.original_value) - CHARINDEX(N'.', v.original_value) <= 18)
                        AND (CHARINDEX(N'.', v.imported_value) = 0
                             OR LEN(v.imported_value) - CHARINDEX(N'.', v.imported_value) <= 18)
                        AND TRY_CONVERT(decimal(38, 18), v.original_value)
                            = TRY_CONVERT(decimal(38, 18), v.imported_value))
                    THEN N'Formatting-only; review context'
               ELSE N'Potential information loss or semantic change'
           END,
           v.original_value, v.imported_value
    FROM #SourceIngredients AS s
    INNER JOIN #ImportedIngredients AS t
      ON
      (
          s.drug_drug_ingredients_id IS NOT NULL
          AND t.drug_drug_ingredients_id IS NOT NULL
          AND CONVERT(varbinary(max), s.drug_drug_ingredients_id)
              = CONVERT(varbinary(max), t.drug_drug_ingredients_id)
      )
      OR
      (
          s.drug_drug_ingredients_id IS NULL
          AND t.drug_drug_ingredients_id IS NULL
          AND s.drug_id IS NOT NULL
          AND t.drug_id IS NOT NULL
          AND CONVERT(varbinary(max), s.drug_id) = CONVERT(varbinary(max), t.drug_id)
      )
    CROSS APPLY (VALUES
        (N'drug_id', s.drug_id, t.drug_id),
        (N'drug_drug_ingredients_id', s.drug_drug_ingredients_id, t.drug_drug_ingredients_id),
        (N'drug_drug_ingredients_ingredient_id', s.drug_drug_ingredients_ingredient_id, t.drug_drug_ingredients_ingredient_id),
        (N'drug_drug_ingredients_ingredient_en_name', s.drug_drug_ingredients_ingredient_en_name, t.drug_drug_ingredients_ingredient_en_name),
        (N'drug_drug_ingredients_strength', s.drug_drug_ingredients_strength, t.drug_drug_ingredients_strength),
        (N'drug_drug_ingredients_strength_unit', s.drug_drug_ingredients_strength_unit, t.drug_drug_ingredients_strength_unit),
        (N'drug_drug_ingredients_dosage_value', s.drug_drug_ingredients_dosage_value, t.drug_drug_ingredients_dosage_value),
        (N'drug_drug_ingredients_dosage_unit', s.drug_drug_ingredients_dosage_unit, t.drug_drug_ingredients_dosage_unit)
    ) AS v(column_name, original_value, imported_value)
    WHERE (v.original_value IS NULL AND v.imported_value IS NOT NULL)
       OR (v.original_value IS NOT NULL AND v.imported_value IS NULL)
       OR (v.original_value IS NOT NULL AND v.imported_value IS NOT NULL
           AND (DATALENGTH(v.original_value) <> DATALENGTH(v.imported_value)
                OR CONVERT(varbinary(max), v.original_value)
                   <> CONVERT(varbinary(max), v.imported_value)));

    /* Unmatched ingredient rows are reported with each retained value. */
    INSERT INTO #Differences
    SELECT N'raw_data.drug_ingredients',
           CONCAT(N'association=', COALESCE(s.drug_drug_ingredients_id, N'<NULL>'),
                  N'; drug=', COALESCE(s.drug_id, N'<NULL>'),
                  N'; ingredient=', COALESCE(s.drug_drug_ingredients_ingredient_id, N'<NULL>')),
           CONCAT(N'association=', COALESCE(s.drug_drug_ingredients_id, N'<NULL>'),
                  N'; drug=', COALESCE(s.drug_id, N'<NULL>'),
                  N'; ingredient=', COALESCE(s.drug_drug_ingredients_ingredient_id, N'<NULL>')),
           NULL, v.column_name, N'MissingRecordInImported',
           N'Potential information loss', v.original_value, NULL
    FROM #SourceIngredients AS s
    CROSS APPLY (VALUES
        (N'drug_id', s.drug_id),
        (N'drug_drug_ingredients_id', s.drug_drug_ingredients_id),
        (N'drug_drug_ingredients_ingredient_id', s.drug_drug_ingredients_ingredient_id),
        (N'drug_drug_ingredients_ingredient_en_name', s.drug_drug_ingredients_ingredient_en_name),
        (N'drug_drug_ingredients_strength', s.drug_drug_ingredients_strength),
        (N'drug_drug_ingredients_strength_unit', s.drug_drug_ingredients_strength_unit),
        (N'drug_drug_ingredients_dosage_value', s.drug_drug_ingredients_dosage_value),
        (N'drug_drug_ingredients_dosage_unit', s.drug_drug_ingredients_dosage_unit)
    ) AS v(column_name, original_value)
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM #ImportedIngredients AS t
        WHERE
        (
            s.drug_drug_ingredients_id IS NOT NULL
            AND t.drug_drug_ingredients_id IS NOT NULL
            AND CONVERT(varbinary(max), s.drug_drug_ingredients_id)
                = CONVERT(varbinary(max), t.drug_drug_ingredients_id)
        )
        OR
        (
            s.drug_drug_ingredients_id IS NULL
            AND t.drug_drug_ingredients_id IS NULL
            AND s.drug_id IS NOT NULL
            AND t.drug_id IS NOT NULL
            AND CONVERT(varbinary(max), s.drug_id) = CONVERT(varbinary(max), t.drug_id)
        )
    );

    INSERT INTO #Differences
    SELECT N'raw_data.drug_ingredients',
           CONCAT(N'association=', COALESCE(t.drug_drug_ingredients_id, N'<NULL>'),
                  N'; drug=', COALESCE(t.drug_id, N'<NULL>'),
                  N'; ingredient=', COALESCE(t.drug_drug_ingredients_ingredient_id, N'<NULL>')),
           NULL,
           CONCAT(N'association=', COALESCE(t.drug_drug_ingredients_id, N'<NULL>'),
                  N'; drug=', COALESCE(t.drug_id, N'<NULL>'),
                  N'; ingredient=', COALESCE(t.drug_drug_ingredients_ingredient_id, N'<NULL>')),
           v.column_name, N'AdditionalRecordInImported',
           N'Unexpected imported record', NULL, v.imported_value
    FROM #ImportedIngredients AS t
    CROSS APPLY (VALUES
        (N'drug_id', t.drug_id),
        (N'drug_drug_ingredients_id', t.drug_drug_ingredients_id),
        (N'drug_drug_ingredients_ingredient_id', t.drug_drug_ingredients_ingredient_id),
        (N'drug_drug_ingredients_ingredient_en_name', t.drug_drug_ingredients_ingredient_en_name),
        (N'drug_drug_ingredients_strength', t.drug_drug_ingredients_strength),
        (N'drug_drug_ingredients_strength_unit', t.drug_drug_ingredients_strength_unit),
        (N'drug_drug_ingredients_dosage_value', t.drug_drug_ingredients_dosage_value),
        (N'drug_drug_ingredients_dosage_unit', t.drug_drug_ingredients_dosage_unit)
    ) AS v(column_name, imported_value)
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM #SourceIngredients AS s
        WHERE
        (
            s.drug_drug_ingredients_id IS NOT NULL
            AND t.drug_drug_ingredients_id IS NOT NULL
            AND CONVERT(varbinary(max), s.drug_drug_ingredients_id)
                = CONVERT(varbinary(max), t.drug_drug_ingredients_id)
        )
        OR
        (
            s.drug_drug_ingredients_id IS NULL
            AND t.drug_drug_ingredients_id IS NULL
            AND s.drug_id IS NOT NULL
            AND t.drug_id IS NOT NULL
            AND CONVERT(varbinary(max), s.drug_id) = CONVERT(varbinary(max), t.drug_id)
        )
    );
END;

/* 7. Results */
SELECT table_name,
       source_count,
       imported_count,
       expected_count,
       CASE WHEN source_count = expected_count THEN N'PASS' ELSE N'CHECK' END AS source_count_status,
       CASE WHEN imported_count = expected_count THEN N'PASS' ELSE N'CHECK' END AS imported_count_status,
       CASE WHEN source_count = imported_count THEN N'PASS' ELSE N'CHECK' END AS source_to_imported_count_status
FROM #RecordCounts
ORDER BY table_name;

SELECT COUNT_BIG(*) AS distinct_drugs_in_reports,
       COUNT_BIG(CASE WHEN has_ingredient_record = 0 THEN 1 END) AS drugs_without_ingredient_records
FROM #SourceDrugCoverage;

SELECT CASE
           WHEN @CanCompare = 0
               THEN N'Column comparisons were skipped because a matching key is NULL or duplicated; resolve key ambiguity before comparing.'
           WHEN EXISTS (SELECT 1 FROM #RecordCounts
                        WHERE source_count <> imported_count OR source_count <> expected_count
                           OR imported_count <> expected_count)
               THEN N'Counts differ from each other or the expected totals; only exact unique-key matches were compared, and unmatched records are listed separately.'
           ELSE N'Counts and key checks passed; comparisons are keyed and safe to interpret.'
       END AS comparison_status;

SELECT table_name, issue_type, matching_key, affected_records
FROM #KeyIssues
ORDER BY table_name, issue_type, matching_key;

-- Consolidated counts: one discrepancy row per affected record and column.
SELECT table_name,
       column_name,
       discrepancy_type,
       interpretation,
       COUNT_BIG(*) AS affected_records
FROM #Differences
GROUP BY table_name, column_name, discrepancy_type, interpretation
ORDER BY table_name, column_name, discrepancy_type;

-- Cell-level detail: exact source and imported text values, including NULLs.
SELECT TOP (100)
       table_name,
       record_identifier,
       original_record_identifier,
       imported_record_identifier,
       column_name,
       discrepancy_type,
       interpretation,
       original_json_value,
       imported_sql_value
FROM #Differences
ORDER BY table_name, record_identifier, column_name;

SELECT TOP (5) WITH TIES
    column_name,
    discrepancy_type,
    original_json_value,
    imported_sql_value
FROM #Differences
WHERE table_name = 'raw_data.shortage_reports'
ORDER BY ROW_NUMBER() OVER (
    PARTITION BY column_name, discrepancy_type
    ORDER BY record_identifier
);

SELECT
    column_name,
    COUNT(*) AS affected_records
FROM #Differences
WHERE column_name IN (
    'actual_start_date',
    'actual_end_date',
    'anticipated_start_date',
    'estimated_end_date',
    'discontinuation_date',
    'anticipated_discontinuation_date'
)
AND discrepancy_type = 'OtherValueChange'
AND (
    TRY_CAST(LEFT(original_json_value, 10) AS DATE) IS NULL
    OR TRY_CAST(imported_sql_value AS DATE) IS NULL
    OR TRY_CAST(LEFT(original_json_value, 10) AS DATE)
       <> TRY_CAST(imported_sql_value AS DATE)
)
GROUP BY column_name;

SELECT
    column_name,
    original_json_value,
    imported_sql_value
FROM #Differences
WHERE discrepancy_type = 'MissingValueInImported';

SELECT
    column_name,
    MAX(LEN(original_json_value)) AS max_length
FROM #Differences
WHERE column_name IN ('created_date', 'updated_date')
GROUP BY column_name;