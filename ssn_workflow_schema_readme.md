# SSN SQLite schema from the 4 QMD files

This database was designed from these workflow documents:

1. `1_importScrub.qmd`
2. `2_EDA.qmd`
3. `3_shapley.qmd`
4. `4_SIDs.qmd`

## Main design choices

- `month_batch` is the central parent table for a monthly run identified by `ex_id` plus `version`.
- `monthly_observation` stores the scrubbed row-level observation data from the import step.
- Lookup tables normalize repeated coded values:
  - `observer`
  - `seeing_code`
  - `observation_method`
  - `instrument_type`
  - `filter_type`
  - `flare_class`
  - `sid_rating`
- Derived monthly outputs are stored in child tables:
  - `daily_raw_summary`
  - `observer_month_summary`
  - `daily_ra_summary`
  - `monthly_ra_summary`
  - `goes_daily_flare_count`
  - `sid_rating_count`
- NOAA archive append targets are represented as:
  - `noaa_daily_archive`
  - `noaa_monthly_archive`

## Recommended load order

1. Insert one row into `month_batch`
2. Upsert lookup values (`observer`, `sunspot_name`, etc.)
3. Load `monthly_observation`
4. Populate derived summary tables
5. Append/archive NOAA and SID/GOES summary data as needed

## Notes

- The database is a schema-first design based on the QMD logic. It does not include your actual SSN source CSV or RData contents.
- A helper view `vw_observation_detail` gives a denormalized observation view.
- A helper view `vw_month_rollup` exposes monthly averages by batch.
