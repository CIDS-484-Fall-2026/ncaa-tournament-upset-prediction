# ============================================================
# NCAA Tournament Upset Prediction
# Script 05: Dashboard Data Export
#
# Purpose:
# Package the results from Scripts 01-04 into one file that the
# dashboard reads: dashboard/data.js
#
# Run Scripts 01-04 first. The dashboard itself
# (dashboard/index.html) needs no R, no internet connection and
# no installation. Open it in any web browser.
# ============================================================


# ------------------------------------------------------------
# 1. LOAD PACKAGES
# ------------------------------------------------------------

library(tidyverse)
library(jsonlite)


# ------------------------------------------------------------
# 2. IMPORT DATA
# ------------------------------------------------------------

upset_data <- read_csv(
  "data/tournament_upset_data.csv",
  show_col_types = FALSE
)

team_seasons <- read_csv(
  "data/team_season_statistics.csv",
  show_col_types = FALSE
)

tourney_seeds <- read_csv(
  "data/MNCAATourneySeeds.csv",
  show_col_types = FALSE
)

tourney_results <- read_csv(
  "data/MNCAATourneyCompactResults.csv",
  show_col_types = FALSE
)

model_comparison <- read_csv(
  "data/model_comparison.csv",
  show_col_types = FALSE
)

model_improvement <- read_csv(
  "data/model_improvement.csv",
  show_col_types = FALSE
)

odds_ratios <- read_csv(
  "data/model_odds_ratios.csv",
  show_col_types = FALSE
)

test_predictions <- read_csv(
  "data/test_predictions.csv",
  show_col_types = FALSE
)

upsets_by_seed_difference <- read_csv(
  "data/upsets_by_seed_difference.csv",
  show_col_types = FALSE
)


# ------------------------------------------------------------
# 3. REFIT THE TWO MODELS USED IN THE DASHBOARD
# ------------------------------------------------------------

# These are the same Seed Only and Full models as Script 04,
# trained on the 2003-2019 seasons. The dashboard uses their
# coefficients to calculate upset probabilities for any
# matchup a user builds.

train_data <- upset_data %>%
  filter(Season <= 2019)

full_predictors <- c(
  "SeedDifference",
  "WinPctDifference",
  "PointMarginDifference",
  "SOSDifference",
  "FGPercentDifference",
  "ThreePPercentDifference",
  "FTPercentDifference",
  "ReboundDifference",
  "AssistDifference",
  "TurnoverDifference",
  "StealDifference",
  "BlockDifference"
)

seed_model <- glm(
  Upset ~ SeedDifference,
  data = train_data,
  family = binomial
)

full_model <- glm(
  as.formula(
    paste("Upset ~", paste(full_predictors, collapse = " + "))
  ),
  data = train_data,
  family = binomial
)

coefficients_list <- list(
  seed_only = as.list(coef(seed_model)),
  full = as.list(coef(full_model))
)


# ------------------------------------------------------------
# 4. TOURNAMENT TEAMS FOR THE MATCHUP TOOL
# ------------------------------------------------------------

# Every team in every tournament field from 2003 to 2026,
# with its seed and regular-season statistics.

tournament_teams <- tourney_seeds %>%
  filter(Season >= 2003) %>%
  mutate(
    SeedNum = as.numeric(str_extract(Seed, "\\d+")),
    Region = str_sub(Seed, 1, 1)
  ) %>%
  left_join(
    team_seasons,
    by = c("Season", "TeamID")
  ) %>%
  filter(!is.na(TeamName)) %>%
  transmute(
    Season,
    TeamID,
    Team = TeamName,
    Seed = SeedNum,
    Region,
    Wins,
    Losses = Games - Wins,
    WinPct = round(WinPct, 4),
    PointMargin = round(AvgPointMargin, 2),
    SOS = round(SOS, 4),
    FGPct = round(FGPercent, 4),
    ThreePct = round(ThreePPercent, 4),
    FTPct = round(FTPercent, 4),
    Rebounds = round(AvgRebounds, 2),
    Assists = round(AvgAssists, 2),
    Turnovers = round(AvgTurnovers, 2),
    Steals = round(AvgSteals, 2),
    Blocks = round(AvgBlocks, 2)
  ) %>%
  distinct(Season, TeamID, .keep_all = TRUE) %>%
  arrange(Season, Seed, Team)


# Actual tournament results, so the dashboard can show what
# happened when two teams really met.

actual_results <- tourney_results %>%
  filter(Season >= 2003) %>%
  transmute(
    Season,
    WTeamID,
    LTeamID,
    WScore,
    LScore,
    DayNum
  )


# ------------------------------------------------------------
# 5. TESTING-SEASON PREDICTIONS
# ------------------------------------------------------------

# One row per 2021-2025 game with the Seed Only and Full
# model probabilities side by side.

test_games <- test_predictions %>%
  filter(Model %in% c("Seed Only", "Full")) %>%
  select(
    Model,
    Season,
    FavoriteTeam,
    UnderdogTeam,
    FavoriteSeed,
    UnderdogSeed,
    Upset,
    Predicted
  ) %>%
  pivot_wider(
    names_from = Model,
    values_from = Predicted
  ) %>%
  rename(
    SeedOnly = `Seed Only`,
    Full = Full
  ) %>%
  mutate(
    SeedOnly = round(SeedOnly, 4),
    Full = round(Full, 4)
  )


# ------------------------------------------------------------
# 6. CALIBRATION ON THE TESTING SEASONS
# ------------------------------------------------------------

calibration <- test_predictions %>%
  filter(Model %in% c("Seed Only", "Full")) %>%
  group_by(Model) %>%
  mutate(Bin = ntile(Predicted, 5)) %>%
  group_by(Model, Bin) %>%
  summarise(
    AveragePredicted = mean(Predicted),
    ActualUpsetRate = mean(Upset),
    Games = n(),
    .groups = "drop"
  )


# ------------------------------------------------------------
# 7. OVERALL SUMMARY
# ------------------------------------------------------------

summary_list <- list(
  total_games = nrow(upset_data),
  total_upsets = sum(upset_data$Upset),
  first_season = min(upset_data$Season),
  last_season = max(upset_data$Season),
  train_games = nrow(train_data),
  train_upsets = sum(train_data$Upset),
  test_games = sum(upset_data$Season >= 2021),
  test_upsets = sum(upset_data$Upset[upset_data$Season >= 2021])
)


# ------------------------------------------------------------
# 8. WRITE dashboard/data.js
# ------------------------------------------------------------

# Saved as a JavaScript file (not JSON) so the dashboard works
# when it is opened straight from a folder, with no web server.

dashboard_data <- list(
  summary = summary_list,
  coefficients = coefficients_list,
  model_comparison = model_comparison,
  model_improvement = model_improvement,
  odds_ratios = odds_ratios,
  upsets_by_seed_difference = upsets_by_seed_difference,
  calibration = calibration,
  test_games = test_games,
  teams = tournament_teams,
  results = actual_results
)

dir.create(
  "dashboard",
  showWarnings = FALSE
)

writeLines(
  paste0(
    "// Created by scripts/05_dashboard_data.R. Do not edit by hand.\n",
    "window.DASHBOARD_DATA = ",
    toJSON(
      dashboard_data,
      dataframe = "rows",
      auto_unbox = TRUE,
      digits = NA,
      na = "null"
    ),
    ";\n"
  ),
  "dashboard/data.js"
)

cat("Saved dashboard/data.js\n")
