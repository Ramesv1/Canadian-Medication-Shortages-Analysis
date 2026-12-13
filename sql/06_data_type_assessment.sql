USE MedicationShortagesCanada;
GO

-- file 06 objective would be to check and see if the column headers could be covereted to its correct sql data format.
-- it currently is all NVARCHAR(Max) as to retain the original data when it was imported. 
-- it has to be convereted before we can do analysis so that it's accurate
-- as script was written in part 6 of google colab so we know the expected data type. Now just have to make sure it will work
-- 7 data types: int, NVARCHAR, VRCHAR, BIT, DATE, DATETIMOFFSET, DECIMAL 
-- SHORTAGE_REPORTS: retained columns in original column-number order

-- Column 1: [id]
-- Proposed type: INT; numeric report identifier. Use a character type if leading zeros matter.
-- case when statements work like IF statments, but easier for running multiple if else

SELECT COUNT(*) AS row_count,
       -- count returns non-null values only. Return 1 for each NULL ID, count these 1s and ignore nullls
       COUNT(CASE WHEN [id] IS NULL THEN 1 END) AS null_count,
       -- count non-null IDs that are empty after removing spaces. LTRIM and R Trim to remove spaces from both ends. =N'' is the final check after if it's an empty string. '' is considered an empty string
       COUNT(CASE WHEN [id] IS NOT NULL AND LTRIM(RTRIM([id])) = N'' THEN 1 END) AS blank_count,
       --NULLIF (value1, value2) means if both values are equal, return null. In this case we are are comparing the value after removing the spaces, to an empty string/blank space. 
       -- IF IT's not equal, it returns the trimmed value
       -- since the returned value is not null, the first condition is satisfied as I don't want any blanks, or NULL ids are considered for the conversion test
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([id])), N'') IS NOT NULL
                       --second condition would removing the spaces, attemp to convert the value into an integer. If it was unsucceful, it returns NULL and count that. We want 0 unsucceful conversionsd
                       AND TRY_CAST(LTRIM(RTRIM([id])) AS INT) IS NULL THEN 'unsuccessful' END) AS conversion_failures,
       
       -- this has 3 conditions for the leading 0's.1) will select for after the succuesful conversion, so those that are not null
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([id])), N'') AS INT) IS NOT NULL
                       -- 2) AND if those ID had more than one character because we want to exlude standalone 0 from leading zero count
                       AND LEN(LTRIM(RTRIM([id]))) > 1
                       -- 3) after removing the space, LEFT (...., 1) = N'0' checks whether the left of the character, in other words the first character is 0
                       -- when converting to INT, SQL servers removes leading zeroes, so if the ID starts with 0, it can change the original ID, so now this would count how many values have that leading 0
                       -- ideally we want no returned leading zero values so it's a clean translation
                        AND LEFT(LTRIM(RTRIM([id])), 1) = N'0' THEN 1 END) AS leading_zero_values
FROM raw_data.shortage_reports;
-- Result: row count 30203, no IDs are missing, no IDs are empty or contan only spaces, all IDs can become integers, no IDs would lose leading zero_values
-- Validation successful?: Yes


-- Column 2: [drug.current_status]
-- Proposed type: NVARCHAR(50) - means 50 storage units and up to 50 ordinary character; short status label.
-- retreive the highest character count calculated by LEN
SELECT MAX(LEN([drug.current_status])) AS max_length,
     -- one character occupies 2 bytes. DATALENGTH counts how many bytes each value occupies. Divide by 2 to determine the storage unit. MAX will retreive the highest storage unit
     -- determine if 50 is sufficient from the highest
       MAX(DATALENGTH([drug.current_status]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: Maximum character length and storage length are both 29
-- Validation successful?: YES
GO

-- Column 3: [drug.id]
-- Proposed type: INT; numeric drug identifier. Check range and leading zeros before conversion.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug.id] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug.id] IS NOT NULL AND LTRIM(RTRIM([drug.id])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug.id])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug.id])) AS INT) IS NULL THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug.id])), N'') AS INT) IS NOT NULL
                       AND LEN(LTRIM(RTRIM([drug.id]))) > 1
                       AND LEFT(LTRIM(RTRIM([drug.id])), 1) = N'0' THEN 1 END) AS leading_zero_values
FROM raw_data.shortage_reports;
-- Result: row count 30203, no IDs are missing, no IDs are empty or contan only spaces, all IDs can become integers, no IDs would lose leading zero_values
-- Validation successful?: YES
GO

