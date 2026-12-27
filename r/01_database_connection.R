# connect the R studio library to the SQL server for stats analysis
library(DBI)
library(odbc)
con <- dbConnect(
    odbc(),
    Driver = "ODBC Driver 18 for SQL Server",
    Server = "The-Dream-PC",
    Database = "MedicationShortagesCanada",
    Trusted_Connection = "Yes",
    Encrypt = "no",
    TrustServerCertificate = "yes"
) 
# run this to check if it worked, TRUE
dbIsValid(con)