# Recurring Medication Shortages in Canada
### Identifying Persistent Supply Vulnerabilities

## Project Overview

Medication shortages can affect treatment accessibility, continuity of care, and healthcare delivery. I wanted to explore whether there are underlying patterns among medications that repeatedly experience shortages or remain in shortage for prolonged periods.

The goal of this project is to investigate these patterns using publicly available Canadian drug shortage data and determine whether certain medication characteristics are associated with recurring or prolonged shortages.

Throughout this project, I will use Python for data extraction, SQL for data preparation and validation, R for statistical analysis, and Power BI to visualize and communicate the findings.

## Research Question

Which medication characteristics are associated with recurring or prolonged drug shortages in Canada, and how can these patterns help identify medications that may require closer supply monitoring?

## Research Objectives

- Identify medications experiencing recurring or prolonged shortages.
- Explore patterns across active ingredients, manufacturers, therapeutic classifications, and dosage forms.
- Determine whether certain medication characteristics are statistically associated with shortage recurrence and duration.
- Identify potential supply vulnerabilities that may warrant closer monitoring.
- Communicate findings through statistical visualizations and interactive dashboards.

## Data Source

The data used in this project was retrieved from Health Product Shortages Canada.

Website: https://healthproductshortages.ca/

The dataset contains medication shortage and discontinuation reports, including information on:

- Drug identification numbers (DINs)
- Medication names and manufacturers
- Active ingredients
- Therapeutic classifications (ATC)
- Medication strength and dosage forms
- Shortage start and end dates
- Reported reasons for shortages
- Shortage status and resolution

A total of 30,203 reports were successfully retrieved through the API.

The intended analytical focus is on shortages occurring during 2024–2025, while retaining historical records to support the investigation of recurring shortages.

## Technical Stack

| Tool | Application |
|---|---|
| Python | API extraction and data collection |
| Google Colab | Initial Python development environment |
| Power Query | Initial data restructuring and CSV preparation |
| Microsoft SQL Server | Database management, transformation, and validation |
| R | Exploratory data analysis and statistical modelling |
| Power BI | Interactive dashboards and data visualization |
| Visual Studio Code | Primary development environment |
| Git and GitHub | Version control and project documentation |

## Project Methodology

### Phase 1 — Data Extraction (Python)

Status: Complete

The first phase involved retrieving medication shortage reports through the Health Product Shortages Canada API.

The extraction process included:

- Examining the API response structure.
- Retrieving records through paginated API requests.
- Implementing progress-saving mechanisms to reduce the impact of interruptions during extraction.
- Saving the retrieved records in JSON format.
- Validating the total number of retrieved records.
- Checking the uniqueness of report identifiers.
- Restructuring the nested data into separate shortage report and drug ingredient datasets using Power Query.

#### Extraction Results

| Metric | Result |
|---|---:|
| Expected reports | 30,203 |
| Retrieved reports | 30,203 |
| Unique report IDs | 30,203 |
| Extraction completed | Yes |

### Phase 2 — Data Preparation and Validation (SQL)

Status: Complete

The second phase focused on establishing a relational database in Microsoft SQL Server and preparing the extracted data for statistical analysis.

I separated the shortage reports and drug ingredients into two tables because they represent different levels of information. A medication may have multiple shortage reports and contain multiple active ingredients. Maintaining separate tables preserves these relationships without unnecessarily duplicating report-level information.

The SQL workflow was divided into ten stages:

| File | Purpose |
|---|---|
| 01 | Database and schema setup |
| 02 | Raw table creation |
| 03 | Raw data import |
| 04 | Raw data validation |
| 05 | Relevant column selection |
| 06 | Data type assessment |
| 07 | Source-to-target reconciliation |
| 08 | Data transformation |
| 09 | Transformed data validation |
| 10 | Analytical dataset preparation |

#### Database Architecture

The database was organized into three schemas:

| Schema | Purpose |
|---|---|
| raw_data | Preserves the originally imported records |
| clean_data | Contains transformed and validated data |
| analytical_data | Contains reusable datasets prepared for analysis |