-- Column 6: [drug.company.id]
-- Proposed type: INT; numeric company identifier. Check range and leading zeros before conversion.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug.company.id] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug.company.id] IS NOT NULL
                       AND LTRIM(RTRIM([drug.company.id])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug.company.id])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug.company.id])) AS INT) IS NULL THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug.company.id])), N'') AS INT) IS NOT NULL
                       AND LEN(LTRIM(RTRIM([drug.company.id]))) > 1
                       AND LEFT(LTRIM(RTRIM([drug.company.id])), 1) = N'0' THEN 1 END) AS leading_zero_values
FROM raw_data.shortage_reports;
-- Result: row count 30203, no IDs are missing, no IDs are empty or contan only spaces, all IDs can become integers, no IDs would lose leading zero_values
-- Validation successful?: YES
GO

-- Column 11: [drug.company.name]
-- Proposed type: NVARCHAR(100); company names may contain non-ASCII characters.
SELECT MAX(LEN([drug.company.name])) AS max_length,
       MAX(DATALENGTH([drug.company.name]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: Maximum character length and storage length are both 60
-- Validation successful?: YES
 
GO

-- Column 27: [drug.brand_name]
-- Proposed type: NVARCHAR(150); medication brand name.
SELECT MAX(LEN([drug.brand_name])) AS max_length,
       MAX(DATALENGTH([drug.brand_name]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: Maximum character lenght and storage lenght are both 84
-- Validation successful?: YES
GO

-- Column 29: [drug.descriptor] 
-- Proposed type: NVARCHAR(255); descriptive medication text.
SELECT MAX(LEN([drug.descriptor])) AS max_length,
       MAX(DATALENGTH([drug.descriptor]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: Maximum character lenght and storage lenght are both 149
-- Validation successful?: YES
GO

-- Column 30: [drug.pediatric_flag]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
-- purposely checking for problematic values
SELECT DISTINCT [drug.pediatric_flag]
FROM raw_data.shortage_reports
-- NUll can be accepted in the boolean conversion, so want to check for the values that are not null
WHERE [drug.pediatric_flag] IS NOT NULL
  -- don't want blank strings to be converted. So trimm empty spaces and check if it's equal to blank string
  AND (LTRIM(RTRIM([drug.pediatric_flag])) = N''
       -- after removing surrounding spaces, upper to convert letter to uppercase, retreive any values that neither TRUE nor FALSE
       OR UPPER(LTRIM(RTRIM([drug.pediatric_flag]))) NOT IN (N'TRUE', N'FALSE')
       -- trim the value
       -- null if: if the trimmed value equals an empty string, return NULL, otherwise return the trimmed value
       -- TRY cast to convert result to BIT (1= 'TRUE', 0 = 'false' )
       -- if it's unsuccesful, in otherwise, null, null being it's neither true or false/ it's invalid value, it will be retreived
       -- deliberately using IS NULL to identify unsuccesful conversions
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([drug.pediatric_flag])), N'') AS BIT) IS NULL);
-- Result: 0 rows returned
-- Validation successful?: YES
GO

-- Column 32: [drug.number_of_ais]
-- Proposed type: INT; whole-number count of active ingredients.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug.number_of_ais] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug.number_of_ais] IS NOT NULL
                       AND LTRIM(RTRIM([drug.number_of_ais])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug.number_of_ais])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug.number_of_ais])) AS INT) IS NULL THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug.number_of_ais])), N'') AS INT) < 0
                  THEN 1 END) AS negative_values
FROM raw_data.shortage_reports;
-- Result: row count 30203. 19 null values which I will preserve. Blank count, conversion failure and negative values are 0
-- Validation successful?: YES
GO

-- Column 33: [drug.ai_group_no]
-- Proposed type: VARCHAR(10); code-like identifier, so preserve leading zeros.
SELECT MAX(LEN([drug.ai_group_no])) AS max_length,
       MAX(DATALENGTH([drug.ai_group_no]) / 2) AS max_stored_characters,
       COUNT(CASE WHEN LEFT(LTRIM(RTRIM([drug.ai_group_no])), 1) = N'0'
                  THEN 1 END) AS leading_zero_values
FROM raw_data.shortage_reports;
-- Result: max character lenght and storage unit is 10. Values with leading 0 returned none
-- Validation successful?: PEDNING - missing leading zero confirmed with column 37
GO

