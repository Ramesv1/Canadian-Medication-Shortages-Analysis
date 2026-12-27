# Now that validation is complete, its time to start establishing a criteria/eligibility
# Starting with frequency distribution for the different report types(shortage, discontinued, etc.) Which one of the report types are relevant to the research question
#Which medication charactertics are associated with recurring or prolonged drug shortages in Canada, and how can these patterns help identify medications that may rquire closer supply monitoring
# First exclusion - types of reports to analyze? Shortages, not discontinuations

#table() counts occcurrences in each distinct category
#useNA="ifANY" includes missing values if any exists
table(shortage_reports$type.label, useNA = "ifany")


round(prop.table(table(shortage_reports$type.label, useNA = "ifany")) * 100, 2)
# The answer returned was 3527 discontinuance, 26676 shortages
# that means approx 88.32% of original dataset belongs to shortage reports. Exluding discontinuation reportsd would reduce the dataset by 3,527 records
# for the purpose of the research question, I will exclude it. So a new dataframe now will only preserve the shortage reports. subset (old, paramater keeping)

eligible_reports <- subset(shortage_reports, type.label == "shortage")
dim(eligible_reports)

# Second exlusion - Did shortages occur? Establish by status. Keep confirmed, and resolved shortages only. 
#Next is to investiage the shortage label reports. Specifically status. Some companies reported anticipated shortages but that doesn't necessarily mean if that's happended yet or not. We can verify that with status label
round(prop.table(table(eligible_reports$status, useNA = "ifany")) * 100, 2)
#avoided shortages and anticipated shortages make up 2.89% that can be excluded. 

#c() combines. Create a vector that creates multiple vectors
#%in% checks where a value exists whin a collection values. For this case, active confirmed and resolved are values that exisit within status
confirmed_reports <- subset (eligible_reports, status %in% c("active_confirmed", "resolved"))
dim(confirmed_reports)

# Exlusion # 3 - study period. For the purposes of the study, the shortage period will be limited to the onset of shortages that occured during the period during 2024 and 2025, excluding any shortages that started before or after
table(format(confirmed_reports$actual_start_date, "%Y"), useNA = "ifany")
# for the 2024-2025 period, that is 4,688 shortages that started during this period

study_reports <-subset (confirmed_reports, actual_start_date >= as.Date("2024-01-01") & actual_start_date <= as.Date("2025-12-31"))
dim(study_reports)
#verify the shortage start dates fall within 2024 to end of 2025
range(study_reports$actual_start_date)