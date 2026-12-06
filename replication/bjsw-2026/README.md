# Replication package

Shi, S., Peng, C., Yuan, J., Zhao, L., Chen, Y. C., & Yip, P. S. F. (2026). Poison or antidote? The role of social networks in social support among people living in poverty. *British Journal of Social Work*. https://doi.org/10.1093/bjsw/bcag305

## Files

| File | Contents |
| --- | --- |
| `social_networks_support.do` | Stata code for all models, tables and figures |

## Data

The analysis uses waves 1 and 2 of the Hong Kong Poverty Panel Survey, in long format (`Friends_long.dta`, one row per respondent and wave). The data are not included in this package. Access is described in the article's data availability statement.

## Software

- Stata 15 or later
- `estout` and `coefplot` from SSC (the do-file installs them if they are missing)

## How to run

1. Put `Friends_long.dta` in a folder.
2. Open `social_networks_support.do` and set the two folders at the top:
   - `global data`: the folder that contains `Friends_long.dta`
   - `global out`: the folder where tables, figures and the log will be written
3. Run the whole do-file. It takes a few minutes.

## What the code does

1. **Analytic sample**: drops observations with missing poverty status, keeps respondents observed in both waves, and drops observations with missing age or marital status (1,614 observations, 808 respondents).
2. **Multiple imputation**: 20 imputations by chained equations (ordered logit) for the three support items and three network characteristics, with a fixed seed (`rseed(123)`).
3. **Models**: random-effects regressions with standard errors clustered by respondent, pooled across imputations.

## Outputs (written to `global out`)

| Output | Contents |
| --- | --- |
| `models_full_sample.rtf` | Full-sample models for daily living, information and financial support |
| `interactions_daily_living.rtf`, `interactions_information.rtf`, `interactions_financial.rtf` | Network characteristic × poverty interactions, by gender |
| `models_by_group_daily_living.rtf`, `models_by_group_information.rtf`, `models_by_group_financial.rtf` | Models by gender and poverty status |
| `figure_coefficients.png` | Coefficients of the network characteristics: full sample, women and men |
| `sensitivity_full_sample.rtf`, `sensitivity_daily_living.rtf`, `sensitivity_information.rtf`, `sensitivity_financial.rtf` | Sensitivity analysis with household income instead of poverty status |
| `sensitivity_lowest_income_by_gender.rtf` | Models for the lowest household-income quintile, by gender |
| `figure_descriptive_network.png`, `figure_descriptive_support.png` | Means (± 1 standard error) by poverty status and gender |
| `replication_log.txt` | Log with the descriptive statistics and all model output |

In `figure_coefficients.png`, the rows from top to bottom are number of friends, homogeneity, friends' highest status and heterogeneity. Blue triangles show the full sample, black circles non-poor and red diamonds poor respondents; bars are 95% confidence intervals. In the two descriptive figures, dark blue circles show men and red triangles women.

## Variables

| Variable | Meaning |
| --- | --- |
| `s7_1_x`, `s7_2_x`, `s7_3_x` | Daily living, information and financial support |
| `p5c_x` (`p5c_x_n`) | Number of friends (quintiles) |
| `p5cii_x` | Homogeneity of friends |
| `p5ciii_x` | Friends' highest status |
| `div_x` | Heterogeneity of friends |
| `pov_60_x` | Poverty status (1 = poor, 0 = non-poor) |
| `hhi_q_x` | Household income quintile |
| `sex_id_x` | Gender (0 = women, 1 = men) |
| `age_id_x`, `marr_x`, `edu_x`, `work_id_x`, `hker_id_x`, `hhsize_x` | Age, marital status, education, employment, Hong Kong permanent residency, household size |
| `PPID`, `panel_x` | Respondent ID and wave |

## Contact

Songyun Shi, Max Planck Institute for Demographic Research: shi@demogr.mpg.de
