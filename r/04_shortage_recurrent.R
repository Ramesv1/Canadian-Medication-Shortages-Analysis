# shortages could be a reccuring or isolated/onetime occurence. For the study, I'm going to identify and distinguish  which medications during the reporting period have one of the types of occurences
# The reccuring shortages and comparing to isolated might help with understanding characteristics associated with peristent supply vunerabilites

# First is to consider which identifier would be repeating. Report ID is unique, but drug ID and DIN are both possibly recurring because you can have more than one drug brough up again
# how do I identify thge same pharmaceutical product across reports?

# output: 8,099 distinct drug ID-DIN combination
drug_din_pairs <- unique(confirmed_reports[c("drug.id", "din")])
dim(drug_din_pairs)

# number of unique drug IDs - 8099. No drug ID appears more than once
length(unique(drug_din_pairs$drug.id))

#number of unique non=missing DINs -8090. Possibly some DINs appear more than once
length(unique(na.omit(drug_din_pairs$din)))

# Number of missing DINs - 3. That leaves 8096, or 6 additional DIn occurences that needed to be accounted for. Drug ID could have multiple DIN. So many to one relationship
sum(is.na(drug_din_pairs$din))

#run a script to see DINs that appear more than once in the pair - there are 6 DINs asssociated to 2 distinct drug ID each. Ex. drug A + drug B -> din#1    drug c + drug d -> din#2, etc.
din_frequency <- table(drug_din_pairs$din)
din_frequency[din_frequency>1]

# we can check the 12 drug_ids involved now. This will extract the identified headers (DIN)
shared_dins <- names(din_frequency[din_frequency >1])

# create a new subset that will only have the 6 identified DIN along with its pair
shared_drugs <- subset(drug_din_pairs, din %in% shared_dins)
shared_drugs

shared_drugs <- shared_drugs[order(shared_drugs$din),]
print(shared_drugs, row.names = FALSE)
View(shared_drugs)

# we know the pairs, but is it the same product? I could check the characteristics of each din/
shared_drug_details <- unique(subset(
    confirmed_reports,
    din %in% shared_dins,
    select = c(
        drug.id,
        din,
        drug.brand_name,
        drug.company.name,
        en_ingredients,
        drug_strength,
        drug_dosage_form,
        drug_route
    )
))

shared_drug_details <- shared_drug_details[order(shared_drug_details$din), ]

View(shared_drug_details)
# in the output, there were 4 different drug brand name. However for the drug brand ropivacaine hydrchlordige injection, there were 3 different drug strenghts, each had a unique DIN.  
#So 3 + remaining 3 brands give the 6  DIN identified.
# The comparison of the characteristics show that the drug IDs represent the same pharamacutical products. If we group shortages by Drug ID, shortages belonging to the same medication might be counted seperatately
# for ex: drug ID 100           DIN 1234     Shortage Date - 2024
#         drug ID 200           DIN 1234     Shotage Date - 2025
# If I determine the shortage reccurence by drug ID,, then the answer is no
# If I determine the shortage reccurence by DIN the answer would be yes
# from the output, DIN would be appropraite identifier for recurrence than drug ID at the pharmaceutical product level because I've established that grouping by DIN would count for shortage episdes
#associated with the same pharmaceutical product

# final check is the missing values
missing_dins <- subset(drug_din_pairs, is.na(din))
print(missing_dins, row.names = FALSE)

# do these missing values fall within the reporting date that is being selected - NO
missing_din_study <- subset(study_reports, is.na(din))
dim(missing_din_study)

# -----------------------------------------------------------------------------------------------------------------------------------------------------------
# Next part is determining whether reports represent seperate shortages or a continous one , both,  or neither. Example, a shortage could have been reported twice but the second reported shortage could
# date could overlap with the first shortage that is curently ongoing
# | ----------------------------------|
#               | --------------------------------|

