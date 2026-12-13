USE MedicationShortagesCanada;
GO
--empyt table has been creaated, I can use BULK Insert to import the CSV records into their rspective columns.
--syntax: BULK INSERT [schema_name].[table_name] FROM 'CSV_file_path'
-- WITH CHOSE THE FORMAT, FIRSTROW, FIELDTERMINATOR, ROWTERMINATOR, CODEPAGE
--665001 is the code page for UTF-8 encoding. This is important because the CSV file may contain special characters that need to be properly interpreted during the import process.
IF NOT EXISTS (SELECT 1 FROM [raw_data].[shortage_reports])
BEGIN
    BULK INSERT [raw_data].[shortage_reports]
    FROM 'C:\SQLData\Shortage_Reports.csv'
    WITH (
        FORMAT = 'CSV',
        FIRSTROW = 2,
        FIELDTERMINATOR = ',',
        ROWTERMINATOR = '\n',
        CODEPAGE = '65001'
    );
END;

--exec statemeent was to rename to lower case for consistency. Next alterting the schema becaue the import wizard created the table in the dbo schema, but I want it in the raw_data schema that I created
--dbo is automatically created by SQL server, but I want to keep all the raw data in the raw_data schema. After it's done, I'll comment out the line so that it doesn't run again, but for educational purposes, I will leave it in the code for now.

/*EXEC sp_rename 'dbo.Drug_Ingredients', 'drug_ingredients', 'OBJECT';
ALTER SCHEMA [raw_data] 
TRANSFER dbo.drug_ingredients;
*/