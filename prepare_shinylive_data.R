# prepare_shinylive_data.R
# Prepares minimal embedded data for Shinylive

library(tidyverse)
library(sf)

cat("Loading original data...\n")
source("plotting.R")

cat("Creating simplified datasets for Shinylive...\n")

# 1. Simplify time series data
student_data_total <- agg_total_by_year %>%
  rename(year = Schuljahr, count = total_count) %>%
  mutate(year = as.numeric(str_extract(year, "\\d{4}")))

student_data_gender <- agg_gender_by_year %>%
  rename(year = Schuljahr, count = total_count, category = geschlecht) %>%
  mutate(year = as.numeric(str_extract(year, "\\d{4}")))

student_data_school <- agg_schulart_by_year %>%
  rename(year = Schuljahr, count = total_count, category = schulart) %>%
  mutate(year = as.numeric(str_extract(year, "\\d{4}")))

# 2. Simplify and reduce map data aggressively
cat("Simplifying geometries...\n")

map_land <- map_land_data %>%
  st_simplify(dTolerance = 2000) %>%  # Very aggressive simplification
  select(name = Name, year = Jahr_num, students = schueler_total, geometry) %>%
  filter(!is.na(students), students > 0) %>%
  st_transform(4326)

# Further reduce by keeping only every 5 years
years_to_keep <- seq(1998, 2023, by = 5)
map_land <- map_land %>%
  filter(year %in% years_to_keep)

map_kreis <- map_kreis_data %>%
  st_simplify(dTolerance = 1000) %>%
  select(name = Name, year = Jahr_num, students = schueler_total, geometry) %>%
  filter(!is.na(students), students > 0) %>%
  st_transform(4326) %>%
  filter(year %in% years_to_keep)

# 3. Save in compressed format
cat("Saving embedded data...\n")
save(
  student_data_total,
  student_data_gender,
  student_data_school,
  map_land,
  map_kreis,
  file = "embedded_data.rda",
  compress = "xz",
  compression_level = 9
)

cat("Data preparation complete!\n")
cat("File size:", file.size("embedded_data.rda") / 1024^2, "MB\n")

# Check size - should be < 5MB for fast loading
if (file.size("embedded_data.rda") / 1024^2 > 5) {
  warning("Data file is large. Consider further simplification.")
}