# ! - NOT
# is.na - NOT missing
# alltogether identify DIN that are not missing
# that has a start date that is not missing
# that does not go past the end of 2025/historicial reported shortages
recurrence_reports <- subset (confirmed_reports, 
                              !is.na(din) &
                              !is.na (actual_start_date) &
                              actual_start_date <= as.Date("2025-12-31")
)
dim(recurrence_reports)
# output was 22,182 reports available with a DIN for recurrence analysis
# we've already established 4,688 study reports from 2024-2025. So there is 17,494 historial reports before 2024. Now to investigate whether the DINS appearing in the study time also appear in the historial reports
# there's also the possibility that 22,182 reports contain DIN that exlucsivly only occured in the study period
# Investigate identical shortage periods. Distinguish seperate episodes from multiple reports describing continious shortages
# create a subset that also contains the end date to check for the overlap

recurrence_reports_with_complete_dates <- subset(recurrence_reports,
                                                 !is.na(actual_end_date)
)
dim(recurrence_reports_with_complete_dates)
# 21,137 reports with both a start and end date present. That means there are 1045 reports without an actual end date
#next is to check how many reports share an identidcal combination of din, actual start date, and actual end date
# why? because if two reports concern the same procudt and have identical start and end datss, could inflate the the recurrence measure

sum(duplicated(recurrence_reports_with_complete_dates[c(
                                        "din",
                                        "actual_start_date",
                                        "actual_end_date"
)]))
#442 additional occurences of repeated DIN numbers with same start and end date. Now to investigate how many reports in total are involved in it, because duplicatre does not account for the first occurence
# store the comparison columns first
shortage_period_keys <- recurrence_reports_with_complete_dates[c(
    "din",
    "actual_start_date",
    "actual_end_date"
)]
# create a dataframe that has all the reports invovled in the indentical shortage period
reports_with_identical_periods <- recurrence_reports_with_complete_dates[
    duplicated(shortage_period_keys) |
    duplicated(shortage_period_keys, fromLast = TRUE),
]
dim(reports_with_identical_periods)
# Output was 846. That means there are total of 846 reports involved in the repeat. There were 442 of those that were repeated occurences. That leaves 404 distinct DIN shortage periods
# now to view the reports
identical_period_details <- reports_with_identical_periods[c(
    "id",
    "drug.id",
    "din",
    "actual_start_date",
    "actual_end_date",
    "shortage_reason.en_reason",
    "drug_package_quantity"
)]

identical_period_details <- identical_period_details[
    order(
        identical_period_details$din,
        identical_period_details$actual_start_date,
        identical_period_details$actual_end_date
    ),
]
View(identical_period_details)
# just from the first 50 observations, I had seen that the DIN, start date and end date were being repeated because it differed by the package quantity(100, 1000, 250mL, etc.)
# there was also examples of same DIN, same start date, same end date, but the report ID was different
#Since DIN is the primary identifier, simultaneous shortages of different packages should not be counted as recurring shortages because it's stil the one product being affected
# start with investiageing how many reports involve the same DIN but repeated because of package quantity
#aggregate() exactly like SQL, group records and do calculations per group
package_quantity_counts <- aggregate(
    x = identical_period_details["drug_package_quantity"],
    by = identical_period_details[c(
        "din",
        "actual_start_date",
        "actual_end_date"
    )],
    FUN = function(x) length(unique(na.omit(x)))
)

dim(package_quantity_counts)

table(package_quantity_counts$drug_package_quantity)
# the main finding that for the same DIN, start and end date groups, 379 of them contain different package quantity. Only 25 groups make up one distinct recorded package quantity. 
#That's about 93.81% of repeated shortage period groups with differences in recorded package qunitity

#  could also be repeated shortage defined by the shortage reason. Column name shortage_reason.en_reason
shortage_reason_count <- aggregate(
    x = identical_period_details["shortage_reason.en_reason"],
    by = identical_period_details[c(
        "din",
        "actual_start_date",
        "actual_end_date"
    )],
    FUN = function(x) length(unique(na.omit(x)))
)


