# Predicting NCAA Tournament Upsets

A sports analytics research project testing whether regular-season team statistics predict upsets in the NCAA Men’s Basketball Tournament better than tournament seeds alone.

**Research question:** Which regular-season team statistics are most useful for predicting upsets in the NCAA Men’s Basketball Tournament?

An **upset** is a game where the team with the larger seed number wins (for example, a 12 seed beating a 5 seed). Games from every tournament round are included. Games between equal seeds are left out because neither team is the favorite.

## Status

**Complete.** All five scripts run from start to finish, the models have been trained and tested, and the results dashboard is finished.

| Part | Status |
|---|---|
| Data preparation (`01`, `02`) | Done |
| Exploratory analysis (`03`) | Done |
| Predictive modeling and testing (`04`) | Done |
| Results dashboard (`05`, `dashboard/`) | Done |
| Final presentation (slides and video) | Done |

## Key Results

1. **Seeds alone predicted upsets at least as well as seeds plus regular-season stats.** On the 2021–2025 tournaments, the seeds-only model had a log loss of 0.583 and 71.2% accuracy. The model with seeds plus 11 regular-season stats had a log loss of 0.594 and 67.6% accuracy.
2. **The difference is small enough to be chance.** Resampling the 309 test games 5,000 times gave a 95% range for the change in log loss of 0.040 worse to 0.017 better. The stats showed no improvement, but this sample cannot rule one out.
3. **Point margin and strength of schedule matter most.** After accounting for seed, they were the only stats clearly linked to upsets. A one standard deviation better point margin for the underdog multiplied the odds of an upset by 1.97 (95% CI 1.44–2.69); for strength of schedule, by 1.58 (1.15–2.19).
4. **The stats helped on the training years but did not carry over.** In cross-validation on 2003–2019 the stats model was better (log loss 0.538 vs. 0.551), which suggests the selection committee’s seeds already capture most of what these stats show.

| Model | Training log loss (CV) | Test log loss | Test AUC | Test accuracy |
|---|---:|---:|---:|---:|
| Seeds only | 0.551 | **0.583** | **0.629** | 71.2% |
| Seeds + all stats | **0.538** | 0.594 | 0.616 | 67.6% |
| Seeds + selected stats | 0.540 | 0.591 | 0.617 | 67.6% |
| Same chance every game | 0.600 | 0.600 | 0.500 | 71.2% |

Lower log loss is better; higher AUC is better. Accuracy alone is misleading here, because always picking the favorite is right 71.2% of the time.

![Odds ratios](figures/odds_ratios.png)

## Dashboard

`dashboard/index.html` is an interactive results dashboard. **Open it in any web browser** — it needs no R, no internet connection and no installation. Keep `index.html` and `data.js` in the same folder.

Working features:

- **Overview:** key results and upset rate by seed difference.
- **Matchup Predictor:** pick any two teams from the same tournament field (2003–2026) to see each model’s upset probability, a side-by-side comparison of their regular-season stats, and the real result if they played.
- **Which Stats Matter:** odds ratio chart with 95% intervals, also available as a table.
- **Model Test:** model comparison table, resampling result, and a predicted-vs-actual calibration chart.
- **2021–2025 Games:** every test game with both models’ predictions, filterable by season, result and team, and sortable by any column.
- **Method:** a summary of the data, models and limitations.

The dashboard reads `dashboard/data.js`, which `scripts/05_dashboard_data.R` creates from the results of Scripts 01–04.

## How to Run