#### Source-to-Target Reconciliation

During the validation process, I identified discrepancies between the original JSON values and the imported SQL records.

The intermediate data transfer resulted in the loss of leading zeros in identification numbers and the removal of UTC offsets from timestamp values.

The following columns required restoration directly from the original JSON:

- din
- drug.ai_group_no
- created_date
- updated_date

I incorporated these corrections into the transformation process and subsequently validated the restored values against their original source.

Three anomalous historical dates were also identified. These values were retained as NULL rather than assigning dates that could not be reliably established.

#### Data Transformation

The transformation process involved:

- Selecting columns relevant to the research objectives.
- Assigning appropriate SQL data types.
- Preserving medication identification numbers as character values.
- Restoring original timestamp information and UTC offsets.
- Converting appropriate empty values to NULL.
- Preserving the original imported tables.
- Creating separate clean tables for statistical analysis.

#### Data Validation

Following transformation, I performed additional validation checks to assess whether the intended values and relationships were preserved.

These checks included:

- Record and column counts.
- Unique identifiers and duplicate records.
- Expected NULL values.
- Automated schema comparisons.
- Raw-to-clean record matching.
- Original JSON value comparisons.
- Integer, Boolean, date, and decimal conversions.
- Exact text value comparisons.
- Drug and ingredient relationship validation.

| Validation Metric | Result |
|---|---:|
| Clean shortage reports | 30,203 |
| Clean ingredient records | 11,217 |
| Validated clean table columns | 55 |
| Unique drug IDs | 9,211 |
| Unique populated ingredient association IDs | 11,204 |
| Unique active ingredient IDs | 1,447 |
| Drugs with missing ingredient information | 13 |
| Unexpected duplicate identifiers | 0 |
| Unmatched drug IDs | 0 |
| Restored JSON value discrepancies | 0 |
| Unexpected transformation discrepancies detected | 0 |
| Known anomalous dates retained as NULL | 3 |

All individual planned validation checks passed.

#### Analytical Dataset Preparation

The final stage of SQL preparation involved creating a reusable analytical view that combines shortage reports with their corresponding active ingredients.

Rather than permanently merging the two clean tables, I created a SQL view to maintain their original granularity while allowing ingredient-specific analysis.

The following datasets are available for Phase 3:

| Dataset | Records | Columns |
|---|---:|---:|
| clean_data.shortage_reports | 30,203 | 47 |
| clean_data.drug_ingredients | 11,217 | 8 |
| analytical_data.vw_report_ingredients | 36,019 | 54 |

The analytical view contains additional rows because medications may contain multiple active ingredients.

These additional rows represent valid ingredient associations rather than erroneous duplicate reports. Distinct report identifiers and the appropriate analytical unit must therefore be considered when calculating shortage frequencies.

### Phase 3 — Statistical Analysis (R)

## Phase 3: Statistical Analysis in R (In Progress)

### Analysis Workflow

| Script | Objective | Status |
|---|---|---|
| 01 | Establish SQL Server database connection | Complete |
| 02 | Import and validate datasets | Complete |
| 03 | Establish the initial study population | Complete |
| 04 | Identify and classify recurring shortages | Complete |
| 05 | Analyze shortage duration | In Progress |

### Shortage Recurrence Analysis

Identical and overlapping shortage reports were consolidated
into distinct shortage periods using DIN as the pharmaceutical
product identifier.

| Classification | Frequency | Percentage |
|---|---:|---:|
| First observed | 831 | 20.03% |
| Recurring | 3,317 | 79.97% |
| Total | 4,148 | 100% |

Approximately 80% of shortages beginning in 2024–2025
were classified as recurring shortages.

### Shortage Duration Analysis

![Distribution of Observed Shortage Duration](figures/shortage_duration_histogram.png)