table(shortage_reason_count$shortage_reason.en_reason)
# of the 404 groups sharing the same DIN, start and end date, 391 have one distinct reported reason, and 12 have two different reported reasons
# check same idea but for drug ID
drug_id_counts <- aggregate(
    x = identical_period_details["drug.id"],
    by = identical_period_details[c(
        "din",
        "actual_start_date",
        "actual_end_date"
    )],
    FUN = function(x) length(unique(na.omit(x)))
)

table(drug_id_counts$drug.id)
#output was 0
#to summarize 379 groups have different package quanity, 13 different shortage reasons, and 0 drug ID groups with different values. 
# All in all, the shortages affecting different package quanity of the SAME DIN during an indetical period will be treated as one shorage period

#----------------------------------------------------------------------------------------------------------------------------------------------------------------------
#NEXT MAJOR PART is identifying the overlapping shortage periods
#first display the distinct complete shortage periods
distinct_complete_shortage_periods <- unique(shortage_period_keys)
dim(distinct_complete_shortage_periods)

#would also verify if end dates occur before start dates, could use a  equality function and count it. 
sum(
    distinct_complete_shortage_periods$actual_end_date <
    distinct_complete_shortage_periods$actual_start_date
)
# The output was 6, which needs to be reviewed
invalid_shortage_dates <- subset(
    recurrence_reports_with_complete_dates,
    actual_end_date < actual_start_date,
    select = c(
        id,
        din,
        drug.brand_name,
        status,
        actual_start_date,
        actual_end_date,
        anticipated_start_date,
        estimated_end_date
    )
)

View(invalid_shortage_dates)
# The 6 reports shortages began before the intended study period
# It seems like the actual end dates are estimated, as the status shows resolved for all 6
# for complete-data overlap analysis, the 6 reports will be excluded

valid_complete_shortage_periods <- subset(
    distinct_complete_shortage_periods,
    actual_end_date >= actual_start_date
)

dim(valid_complete_shortage_periods)
# That makes 20,689 distinct, chronological valid shortage periods
#To identify the shortages, I could order it by DIN first to list all the repeated DINs, then my start date, then end date

sorted_shortage_periods <- valid_complete_shortage_periods[
    order(
        valid_complete_shortage_periods$din,
        valid_complete_shortage_periods$actual_start_date,
        valid_complete_shortage_periods$actual_end_date
    ),
]

head(sorted_shortage_periods)
# from this output, a good example is DIN 00001732. It's repeated 3 times, with different start dates, but the  first end date overlaps with second end date, while the 3rd entry is seperate.
# So to identify the overlap, I could compare the start date against the LATEST end date of all the preceding shortages belonging to the same DIN
#some new syntax
#cummax() - keeps track of the highest value encountered so far
# ave(values, din, FUN=cummax) - applies a function seperate within each group while retiaing the rows. I don't want to a running max calculation for every medication, only for each respective DIN
#as numeric converts dates into numbers. Cummax wil only work if it's in numerical value. But the whole thing is wrapped in as date to convert it back
#origin specifies the starting reference date, for R that would be Jan 1st 1970
# start with creating a running end_date 
sorted_shortage_periods$running_end_date <- as.Date(
    ave(
        as.numeric(sorted_shortage_periods$actual_end_date),
        sorted_shortage_periods$din,
        FUN = cummax
    ),
    origin = "1970-01-01"
)
head(sorted_shortage_periods, 6)
# I realized that the first entry of the DIN shows the first running_end date. but I'm going to make the first entry N/A because there isn't a previous
#inserts nA at the beginning and shifts the running end dats down one position within each DIN c(NA_real_, head(x, -1))
sorted_shortage_periods$previous_end_date <- as.Date(
    ave(
        as.numeric(sorted_shortage_periods$running_end_date),
        sorted_shortage_periods$din,
        FUN = function(x) c(NA_real_, head(x, -1))
    ),
    origin = "1970-01-01"
)

