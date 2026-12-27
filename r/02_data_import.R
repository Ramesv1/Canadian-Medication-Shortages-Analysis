# retreive all the records from the 3 tables/dataset created
# dim will output rows X columns
shortage_reports <- dbGetQuery(con, "SELECT * FROM clean_data.shortage_reports")
dim(shortage_reports)

drug_ingredients <- dbGetQuery(con, "SELECT * FROM clean_data.drug_ingredients")
dim(drug_ingredients)

report_ingredients <- dbGetQuery(con, "SELECT * FROM analytical_data.vw_report_ingredients")
dim(report_ingredients)

#review each table to ensure the records were retreived
#review the data structure for shortage_reports
str(shortage_reports)
#count the unique values for specific entries
length(unique(shortage_reports$id))
length(unique(shortage_reports$drug.id))
#check for duplicates, expected answer is 0
sum(duplicated(shortage_reports$id))
sum(duplicated(shortage_reports$drug.id))
#check mising values, expected answer is 0
sum(is.na(shortage_reports$id))
sum(is.na(shortage_reports$drug.id))

str(drug_ingredients)
length(unique(drug_ingredients$drug_id))
#must use na.omit because in R, the cout distinct includes NA as a distinct value, so the number count goes up by one
#unique nonmissing ingredient associatation IDs
length(unique(na.omit(drug_ingredients$drug_drug_ingredients_id)))
#unique nonmissing active ingredients IDs
length(unique(na.omit(drug_ingredients$drug_drug_ingredients_ingredient_id)))
sum(is.na(drug_ingredients$drug_drug_ingredients_id))
sum(is.na(drug_ingredients$drug_drug_ingredients_ingredient_id))

#setdiff means returns values that exist in x, but not y
#make sure that drug_ids were accounted for in both tables
length(setdiff(shortage_reports$drug.id, drug_ingredients$drug_id))

#same validation checks for report_ingredients table
str(report_ingredients)
length(unique(report_ingredients$id))
length(unique(report_ingredients$drug.id))
length(unique(na.omit(report_ingredients$drug_drug_ingredients_id)))
length(unique(na.omit(report_ingredients$drug_drug_ingredients_ingredient_id)))