-- Column 34: [created_date]
-- Proposed type: DATETIMEOFFSET(7) if timezone offsets are present; otherwise consider DATETIME2(7).
SELECT COUNT(*) AS row_count,
       -- count entries that are missing/null
       COUNT(CASE WHEN [created_date] IS NULL THEN 'Missing' END) AS null_count,
     -- count entries that are blanks excluding Null values
       COUNT(CASE WHEN [created_date] IS NOT NULL
                       AND LTRIM(RTRIM([created_date])) = N'' THEN 'Blank' END) AS blank_count,
       -- exclude blank and NULL entries
       -- convert to timestamp, but count entires that were unsuccesful
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([created_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([created_date])) AS DATETIMEOFFSET(7)) IS NULL
                  THEN 1 END) AS conversion_failures,
       -- after trimming value, and retaining values that are not null (values that are not blanks)
       -- AND the value does not end with UTC, a positive offset, and a negative offset
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([created_date])), N'') IS NOT NULL
                    -- z means UTC, check if it the date is not UTC
                       AND LTRIM(RTRIM([created_date])) NOT LIKE N'%Z'
                    -- postive UTC offset   
                       AND LTRIM(RTRIM([created_date])) NOT LIKE N'%+__:__'
                    -- negative UTC offset   
                       AND LTRIM(RTRIM([created_date])) NOT LIKE N'%-__:__'
                  THEN 1 END) AS values_without_offset
FROM raw_data.shortage_reports;


-- Result: There are 30203 values that do not have an offset. So it might be that DATETIME2(7) might be more appropriate.
SELECT TOP 10 [created_date]
FROM raw_data.shortage_reports
-- shows no UTC offset, and the sampled timestamps are to 3 decimal places, so DATETIME2 (3) might be better suited
 SELECT COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([created_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([created_date])) AS DATETIMEOFFSET(3)) IS NULL
                  THEN 1 END) AS conversion_failures
FROM raw_data.shortage_reports;
-- Result: 0 conversion failures
--FINAL CHECK - check whether the converted values are different by the level of decimal precision. ,. checks whether the convereted values are different. Should be 0
SELECT COUNT(*) AS precision_loss
FROM raw_data.shortage_reports
WHERE TRY_CAST([created_date] AS DATETIME2(7))
   <> TRY_CAST([created_date] AS DATETIME2(3));
-- Result: 0 rows returned

-- Validation successful?: PENDING - DATETIME2(3) - missing leading zero confirmed with column 37
GO

-- Column 36: [type.label]
-- Proposed type: NVARCHAR(50); readable shortage-type category.
SELECT MAX(LEN([type.label])) AS max_length,
       MAX(DATALENGTH([type.label]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: max character length and storage unit are both 14
-- Validation successful?: YES
GO

-- Column 37: [din]
-- Proposed type: VARCHAR(8); an 8-digit identifier, not a number, so preserve leading zeros.
SELECT MAX(LEN([din])) AS max_length,
       COUNT(CASE WHEN [din] IS NOT NULL AND LTRIM(RTRIM([din])) = N''
                  THEN 1 END) AS blank_values,
       -- count for any DIN entries that it's not a blank and 1) character lenght is not 8 or 2) the DIN contains at least one character outside of the range
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([din])), N'') IS NOT NULL
                       AND (LEN(LTRIM(RTRIM([din]))) <> 8
                            -- ^ means not, '% %' contains
                            OR LTRIM(RTRIM([din])) LIKE N'%[^0-9]%')
                  THEN 1 END) AS unexpected_formats,
       COUNT(CASE WHEN LEFT(LTRIM(RTRIM([din])), 1) = N'0'
                  THEN 1 END) AS leading_zero_values
FROM raw_data.shortage_reports;
-- Result: the max character length is 7. BUT the issue is for DIN, it should 8 values. Also 30196 DIN value meet fall under unexpected format. Zero rows returned for leading zero lost

GO
SELECT LEN([din]) AS din_length,
       COUNT(*) AS record_count
FROM raw_data.shortage_reports
GROUP BY LEN([din])
ORDER BY din_length;
-- none of the DINs meet the eight format, also 7 have null values
GO
SELECT id, din, [drug.din]
FROM raw_data.shortage_reports
WHERE din = '2242320';
-- upon checking further, compared to the originaol JSON, all populated DINs contain fewer than 8 characters
-- the zeroes may have been removed during the data preperation portion. Have to consider restoring the leading zeroes in the a later step

-- also want to confirm if formatting error was because of not being 8 characters, or because of non-digit characters
GO
SELECT DISTINCT din
FROM raw_data.shortage_reports
WHERE LTRIM(RTRIM(din)) LIKE N'%[^0-9]%';
-- no rows returned , so it most likely is incorrect character lenght

