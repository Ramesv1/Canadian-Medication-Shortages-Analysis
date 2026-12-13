/*
Creating a dedicated database to store and manage
medication shortage data.

DDL (Data Definition Language) statements define or modify database
objects such as databases and tables. CREATE DATABASE is a DDL statement.
*/

-- Create the database.
/*GO statement was added because without it, the serve was attempting
to run the USE statement before the database was created, resulting in an error.
With the GO statement, the server will wait until the database is created before running the USE statement.
One other issue is re-executing the script will attempt to create the database, so adding IS nulll checks if the database doesn't exsit. If the code inside
the BEGIN and END statement does not exisit, it will exectute
*/
IF DB_ID('MedicationShortagesCanada') IS NULL
BEGIN
    CREATE DATABASE MedicationShortagesCanada;
END;
GO
-- Switch the active database to this database so subsequent SQL statements 
--are run here.
USE MedicationShortagesCanada;
GO
-- Verify the database is active.
SELECT DB_NAME() AS ActiveDatabase;
GO
-- Create a container to store medication shortage data. This would be the original data. I'll later create a table to store the cleaned data. The cleaned data will be used for analysis and reporting.
--but re-executing this query will attempt to create the schema again but it won't work because it already exisits. Same logic as before, add IF NULL, Begin and End
IF SCHEMA_ID('raw_data') IS NULL
BEGIN
    EXEC('CREATE SCHEMA raw_data');
END;
GO
--veryfying that the schema was created successfully.
SELECT name
FROM sys.schemas
WHERE name = 'raw_data';
