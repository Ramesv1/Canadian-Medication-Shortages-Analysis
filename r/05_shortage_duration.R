#Up to now, I've identified how frqunent a pharmaceutical product epxiernces shortages, but frequency alone doesn't reflect supply instability
# For example, aproduct experiencing 5 shortages, each lasting 7 days = 35 days in shortages. In comparison to a product that last 300 days
#So less frequent, but prolonged shortages
# Same objective as 04. Examine the shortage duratio during the 2024-2025 period, and establish a criteria  for classifying "prolonged" shortages vs shorted shortages

#Criterias
# Completed shortage is a adefined start and end date
# Ongoing hosrtage is a start date with no defined end date
# However since the period being studied cuts off at Dec 31st 2025, any shortages continuing after  the cutoff, the duration would be calculated, and thus how long the shortage has perisisted thus far 
# For those that continue past the cutoff, the observation status would be listed as censored. Right censoring occurs when a event has not ended by the observation period/within the timeframe

study_cutoff_date <- as.Date("2025-12-31")

study_shortage_periods$observation_status <- ifelse (
    is.na(study_shortage_periods$actual_end_date) |
    study_shortage_periods$actual_end_date >study_cutoff_date,
    "Censored", "Completed"
)
table(study_shortage_periods$observation_status)
round(prop.table(table(study_shortage_periods$observation_status)) * 100, 2)    
#755 of shortages (18.20%) did not reach a recorded end date by this study cutoff
# 3,393 shortages (81.80) have a defined end date by the cutoff

#duration calculation: Observed duration = defined end date - actual start date
#made a coy of the actual_end date column and named it observaation end date to modify the dates
study_shortage_periods$observation_end_date <-
    study_shortage_periods$actual_end_date

#for entries that are labelled as censored, change the observation end date to Dec 31st, 2025
study_shortage_periods$observation_end_date[
    study_shortage_periods$observation_status == 'Censored'
] <- study_cutoff_date

#calculation
study_shortage_periods$observed_duration_days <- as.numeric(
    study_shortage_periods$observation_end_date -
    study_shortage_periods$actual_start_date
)
#check for missing durtations
sum(is.na(study_shortage_periods$observed_duration_days))
#check for negative duration
sum(study_shortage_periods$observed_duration_days < 0)

View(study_shortage_periods)
summary(study_shortage_periods$observed_duration_days)
# min = 0, shortage began and ended on the same observed date
#Q1 -approx. 25% of shortages lasted 24 days or less
#Median - approx. 57% of shortages lasted 57 days or less
# Q3 - approx. 75% of shortages lasted 133 days or less
# Max  = 730, longest observed shortage
# Mean = 112.1 average observed duration
# Mean>median suggests a right-skewed distribution
png(
    filename = "figures/shortage_duration_histogram.png",
    width = 1800,
    height = 1200,
    res = 200
)
hist(
    x=study_shortage_periods$observed_duration_days,
    breaks = 30,
    main = "Distribution of Observed Shortage Duration",
    xlab = "Shortage Duration(Days)",
    ylab = "Frequency",
    col = "#4A6FE3",
    border = "white"
)
dev.off()

# next is to measure the variability in the observations
#standard deviation - 142.2989
sd(study_shortage_periods$observed_duration_days)

#IQR - 109
IQR(study_shortage_periods$observed_duration_days)

# Coefficient of variation - 126.95
coefficient_of_variation <- (
    sd(study_shortage_periods$observed_duration_days) /
    mean(study_shortage_periods$observed_duration_days)
) * 100
round(coefficient_of_variation, 2)
#the CV was over 100%, indicating a large variability in observed shortage duration relative to the mean
# given the right skewed distribution, the median and IQR are less sensitive to the extreme observations
#----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
#Descriptive analysis of the shortage duration has been completed. Now with the information, I could establish a duration threshold and justify the selection
# And define a prolong vs non-prolonged duration

#The 3rd QR (133 days) was selected a as the threshold for prolonged shortages because it identifies durations withing the upper portion of the distribution
# The definition/criteria is a data-driven, study specfic
prolonged_threshold <- quantile(
    study_shortage_periods$observed_duration_days,
    probs = 0.75
)
# observe how many completed and censored exceed the threshold
table(
    study_shortage_periods$observed_duration_days > prolonged_threshold,
    study_shortage_periods$observation_status
)
#assign the classification 
# prolonged - exceeds 133 days
#non-prolonged - completed within 133 days
#undetermined - censored without exceeding 133 days
study_shortage_periods$prolonged_status <-ifelse(
    test= study_shortage_periods$observed_duration_days > prolonged_threshold,
    yes = "Prolonged",
    no = ifelse(
        test = study_shortage_periods$observation_status == "Completed",
        yes = "Non-Prolonged",
        no = "Undetermined"
    )
)
table(study_shortage_periods$prolonged_status)
round(
    prop.table(table(study_shortage_periods$prolonged_status)) * 100,
    2
)

#Final checks
# Final validation of shortage duration analysis

# Check for missing observed durations
sum(is.na(study_shortage_periods$observed_duration_days))

# Check for negative durations
sum(study_shortage_periods$observed_duration_days < 0)

# Check for observation end dates beyond the study cutoff
sum(study_shortage_periods$observation_end_date > study_cutoff_date)

# Check for missing prolonged shortage classifications
sum(is.na(study_shortage_periods$prolonged_status))

# Check for incorrectly classified prolonged shortages
sum(
    (study_shortage_periods$prolonged_status == "Prolonged") !=
    (study_shortage_periods$observed_duration_days > prolonged_threshold)
)

# Check whether any censored shortages were classified as non-prolonged
sum(
    study_shortage_periods$observation_status == "Censored" &
    study_shortage_periods$prolonged_status == "Non-Prolonged"
)

# Check whether any completed shortages were classified as undetermined
sum(
    study_shortage_periods$observation_status == "Completed" &
    study_shortage_periods$prolonged_status == "Undetermined"
)
nrow(study_shortage_periods)

#Final summary
#OF the 4,148 shortages, 3,393 were completed within the observation period and 755 were censored
#Observed shortage durations demonstrated a positively skewed distribution with a mean of 112.1 days and a median of 57 days.
#Substanstial deviation obsdrved with SD of 142.30days, IQR of 109 days, and CV of 126.95%
#The third quartile was selected as the study-specific threshold for classifying prolonged shortages
#Non-prolonged: 2788 (67.21%)
#Prolonged: 1030 (24.83%)
#Undetermined: 330 (7.96%)
#All duration and prolonged shortage classification validation checks passed
#Primary analytical dataframe: study_shortage_periods (4184 records)