-- Validation successful?: Pending
-- Upon reviewing the original JSON file, confirmed that leading zeros were lost during data preparation.
-- Leading zeros will be restored during data transformation in File 07 and verified against the original JSON.
-- Final data type: VARCHAR(8).

-- Additional finding:
-- Other columns were also affected during data preparation, including 
-- column 33: drug.ai_group_no / column 34: created_date / column 37: din / possibly column 61: updated_date
--Original values must be restored and revalidated during data transformation.

-- Column 38: [company_name]
-- Proposed type: NVARCHAR(100); reporting company name.
GO
SELECT MAX(LEN([company_name])) AS max_length,
       MAX(DATALENGTH([company_name]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: Max lengnth and storage unit are 67
-- Validation successful?: YES

GO
-- Column 39: [atc_number]
-- Proposed type: VARCHAR(10); classification code, so preserve letters and leading zeros.
SELECT MAX(LEN([atc_number])) AS max_length,
       MAX(DATALENGTH([atc_number]) / 2) AS max_stored_characters,
       COUNT(CASE WHEN LEFT(LTRIM(RTRIM([atc_number])), 1) = N'0'
                  THEN 1 END) AS leading_zero_values
FROM raw_data.shortage_reports;
-- Result:
-- Validation successful?:
GO

-- Column 40: [atc_description]
-- Proposed type: NVARCHAR(10); classification description.
SELECT MAX(LEN([atc_description])) AS max_length,
       MAX(DATALENGTH([atc_description]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 7
-- Validation successful?: YES
GO

-- Column 41: [anticipated_start_date]
-- Proposed type: DATE; calendar date. Check for invalid values and possible time components.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [anticipated_start_date] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [anticipated_start_date] IS NOT NULL
                       AND LTRIM(RTRIM([anticipated_start_date])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([anticipated_start_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([anticipated_start_date])) AS DATE) IS NULL
                  THEN 1 END) AS conversion_failures,
       -- return date values that contain a timestamp. Which would contain a T or :
       COUNT(CASE WHEN [anticipated_start_date] LIKE N'%T%'
                       OR [anticipated_start_date] LIKE N'%:%' THEN 1 END) AS possible_time_values
FROM raw_data.shortage_reports;
-- Result: null count was 22869, not all shortage report will have an anticpated start date.
     -- there were 7334 values that had time stamps. I want to remove them so if they are all midnight values, in other words 00:00:00, then it would be safe to remove them
SELECT COUNT(*) AS non_midnight_values
FROM raw_data.shortage_reports
-- since raw data is NVARCHAR (max) first convert to datetime value. Then CAST() to extract time component, check against if it's not midnight, and return those that aren't. If it's 0, that means
-- if the results show 0, that means there is no different times other than midnight, so safe to remove.
WHERE CAST(TRY_CAST([anticipated_start_date] AS DATETIME2) AS TIME)
      <> '00:00:00';
-- Validation successful?: YES
GO

-- Column 42: [estimated_end_date]
-- Proposed type: DATE; calendar date. Check for invalid values and possible time components.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [estimated_end_date] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [estimated_end_date] IS NOT NULL
                       AND LTRIM(RTRIM([estimated_end_date])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([estimated_end_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([estimated_end_date])) AS DATE) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN [estimated_end_date] LIKE N'%T%'
                       OR [estimated_end_date] LIKE N'%:%' THEN 1 END) AS possible_time_values
FROM raw_data.shortage_reports;
GO
SELECT COUNT(*) AS non_midnight_values
FROM raw_data.shortage_reports
WHERE CAST(TRY_CAST([estimated_end_date] AS DATETIME2) AS TIME)
      <> '00:00:00';
-- Result: same expected results has column 41
-- Validation successful?: YES
GO

-- Column 44: [actual_start_date]
-- Proposed type: DATE; calendar date. Check for invalid values and possible time components.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [actual_start_date] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [actual_start_date] IS NOT NULL
                       AND LTRIM(RTRIM([actual_start_date])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([actual_start_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([actual_start_date])) AS DATE) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN [actual_start_date] LIKE N'%T%'
                       OR [actual_start_date] LIKE N'%:%' THEN 1 END) AS possible_time_values
FROM raw_data.shortage_reports;

GO
SELECT COUNT(*) AS non_midnight_values
FROM raw_data.shortage_reports
WHERE CAST(TRY_CAST([actual_start_date] AS DATETIME2) AS TIME)
      <> '00:00:00';

-- Results: same as prev 2
-- Validation successful?: YES
GO

-- Column 45: [actual_end_date]
-- Proposed type: DATE; calendar date. Check for invalid values and possible time components.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [actual_end_date] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [actual_end_date] IS NOT NULL
                       AND LTRIM(RTRIM([actual_end_date])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([actual_end_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([actual_end_date])) AS DATE) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN [actual_end_date] LIKE N'%T%'
                       OR [actual_end_date] LIKE N'%:%' THEN 1 END) AS possible_time_values
FROM raw_data.shortage_reports;

GO
SELECT COUNT(*) AS non_midnight_values
FROM raw_data.shortage_reports
WHERE CAST(TRY_CAST([actual_end_date] AS DATETIME2) AS TIME)
      <> '00:00:00';

-- Result: same as prev 
-- Validation successful?: YES
GO

-- Column 46: [discontinuation_date]
-- Proposed type: DATE; calendar date. Check for invalid values and possible time components.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [discontinuation_date] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [discontinuation_date] IS NOT NULL
                       AND LTRIM(RTRIM([discontinuation_date])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([discontinuation_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([discontinuation_date])) AS DATE) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN [discontinuation_date] LIKE N'%T%'
                       OR [discontinuation_date] LIKE N'%:%' THEN 1 END) AS possible_time_values
FROM raw_data.shortage_reports;

GO
SELECT COUNT(*) AS non_midnight_values
FROM raw_data.shortage_reports
WHERE CAST(TRY_CAST([discontinuation_date] AS DATETIME2) AS TIME)
      <> '00:00:00';

-- Result: same as prev results
-- Validation successful?: YES
GO

-- Column 47: [anticipated_discontinuation_date]
-- Proposed type: DATE; calendar date. Check for invalid values and possible time components.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [anticipated_discontinuation_date] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [anticipated_discontinuation_date] IS NOT NULL
                       AND LTRIM(RTRIM([anticipated_discontinuation_date])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([anticipated_discontinuation_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([anticipated_discontinuation_date])) AS DATE) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN [anticipated_discontinuation_date] LIKE N'%T%'
                       OR [anticipated_discontinuation_date] LIKE N'%:%' THEN 1 END) AS possible_time_values
FROM raw_data.shortage_reports;

GO
SELECT COUNT(*) AS non_midnight_values
FROM raw_data.shortage_reports
WHERE CAST(TRY_CAST([anticipated_discontinuation_date] AS DATETIME2) AS TIME)
      <> '00:00:00';
-- Result: same as prev
-- Validation successful?: YES

GO

-- Column 48: [decision_reversal]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [decision_reversal]
FROM raw_data.shortage_reports
WHERE [decision_reversal] IS NOT NULL
  AND (LTRIM(RTRIM([decision_reversal])) = N''
       OR UPPER(LTRIM(RTRIM([decision_reversal]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([decision_reversal])), N'') AS BIT) IS NULL);
-- Result: no rows returned, no invalid boolean values detected
-- Validation successful?:YES
GO

-- Column 50: [shortage_reason.en_reason]
-- Proposed type: NVARCHAR(100); short reason category.
SELECT MAX(LEN([shortage_reason.en_reason])) AS max_length,
       MAX(DATALENGTH([shortage_reason.en_reason]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 68
-- Validation successful?: YES
GO

-- Column 53: [en_supply_disruption_mitigation]
-- Proposed type: NVARCHAR(1000); free text may be long.
SELECT MAX(LEN([en_supply_disruption_mitigation])) AS max_length,
       MAX(DATALENGTH([en_supply_disruption_mitigation]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 541
-- Validation successful?: YES
GO

-- Column 55: [en_discontinuation_comments]
-- Proposed type: NVARCHAR(1000); free text may be long.
SELECT MAX(LEN([en_discontinuation_comments])) AS max_length,
       MAX(DATALENGTH([en_discontinuation_comments]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 857
-- Validation successful?: YES
GO

-- Column 58: [discontinuance_reason.en_reason]
-- Proposed type: NVARCHAR(50); short reason category.
SELECT MAX(LEN([discontinuance_reason.en_reason])) AS max_length,
       MAX(DATALENGTH([discontinuance_reason.en_reason]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 35
-- Validation successful?: YES
GO

-- Column 61: [updated_date]
-- Proposed type: DATETIMEOFFSET(7) if timezone offsets are present; otherwise consider DATETIME2(7).
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [updated_date] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [updated_date] IS NOT NULL
                       AND LTRIM(RTRIM([updated_date])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([updated_date])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([updated_date])) AS DATETIMEOFFSET(7)) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([updated_date])), N'') IS NOT NULL
                       AND LTRIM(RTRIM([updated_date])) NOT LIKE N'%Z'
                       AND LTRIM(RTRIM([updated_date])) NOT LIKE N'%+__:__'
                       AND LTRIM(RTRIM([updated_date])) NOT LIKE N'%-__:__'
                  THEN 1 END) AS values_without_offset
FROM raw_data.shortage_reports;
-- Result: no null blank or conversion failure. All 30203 values are missing their original UTC offset. AS establishe earlier, will need to recover original timestamp in next folder
-- Validation successful?: PENDING
GO

-- Column 62: [status]
-- Proposed type: NVARCHAR(50); short status category.
SELECT MAX(LEN([status])) AS max_length,
       MAX(DATALENGTH([status]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 20
-- Validation successful?: YES
GO

-- Column 63: [en_comments]
-- Proposed type: NVARCHAR(MAX); free text may be long.
SELECT MAX(LEN([en_comments])) AS max_length,
       MAX(DATALENGTH([en_comments]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 1730
-- Validation successful?: YES
GO

-- Column 65: [hc_en_comments]
-- Proposed type: NVARCHAR(500); free text may be long.
SELECT MAX(LEN([hc_en_comments])) AS max_length,
       MAX(DATALENGTH([hc_en_comments]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 200
-- Validation successful?: YES
GO

-- Column 67: [en_drug_brand_name]
-- Proposed type: NVARCHAR(150); medication brand name.
SELECT MAX(LEN([en_drug_brand_name])) AS max_length,
       MAX(DATALENGTH([en_drug_brand_name]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 106
-- Validation successful?: YES
GO

-- Column 68: [en_drug_common_name]
-- Proposed type: NVARCHAR(255); medication common name.
SELECT MAX(LEN([en_drug_common_name])) AS max_length,
       MAX(DATALENGTH([en_drug_common_name]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 185
-- Validation successful?: YES
GO

-- Column 71: [en_ingredients]
-- Proposed type: NVARCHAR(MAX); ingredient descriptions may be long.
SELECT MAX(LEN([en_ingredients])) AS max_length,
       MAX(DATALENGTH([en_ingredients]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 946
-- Validation successful?: YES
GO

-- Column 73: [drug_strength]
-- Proposed type: NVARCHAR(500); preserve formatted strength values and any units.
SELECT MAX(LEN([drug_strength])) AS max_length,
       MAX(DATALENGTH([drug_strength]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 264
-- Validation successful?: YES
GO

-- Column 74: [drug_dosage_form]
-- Proposed type: NVARCHAR(100); dosage-form category.
SELECT MAX(LEN([drug_dosage_form])) AS max_length,
       MAX(DATALENGTH([drug_dosage_form]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 72
-- Validation successful?: YES
GO

-- Column 76: [drug_route]
-- Proposed type: NVARCHAR(255); route category.
SELECT MAX(LEN([drug_route])) AS max_length,
       MAX(DATALENGTH([drug_route]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 164
-- Validation successful?: YES
GO

-- Column 78: [drug_package_quantity]
-- Proposed type: NVARCHAR(255), provisional; allows fractional quantities.

SELECT MAX(LEN([drug_package_quantity])) AS max_length,
       MAX(DATALENGTH([drug_package_quantity]) / 2) AS max_stored_characters
FROM raw_data.shortage_reports;
-- Result: 167
-- Validation successful?: YES
GO

-- Column 79: [resolved]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [resolved]
FROM raw_data.shortage_reports
WHERE [resolved] IS NOT NULL
  AND (LTRIM(RTRIM([resolved])) = N''
       OR UPPER(LTRIM(RTRIM([resolved]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([resolved])), N'') AS BIT) IS NULL);
-- Result: 0 results returned
-- Validation successful?: YES
GO

-- Column 80: [avoided]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [avoided]
FROM raw_data.shortage_reports
WHERE [avoided] IS NOT NULL
  AND (LTRIM(RTRIM([avoided])) = N''
       OR UPPER(LTRIM(RTRIM([avoided]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([avoided])), N'') AS BIT) IS NULL);
-- Result: 0 rows returned
-- Validation successful?: YES
GO

-- Column 81: [advance]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [advance]
FROM raw_data.shortage_reports
WHERE [advance] IS NOT NULL
  AND (LTRIM(RTRIM([advance])) = N''
       OR UPPER(LTRIM(RTRIM([advance]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([advance])), N'') AS BIT) IS NULL);
-- Result: 0 rows returned
-- Validation successful?: YES
GO

-- Column 82: [late_submission]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [late_submission]
FROM raw_data.shortage_reports
WHERE [late_submission] IS NOT NULL
  AND (LTRIM(RTRIM([late_submission])) = N''
       OR UPPER(LTRIM(RTRIM([late_submission]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([late_submission])), N'') AS BIT) IS NULL);
-- Result: 0
-- Validation successful?: YES
GO

-- Column 83: [shortage_duplicated]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [shortage_duplicated]
FROM raw_data.shortage_reports
WHERE [shortage_duplicated] IS NOT NULL
  AND (LTRIM(RTRIM([shortage_duplicated])) = N''
       OR UPPER(LTRIM(RTRIM([shortage_duplicated]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([shortage_duplicated])), N'') AS BIT) IS NULL);
-- Result: 0
-- Validation successful?: YES
GO

-- Column 84: [discontinuance_duplicated]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [discontinuance_duplicated]
FROM raw_data.shortage_reports
WHERE [discontinuance_duplicated] IS NOT NULL
  AND (LTRIM(RTRIM([discontinuance_duplicated])) = N''
       OR UPPER(LTRIM(RTRIM([discontinuance_duplicated]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([discontinuance_duplicated])), N'') AS BIT) IS NULL);
-- Result: 0
-- Validation successful?: YES
GO

-- Column 86: [discontinuation_duplication]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [discontinuation_duplication]
FROM raw_data.shortage_reports
WHERE [discontinuation_duplication] IS NOT NULL
  AND (LTRIM(RTRIM([discontinuation_duplication])) = N''
       OR UPPER(LTRIM(RTRIM([discontinuation_duplication]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([discontinuation_duplication])), N'') AS BIT) IS NULL);
-- Result: 0
-- Validation successful?: YeES
GO

-- Column 87: [shortage_duplication]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [shortage_duplication]
FROM raw_data.shortage_reports
WHERE [shortage_duplication] IS NOT NULL
  AND (LTRIM(RTRIM([shortage_duplication])) = N''
       OR UPPER(LTRIM(RTRIM([shortage_duplication]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([shortage_duplication])), N'') AS BIT) IS NULL);
-- Result: 0
-- Validation successful?: YES
GO

-- Column 94: [tier_3]
-- Proposed type: BIT; accept only TRUE, FALSE, or NULL before conversion.
SELECT DISTINCT [tier_3]
FROM raw_data.shortage_reports
WHERE [tier_3] IS NOT NULL
  AND (LTRIM(RTRIM([tier_3])) = N''
       OR UPPER(LTRIM(RTRIM([tier_3]))) NOT IN (N'TRUE', N'FALSE')
       OR TRY_CAST(NULLIF(LTRIM(RTRIM([tier_3])), N'') AS BIT) IS NULL);
-- Result: 0
-- Validation successful?: YES
GO

-- DRUG_INGREDIENTS: retained columns in original column-number order

-- Column 1: [drug_id]
-- Proposed type: INT; numeric drug identifier. Check range and leading zeros before conversion.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug_id] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug_id] IS NOT NULL AND LTRIM(RTRIM([drug_id])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug_id])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug_id])) AS INT) IS NULL THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug_id])), N'') AS INT) IS NOT NULL
                       AND LEN(LTRIM(RTRIM([drug_id]))) > 1
                       AND LEFT(LTRIM(RTRIM([drug_id])), 1) = N'0' THEN 1 END) AS leading_zero_values
FROM raw_data.drug_ingredients;
-- Result: all rows accounted for, no null values, no blank count, no conversion failures, no leading 0 lost
-- Validation successful?: YES
GO

-- Column 2: [drug_drug_ingredients_id]
-- Proposed type: INT; numeric association identifier. Check range and leading zeros.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug_drug_ingredients_id] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug_drug_ingredients_id] IS NOT NULL
                       AND LTRIM(RTRIM([drug_drug_ingredients_id])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug_drug_ingredients_id])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug_drug_ingredients_id])) AS INT) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug_drug_ingredients_id])), N'') AS INT) IS NOT NULL
                       AND LEN(LTRIM(RTRIM([drug_drug_ingredients_id]))) > 1
                       AND LEFT(LTRIM(RTRIM([drug_drug_ingredients_id])), 1) = N'0'
                  THEN 1 END) AS leading_zero_values