head(sorted_shortage_periods, 6)

#Now I could run a script that will compare the actual start date to the previous end date
# it will return true if the shortage starts before the previous shortage ends
# it will return true if the current shortage occurs entirely within the previous shortage period
# will return false if the current shortage starts after the previous shortage ends

# conditions are 1) previous shortage period must exist to be counted
# 2) the current shortage must begin begin on or before the previous shortage ends. So compare the start date of the new shortage report to to end date of the previous report will determine overlap
sorted_shortage_periods$overlaps_previous_period <-
    !is.na(sorted_shortage_periods$previous_end_date) &
    sorted_shortage_periods$actual_start_date <=
    sorted_shortage_periods$previous_end_date

table(sorted_shortage_periods$overlaps_previous_period)
# 2,315 DINs have overlapping preceding shortage periods  
# now would be to grup the overlaps. 
# the idea is assigning a number. 1 if a shortage period begins/no overlap - FALSE, 0 when the existing shortage continues, overlap - TRUE
# when the episode number between two is the same it is grouped. If the episode number is not, it is in a seperate group
# ex period 1 - overlap = False, 1, so current episode is 1. period 2 - TRUE overlap - 0. So previous episode 1+0 =1 Period 1 and 2 have the same episode so grouped together
# period 3 - overlap = FALSE, assign 1. So running count is 1+0+1=2. number is 2, which is different from the count at period 1 and period 2, so it will be in its own group
sorted_shortage_periods$new_period_flag <- ifelse(
    sorted_shortage_periods$overlaps_previous_period == TRUE,
    0,
    1
)
sorted_shortage_periods$period_number <- ave(
    sorted_shortage_periods$new_period_flag,
    sorted_shortage_periods$din,
    FUN = cumsum
)

View(sorted_shortage_periods)
#now to identify the earliest start date - min
period_start_dates <- aggregate(
    x = sorted_shortage_periods["actual_start_date"],
    by = sorted_shortage_periods[c("din", "period_number")],
    FUN = min
)
dim(period_start_dates)
View(period_start_dates)

#same process for latest end date - max
period_end_dates <- aggregate(
    x = sorted_shortage_periods["actual_end_date"],
    by = sorted_shortage_periods[c("din", "period_number")],
    FUN = max
)
dim(period_end_dates)
View(period_end_dates)

#merge the results into a single dataframe
non_overlapping_shortage_periods <- merge(
    period_start_dates,
    period_end_dates,
    by = c("din", "period_number")
)
dim(non_overlapping_shortage_periods)
View(non_overlapping_shortage_periods)
#summary up until thispoint
# confirmed reports available for reccurence analysis 22,182
# reports with completed dates 21,137
# distinct reported date interals - 20,695
# valid date intervals - 20,689
# non-overlapping shortage periods - 18,374  

# forgot to check whether the missing end dates represent ongoing shortages or incomplete reportings
reports_with_missing_end_dates <- subset(
    recurrence_reports,
    is.na(actual_end_date)
)
dim(reports_with_missing_end_dates)
table(reports_with_missing_end_dates$status, useNA = "ifany")
#all 1045 with missing end dates are listed as active_confirmed, meaning it's an ongoing shortage
table(
    format(reports_with_missing_end_dates$actual_start_date, "%Y"),
    useNA = "ifany"
)
#360 reports had ongoing shortages that began in 2024-2025. 685 reports shortages began before 2024.
#Should investigate if it should be included in the analysis. Could still be an example where even a DIN had an end date once, then anew start date but the end date is now ongoing.
#SAME PROCESS AS BEFORE
#count dusplicates fo entires with the sameDIN and actual start date
sum(duplicated(reports_with_missing_end_dates[c(
    "din",
    "actual_start_date"
)]))
# count distinct
distinct_ongoing_shortage_periods <- unique(
    reports_with_missing_end_dates[c(
        "din",
        "actual_start_date"
    )]
)
dim(distinct_ongoing_shortage_periods)
#so 994 distinct combination+ 51 repeating = 1045 active shortage report
#now to check of the 994, how many belong to the same pharmacueticaproduct
ongoing_shortage_frequency <- table(
    distinct_ongoing_shortage_periods$din
)
table(ongoing_shortage_frequency)
#871 distinct products, there are 59 DINs that have multiple shortage start dates
multiple_ongoing_dins <- names(
    ongoing_shortage_frequency[ongoing_shortage_frequency > 1]
)
length(multiple_ongoing_dins)

