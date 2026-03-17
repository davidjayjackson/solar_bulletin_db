PRAGMA foreign_keys = ON;

-- Source QMD files used to derive this schema
CREATE TABLE qmd_source (
    qmd_id INTEGER PRIMARY KEY,
    filename TEXT NOT NULL UNIQUE,
    title TEXT,
    purpose TEXT NOT NULL
);

CREATE TABLE month_batch (
    batch_id INTEGER PRIMARY KEY,
    ex_id TEXT NOT NULL,                 -- e.g. 202602
    version TEXT NOT NULL DEFAULT '00',
    source_csv_name TEXT,
    shapley_rdata_name TEXT,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (ex_id, version)
);

CREATE TABLE observer (
    observer_id INTEGER PRIMARY KEY,
    observer_code TEXT NOT NULL UNIQUE,
    observer_name TEXT
);

CREATE TABLE seeing_code (
    seeing_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE observation_method (
    method_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE instrument_type (
    instrument_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE filter_type (
    filter_code TEXT PRIMARY KEY,
    description TEXT
);

CREATE TABLE sunspot_name (
    spot_name TEXT PRIMARY KEY
);

-- Core imported/scrubbed observation row from 1_importScrub.qmd
CREATE TABLE monthly_observation (
    observation_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL,
    jd REAL,
    year INTEGER,
    month_num INTEGER,
    day_num INTEGER,
    observer_id INTEGER,
    spot_name TEXT,
    seeing_code TEXT,
    g INTEGER,                     -- groups
    s INTEGER,                     -- spots
    w INTEGER,                     -- raw wolf number
    hupdate TEXT,
    method_code TEXT,
    instrument_code TEXT,
    aperture REAL,
    filter_code TEXT,
    eyepiece REAL,
    focal_length REAL,
    unit TEXT,
    magnification REAL,
    kupdate TEXT,
    k_factor REAL,
    ow INTEGER,                    -- bulletin weight substitute
    sidc INTEGER,
    UNIQUE (batch_id, jd, observer_id, spot_name),
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE,
    FOREIGN KEY (observer_id) REFERENCES observer(observer_id) ON DELETE SET NULL,
    FOREIGN KEY (spot_name) REFERENCES sunspot_name(spot_name) ON DELETE SET NULL,
    FOREIGN KEY (seeing_code) REFERENCES seeing_code(seeing_code) ON DELETE SET NULL,
    FOREIGN KEY (method_code) REFERENCES observation_method(method_code) ON DELETE SET NULL,
    FOREIGN KEY (instrument_code) REFERENCES instrument_type(instrument_code) ON DELETE SET NULL,
    FOREIGN KEY (filter_code) REFERENCES filter_type(filter_code) ON DELETE SET NULL
);

CREATE INDEX idx_monthly_observation_batch_day ON monthly_observation(batch_id, day_num);
CREATE INDEX idx_monthly_observation_observer ON monthly_observation(observer_id);
CREATE INDEX idx_monthly_observation_spot ON monthly_observation(spot_name);

-- Export corresponding to RawMinAvgMax table in 1_importScrub.qmd
CREATE TABLE daily_raw_summary (
    daily_raw_summary_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL,
    day_num INTEGER NOT NULL,
    submissions INTEGER,
    raw_min REAL,
    raw_avg REAL,
    raw_max REAL,
    UNIQUE (batch_id, day_num),
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE
);

-- Observer summary generated in 3_shapley.qmd
CREATE TABLE observer_month_summary (
    observer_month_summary_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL,
    observer_id INTEGER NOT NULL,
    submission_count INTEGER NOT NULL,
    UNIQUE (batch_id, observer_id),
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE,
    FOREIGN KEY (observer_id) REFERENCES observer(observer_id) ON DELETE CASCADE
);

-- Daily American Relative Sunspot Number (Ra) output from 3_shapley.qmd
CREATE TABLE daily_ra_summary (
    daily_ra_summary_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL,
    day_num INTEGER NOT NULL,
    num_observers INTEGER,
    raw_avg REAL,
    ra_value REAL,
    UNIQUE (batch_id, day_num),
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE
);

-- Monthly aggregate produced in 3_shapley.qmd and appended to NOAA/monthly.csv
CREATE TABLE monthly_ra_summary (
    monthly_ra_summary_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL UNIQUE,
    avg_num_observers REAL,
    avg_raw REAL,
    avg_ra REAL,
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE
);

-- NOAA archive tables from 3_shapley.qmd
CREATE TABLE noaa_daily_archive (
    noaa_daily_archive_id INTEGER PRIMARY KEY,
    year INTEGER NOT NULL,
    month_num INTEGER NOT NULL,
    day_num INTEGER NOT NULL,
    ra_value REAL NOT NULL,
    source_batch_id INTEGER,
    UNIQUE (year, month_num, day_num),
    FOREIGN KEY (source_batch_id) REFERENCES month_batch(batch_id) ON DELETE SET NULL
);

CREATE TABLE noaa_monthly_archive (
    noaa_monthly_archive_id INTEGER PRIMARY KEY,
    year INTEGER NOT NULL,
    month_num INTEGER NOT NULL,
    ra_value REAL NOT NULL,
    source_batch_id INTEGER,
    UNIQUE (year, month_num),
    FOREIGN KEY (source_batch_id) REFERENCES month_batch(batch_id) ON DELETE SET NULL
);

-- GOES X-ray flare classes from 4_SIDs.qmd
CREATE TABLE flare_class (
    flare_class_code TEXT PRIMARY KEY
);

CREATE TABLE goes_daily_flare_count (
    goes_daily_flare_count_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL,
    day_num INTEGER NOT NULL,
    flare_class_code TEXT NOT NULL,
    flare_count INTEGER NOT NULL,
    UNIQUE (batch_id, day_num, flare_class_code),
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE,
    FOREIGN KEY (flare_class_code) REFERENCES flare_class(flare_class_code) ON DELETE CASCADE
);

-- SID event counts from 4_SIDs.qmd
CREATE TABLE sid_rating (
    rating_code TEXT PRIMARY KEY
);

CREATE TABLE sid_rating_count (
    sid_rating_count_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL,
    rating_code TEXT NOT NULL,
    event_count INTEGER NOT NULL,
    UNIQUE (batch_id, rating_code),
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE,
    FOREIGN KEY (rating_code) REFERENCES sid_rating(rating_code) ON DELETE CASCADE
);

-- Optional catalog of EDA outputs implied by 2_EDA.qmd
CREATE TABLE eda_artifact (
    eda_artifact_id INTEGER PRIMARY KEY,
    batch_id INTEGER NOT NULL,
    artifact_type TEXT NOT NULL,     -- pairs_plot, qq_plot, box_plot, etc.
    artifact_name TEXT NOT NULL,
    output_path TEXT,
    UNIQUE (batch_id, artifact_type, artifact_name),
    FOREIGN KEY (batch_id) REFERENCES month_batch(batch_id) ON DELETE CASCADE
);

-- Helpful views
CREATE VIEW vw_observation_detail AS
SELECT
    mo.observation_id,
    mb.ex_id,
    mb.version,
    mo.jd,
    mo.year,
    mo.month_num,
    mo.day_num,
    ob.observer_code,
    ob.observer_name,
    mo.spot_name,
    mo.seeing_code,
    mo.g,
    mo.s,
    mo.w,
    mo.k_factor,
    mo.ow,
    mo.sidc,
    mo.method_code,
    mo.instrument_code,
    mo.filter_code
FROM monthly_observation mo
JOIN month_batch mb ON mb.batch_id = mo.batch_id
LEFT JOIN observer ob ON ob.observer_id = mo.observer_id;

CREATE VIEW vw_month_rollup AS
SELECT
    mb.ex_id,
    mb.version,
    mrs.avg_num_observers,
    mrs.avg_raw,
    mrs.avg_ra
FROM month_batch mb
LEFT JOIN monthly_ra_summary mrs ON mrs.batch_id = mb.batch_id;