FROM raw_data.drug_ingredients;
-- Result: 13 null values as expected in file 04. Not conversion failure, no blanks, no leading 0 lost
-- Validation successful?: YES
GO

-- Column 3: [drug_drug_ingredients_ingredient_id]
-- Proposed type: INT; numeric ingredient identifier. Check range and leading zeros.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug_drug_ingredients_ingredient_id] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug_drug_ingredients_ingredient_id] IS NOT NULL
                       AND LTRIM(RTRIM([drug_drug_ingredients_ingredient_id])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug_drug_ingredients_ingredient_id])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug_drug_ingredients_ingredient_id])) AS INT) IS NULL
                  THEN 1 END) AS conversion_failures,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug_drug_ingredients_ingredient_id])), N'') AS INT) IS NOT NULL
                       AND LEN(LTRIM(RTRIM([drug_drug_ingredients_ingredient_id]))) > 1
                       AND LEFT(LTRIM(RTRIM([drug_drug_ingredients_ingredient_id])), 1) = N'0'
                  THEN 1 END) AS leading_zero_values
FROM raw_data.drug_ingredients;
-- Result: 13 null values as expected in file 04. Not conversion failure, no blanks, no leading 0 lost
-- Validation successful?: YES
GO

-- Column 5: [drug_drug_ingredients_ingredient_en_name]
-- Proposed type: NVARCHAR(150); ingredient name.
SELECT MAX(LEN([drug_drug_ingredients_ingredient_en_name])) AS max_length,
       MAX(DATALENGTH([drug_drug_ingredients_ingredient_en_name]) / 2) AS max_stored_characters