1. Clone this repository and open it in RStudio, with the working directory set to the main project folder.
2. Download `MRegularSeasonDetailedResults.csv` from the [Kaggle March Machine Learning Mania 2026 data page](https://www.kaggle.com/competitions/march-machine-learning-mania-2026/data) and place it in `data/`. The copy in this repository is an empty placeholder because the full file is too large for GitHub.
3. Install the packages: `install.packages(c("tidyverse", "jsonlite"))`.
4. Run the scripts in order: `01_data_preparation.R`, `02_tournament_matchups.R`, `03_exploratory_analysis.R`, `04_modeling.R`, `05_dashboard_data.R`.
5. Open `dashboard/index.html` in a web browser.

Every output file from Scripts 02–05 is already in the repository, so Steps 2–4 are only needed to reproduce the results. Script 01 is the only one that needs the large Kaggle file.

## Methods

### Data

Data comes from Kaggle’s **March Machine Learning Mania 2026** dataset. Detailed regular-season box scores begin in 2003, so the analysis uses the 2003–2025 tournaments (there was no 2020 tournament): **1,367 games, 392 upsets (28.7%)**.

Files used: `MRegularSeasonDetailedResults.csv`, `MNCAATourneyCompactResults.csv`, `MNCAATourneySeeds.csv`, `MTeams.csv`.

### Predictors

Each predictor is the difference **underdog statistic − favorite statistic**, so a positive value means the underdog had the higher value. Candidates: seed difference, win percentage, points scored, points allowed, point margin, field-goal %, three-point %, free-throw %, rebounds, assists, turnovers, steals, blocks and strength of schedule.

Strength of schedule is **SOS = ⅔ × OWP + ⅓ × OOWP**, where OWP is the average win percentage of a team’s opponents and OOWP is the average OWP of those opponents.

### Models and testing

- **Training seasons:** 2003–2019 (1,058 games). **Test seasons:** 2021–2025 (309 games), used once for the final comparison.
- **Seeds only:** logistic regression on seed difference. This is the baseline.
- **Seeds + all stats:** seed difference plus 11 stats. Points scored and points allowed were left out because point margin equals their difference; the remaining predictors all have VIF below 5.
- **Seeds + selected stats:** backward selection by AIC, always keeping seed difference.
- Model choices used leave-one-season-out cross-validation on the training seasons only.
- Models were compared on log loss, Brier score, AUC and accuracy, with a 5,000-sample bootstrap for the uncertainty in the improvement over seeds only.

### Limitations

- 309 test games from five tournaments is a small sample.
- Season averages miss injuries, hot streaks and late-season form.
- Seed difference treats every matchup with the same gap alike (a 1 vs. 2 counts the same as a 15 vs. 16).
- Games between equal seeds are left out.

## Project Files

| File | What it does | Outputs |
|---|---|---|
| `scripts/01_data_preparation.R` | Turns regular-season games into one row per team, then season averages and strength of schedule | `data/team_season_statistics.csv` |
| `scripts/02_tournament_matchups.R` | Builds each tournament game as favorite vs. underdog with underdog-minus-favorite stat differences | `data/tournament_upset_data.csv` |
| `scripts/03_exploratory_analysis.R` | Upset rates, upset vs. non-upset comparisons, boxplots and correlations | `data/upset_summary.csv`, `data/upsets_by_seed_difference.csv`, `data/upset_statistic_comparison.csv` |
| `scripts/04_modeling.R` | Fits and tests the logistic regression models | `data/model_comparison.csv`, `data/model_improvement.csv`, `data/model_odds_ratios.csv`, `data/model_vif.csv`, `data/test_predictions.csv`, `figures/odds_ratios.png`, `figures/calibration.png` |
| `scripts/05_dashboard_data.R` | Packages the results for the dashboard | `dashboard/data.js` |
| `dashboard/index.html` | Interactive results dashboard | — |

## Tools

- R and RStudio (tidyverse, ggplot2, jsonlite) for data preparation, modeling and figures
- HTML, CSS and JavaScript for the dashboard
- GitHub for version control and documentation

## Milestone 1

For Milestone 1, I selected my research question, discussed the project with my faculty advisor, downloaded and examined the datasets, and identified relevant background articles related to NCAA Tournament upset prediction.

I also established the overall direction of the project and identified regular-season team statistics that could potentially help explain tournament upsets.

**Milestone 1 Video:**  
https://youtu.be/RUV-nK5dAqw

## Milestone 2

For Milestone 2, I completed the main data preparation process and the exploratory analysis of NCAA Tournament upsets.

The first script reorganizes the detailed regular-season results so that every team receives its own observation for each game, then summarizes them into season-level statistics and a strength-of-schedule measure. The second script combines these statistics with tournament results and seeds, organizes each matchup into a favorite and an underdog, and calculates every predictor as underdog minus favorite. The third script compares upset and non-upset games, examines upset rates by seed difference, and calculates correlations between the statistical differences and upsets.

**Milestone 2 Video:**  
https://youtu.be/i24SQnUuNQw

## Milestone 3

For Milestone 3, I built and tested the predictive models, created the results dashboard, and finished the project.

The fourth script (`04_modeling.R`) fits three logistic regression models: seeds only, seeds plus 11 regular-season statistics, and seeds plus statistics chosen by backward selection. The models were trained on the 2003–2019 tournaments, compared with leave-one-season-out cross-validation, and tested once on the 2021–2025 tournaments. The script also calculates odds ratios to show which statistics matter most after accounting for seed, and saves the result tables and figures.

The main finding is that seeds alone predicted upsets at least as well as seeds plus regular-season statistics on the test tournaments. Point margin and strength of schedule were the only statistics clearly linked to upsets after accounting for seed.

The fifth script (`05_dashboard_data.R`) packages the results for an interactive dashboard (`dashboard/index.html`) that runs in any web browser with nothing to install. It includes a matchup predictor for any two tournament teams from 2003–2026, the odds ratio chart, the model comparison, and every 2021–2025 test game with both models’ predictions.

**Milestone 3 Video:**  
https://youtu.be/lnvJLPohsWU

**Final Presentation Video:**
https://youtu.be/kPnnpntc8Mo

## References

- Dartmouth Sports Analytics: First-round upset indicators
- Matt Worley: Predicting Upsets with Machine Learning
- Dutta, S., Jacobson, S. H., & Sauppe, J. J. (2017). *Identifying NCAA tournament upsets using Balance Optimization Subset Selection.*
- Kaggle. *March Machine Learning Mania 2026* [Data set].

## Author

Albert Blair  
Mathematics and Data Science  
University of Wisconsin–River Falls  
CIDS 488 — Senior Capstone, Fall 2026