#check the 59 dins
multiple_ongoing_shortages <- subset(
    distinct_ongoing_shortage_periods,
    din %in% multiple_ongoing_dins
)
multiple_ongoing_shortages <- multiple_ongoing_shortages[
    order(
        multiple_ongoing_shortages$din,
        multiple_ongoing_shortages$actual_start_date
    ),
]
dim(multiple_ongoing_shortages)
View(multiple_ongoing_shortages)
# 123 records involve the 59 unique DINS
# should have done this first before grouping the shortage periods, but now will attempt to incorporate ongoing shortages into exisiting shortage periods
# so the criteriais if if 1) a continuation of an exisiting shortage, overlap situation 2) a new shortage period. Same code work as before
grouped_ongoing_shortages <- aggregate(
    x = distinct_ongoing_shortage_periods["actual_start_date"],
    by = distinct_ongoing_shortage_periods["din"],
    FUN = min
)
dim(grouped_ongoing_shortages)
View(grouped_ongoing_shortages)
#now to combine it
grouped_ongoing_shortages$actual_end_date <- as.Date(NA)
combined_shortage_periods <- rbind(
    non_overlapping_shortage_periods[c(
        "din",
        "actual_start_date",
        "actual_end_date"
    )],
    grouped_ongoing_shortages
)
dim(combined_shortage_periods)

sorted_combined_shortage_periods <- combined_shortage_periods[
    order(
        combined_shortage_periods$din,
        combined_shortage_periods$actual_start_date
    ),
]
View(sorted_combined_shortage_periods)
#dataframe has been combined, now to apply same exisiting overlap method from before
# Create a temporary end date for overlap analysis
sorted_combined_shortage_periods$overlap_end_date <-
    sorted_combined_shortage_periods$actual_end_date

sorted_combined_shortage_periods$overlap_end_date[
    is.na(sorted_combined_shortage_periods$overlap_end_date)
] <- as.Date("2025-12-31")

# Calculate the running end date for each DIN
sorted_combined_shortage_periods$running_end_date <- as.Date(
    ave(
        as.numeric(sorted_combined_shortage_periods$overlap_end_date),
        sorted_combined_shortage_periods$din,
        FUN = cummax
    ),
    origin = "1970-01-01"
)

# Determine the previous running end date
sorted_combined_shortage_periods$previous_end_date <- as.Date(
    ave(
        as.numeric(sorted_combined_shortage_periods$running_end_date),
        sorted_combined_shortage_periods$din,
        FUN = function(x) c(NA_real_, head(x, -1))
    ),
    origin = "1970-01-01"
)

# Identify overlapping shortage periods
sorted_combined_shortage_periods$overlaps_previous_period <-
    !is.na(sorted_combined_shortage_periods$previous_end_date) &
    sorted_combined_shortage_periods$actual_start_date <=
    sorted_combined_shortage_periods$previous_end_date

table(sorted_combined_shortage_periods$overlaps_previous_period)