FROM raw_data.drug_ingredients;
-- Result: 80
-- Validation successful?: YES
GO

-- Column 8: [drug_drug_ingredients_strength]
-- Proposed type: DECIMAL(18,6), provisional; permits fractional strength values.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug_drug_ingredients_strength] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug_drug_ingredients_strength] IS NOT NULL
                       AND LTRIM(RTRIM([drug_drug_ingredients_strength])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug_drug_ingredients_strength])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug_drug_ingredients_strength])) AS DECIMAL(18,6)) IS NULL
                  THEN 1 END) AS conversion_failures_or_overflow,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug_drug_ingredients_strength])), N'') AS DECIMAL(38,18))
                       <> TRY_CAST(NULLIF(LTRIM(RTRIM([drug_drug_ingredients_strength])), N'') AS DECIMAL(18,6))
                  THEN 1 END) AS possible_rounding
FROM raw_data.drug_ingredients;
-- Result:  13 null values as expected in file 04. Not conversion failure, no blanks, no leading 0 lost
-- Validation successful?: YES
GO

-- Column 9: [drug_drug_ingredients_strength_unit]
-- Proposed type: NVARCHAR(25); unit label may use non-ASCII text.
SELECT MAX(LEN([drug_drug_ingredients_strength_unit])) AS max_length,
       MAX(DATALENGTH([drug_drug_ingredients_strength_unit]) / 2) AS max_stored_characters