| Descriptive Statistic | Observed Duration (Days) |
|---|---:|
| Minimum | 0 |
| First Quartile | 24 |
| Median | 57 |
| Mean | 112.1 |
| Third Quartile | 133 |
| Maximum | 730 |

The distribution of observed shortage durations is positivelys
skewed, with a mean of 112.1 days and a median of 57 days.

Durations were measured up to December 31, 2025, accounting
for shortages that were not completed by the study cutoff.

### Phase 4 — Data Visualization (Power BI)

Status: Planned

The fourth phase will focus on communicating the analytical findings through interactive dashboards.

Potential dashboard components include:

- Medication shortage trends over time.
- Shortage recurrence and duration.
- Manufacturer and therapeutic class comparisons.
- Active ingredient shortage patterns.
- Medication characteristics associated with persistent shortages.
- Identification of potential supply vulnerabilities.

The dashboard will be developed following the completion of the statistical analysis in R.

### Phase 5 — Final Report

Status: Planned

The final phase will involve consolidating the methodology, statistical findings, visualizations, limitations, and conclusions into a comprehensive report.

## Current Limitations and Methodological Considerations

As the project progresses, I intend to document limitations and opportunities for improving the methodology.

The limitations identified so far include:

- The extracted dataset represents a snapshot of the available reports at the time of retrieval.
- Successful extraction does not independently establish the accuracy or completeness of the information reported by the original source.
- The intermediate use of Power Query and CSV files introduced formatting discrepancies that required additional reconciliation.
- Three anomalous source dates were retained as NULL because their intended values could not be reliably determined.
- Ingredient information was unavailable for 13 drugs.
- Joining shortage reports with ingredient records introduces multiple rows per report for medications containing multiple ingredients.
- The complete transformed data validation script was executed and verified in individual sections rather than rerun as a single script.
- The dataset primarily describes reported shortages and discontinuations rather than the entire population of marketed medications.
- Associations identified through statistical analysis cannot independently establish causation.
- Further consideration will be required when handling ongoing, avoided, duplicated, and discontinued shortage reports.

Without a complete population of marketed medications, including those that have never experienced shortages, the analysis cannot reliably estimate the overall probability of a medication experiencing a shortage.

The focus will instead be on identifying patterns of recurrence and prolonged shortages among affected medications.

## Opportunities for Improvement

Looking back at the completed stages, there are several areas that could improve the efficiency and reproducibility of future projects:

- Establishing version control at the beginning of the project.
- Importing JSON data directly into SQL Server to reduce intermediate file conversions.
- Automating source-to-target reconciliation and validation checks.
- Implementing automated or incremental data retrieval.
- Establishing additional database constraints where appropriate.
- Using a more accessible development infrastructure for working across multiple devices.

These considerations will inform future improvements to the workflow.

## Repository Structure

```text
.
├── README.md
├── .gitignore
├── python/
│   └── Canadian_Drug_Shortages_Extraction.ipynb
└── sql/
    ├── 01_database_setup.sql
    ├── 02_raw_table_setup.sql
    ├── 03-raw_data_import.sql
    ├── 04_raw_data_validation.sql
    ├── 05_column_selection.sql
    ├── 06_data_type_assessment.sql
    ├── 07_source-to-target.sql
    ├── 08_data_transformation.sql
    ├── 09_clean_data_validation.sql
    └── 10_analytical_dataset_preparation.sql
└── r/
    ├──
```

The repository will be expanded as the remaining phases are completed.

## Project Status

| Phase | Tool | Status |
|---|---|---|
| Phase 1 — Data Extraction | Python | Complete |
| Phase 2 — Data Preparation and Validation | SQL | Complete |
| Phase 3 — Statistical Analysis | R | In Progress |
| Phase 4 — Data Visualization | Power BI | Planned |
| Phase 5 — Final Report | Documentation | Planned |

**Last updated: December 27, 2026**

This project is currently in development. The data extraction, transformation, and validation stages have been completed. The next stage will focus on statistical analysis and investigating the research question.

Statistical findings and conclusions will be added as the project progresses.