# Identify the beginning of a new shortage period
sorted_combined_shortage_periods$new_period_flag <- ifelse(
    sorted_combined_shortage_periods$overlaps_previous_period == TRUE,
    0,
    1
)
# Assign period numbers separately for each DIN
sorted_combined_shortage_periods$period_number <- ave(
    sorted_combined_shortage_periods$new_period_flag,
    sorted_combined_shortage_periods$din,
    FUN = cumsum
)
# Determine the earliest start date for each shortage period
combined_period_start_dates <- aggregate(
    x = sorted_combined_shortage_periods["actual_start_date"],
    by = sorted_combined_shortage_periods[c("din", "period_number")],
    FUN = min
)
# Determine the end date while preserving ongoing shortages
combined_period_end_dates <- aggregate(
    x = sorted_combined_shortage_periods["actual_end_date"],
    by = sorted_combined_shortage_periods[c("din", "period_number")],
    FUN = function(x) {
        if (any(is.na(x))) {
            as.Date(NA)
        } else {
            max(x)
        }
    }
)
# Merge the start and end dates
final_shortage_periods <- merge(
    combined_period_start_dates,
    combined_period_end_dates,
    by = c("din", "period_number")
)
# Validate the final dataframe
dim(final_shortage_periods)
sum(is.na(final_shortage_periods$actual_end_date))
View(final_shortage_periods)
#verify no loss of ongoing shortage info. Should be 930 - yes
sum(is.na(final_shortage_periods$actual_end_date))

# 19,245 distinct shortage periods
# completed shortages with known start and end date is 18,315 reports
#930 ongoing shortages with no end date.

# CLASSIFYING the recurring shortages within the study period (2024 to end of 2025)
#A recurring shortage is a distinct shortage period occuring after at least one previously observed shortage period for the same DIN
study_shortage_periods <- subset(
    final_shortage_periods,
    actual_start_date >= as.Date("2024-01-01") &
    actual_start_date <= as.Date("2025-12-31")
)

dim(study_shortage_periods)
View(study_shortage_periods)
# Compared to file 03, there are 540 repots excluded making the shortage report from the inital reporting period, making the count go from 4688 to 4148 
# now to seperate by first observation vs recurring shortage
# 1 = first observed
#  >1 = recurrintg shortage
study_shortage_periods$recurrence_status <- ifelse(
    study_shortage_periods$period_number > 1,
    "Recurring",
    "First observed"
) 
table(study_shortage_periods$recurrence_status)

round(
    prop.table(table(study_shortage_periods$recurrence_status)) * 100,
    2
)
# Of the 4,148 shortages in this reporting period, almost 80%  are classified as recurringshortages while approx 20% make up first observed shortages

# FINAL VALIDATION CHECKS BEFORE FINAL SUMMARY

# Check for missing recurrence classifications
sum(is.na(study_shortage_periods$recurrence_status))

# Check for duplicate DIN and period number combinations
sum(duplicated(study_shortage_periods[c(
    "din",
    "period_number"
)]))
# Check for shortages beginning outside the study period
sum(
    study_shortage_periods$actual_start_date < as.Date("2024-01-01") |
    study_shortage_periods$actual_start_date > as.Date("2025-12-31")
)
# Check for invalid shortage durations
sum(
    study_shortage_periods$actual_end_date <
    study_shortage_periods$actual_start_date,
    na.rm = TRUE
)
# Verify the consistency of recurrence classifications
sum(
    (study_shortage_periods$period_number > 1) !=
    (study_shortage_periods$recurrence_status == "Recurring")
)

# Summary/Final Findings
# Of the 4,148 distinct shortages beginning in 2024 to 2025, 3,317 (79.97%) are classified as recurring shortages,
# 831 (20.03%) were classified as first observeed shortages
#All reccurencce classification validation checks passed
# A shortage will will be examined by recurrence and completion status. A shortage can be
    #first observed and completeed
    #first observed and ongoing
    # recurring and completed
    # recurring and ongoing 
# Reccurence classification - whether the same pharmaceutical product DIN previously experienced a seperate shortage
# First observed,period number = 1. Reccuring, at least one preivously observed, for that din, period number>1

# the two key dataframes: 
#for historial shortage population context to establish historical reccurence - final_shortage_periods 19,245
#final study population containing shortages beginning in 2024-2025 with reccurence classification - study_shorage_periods 4,148