FROM raw_data.drug_ingredients;
-- Result: 12
-- Validation successful?: YES
GO

-- Column 11: [drug_drug_ingredients_dosage_value]
-- Proposed type: DECIMAL(18,6), provisional; permits fractional dosage values.
SELECT COUNT(*) AS row_count,
       COUNT(CASE WHEN [drug_drug_ingredients_dosage_value] IS NULL THEN 1 END) AS null_count,
       COUNT(CASE WHEN [drug_drug_ingredients_dosage_value] IS NOT NULL
                       AND LTRIM(RTRIM([drug_drug_ingredients_dosage_value])) = N'' THEN 1 END) AS blank_count,
       COUNT(CASE WHEN NULLIF(LTRIM(RTRIM([drug_drug_ingredients_dosage_value])), N'') IS NOT NULL
                       AND TRY_CAST(LTRIM(RTRIM([drug_drug_ingredients_dosage_value])) AS DECIMAL(18,6)) IS NULL
                  THEN 1 END) AS conversion_failures_or_overflow,
       COUNT(CASE WHEN TRY_CAST(NULLIF(LTRIM(RTRIM([drug_drug_ingredients_dosage_value])), N'') AS DECIMAL(38,18))
                       <> TRY_CAST(NULLIF(LTRIM(RTRIM([drug_drug_ingredients_dosage_value])), N'') AS DECIMAL(18,6))
                  THEN 1 END) AS possible_rounding
FROM raw_data.drug_ingredients;
-- Result: 0 blanks, conversion, or possible rounding/leading 0
-- Validation successful?: YES
GO

-- Column 12: [drug_drug_ingredients_dosage_unit]
-- Proposed type: NVARCHAR(25); unit label may use non-ASCII text.
SELECT MAX(LEN([drug_drug_ingredients_dosage_unit])) AS max_length,
       MAX(DATALENGTH([drug_drug_ingredients_dosage_unit]) / 2) AS max_stored_characters
FROM raw_data.drug_ingredients;
-- Result: 9
-- Validation successful?: YES
GO
