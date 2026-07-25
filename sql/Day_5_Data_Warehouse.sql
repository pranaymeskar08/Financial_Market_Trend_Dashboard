CREATE DATABASE financial_market_db;


-- $$$$$$$$$$ Create Schemas $$$$$$$$$$$$$$$$$
CREATE SCHEMA raw;

CREATE SCHEMA staging;

CREATE SCHEMA analytics;

-- ######### 
SELECT schema_name

FROM information_schema.schemata

ORDER BY schema_name;

-- ############# CREATE STAGGING TABLE ###############
DROP TABLE IF EXISTS market_data_cleaned;

CREATE TABLE market_data_cleaned
(
    "Ticker" VARCHAR(20),
    "Asset_Class" VARCHAR(50),
    "Date" DATE,

    "Open" DOUBLE PRECISION,
    "High" DOUBLE PRECISION,
    "Low" DOUBLE PRECISION,
    "Close" DOUBLE PRECISION,
    "Adj_Close" DOUBLE PRECISION,

    "Volume" BIGINT,

    "Downloaded_At" TIMESTAMP
);

-- ############# VERIFY THE TABLE ########
SELECT COUNT(*)
FROM market_data_cleaned;

SELECT
    MIN("Volume"),
    MAX("Volume")
FROM market_data_cleaned;


-- ######### PREVIEW THE DATA ###########
SELECT
    "Ticker",
    "Date",
    "Open",
    "High",
    "Low",
    "Close"
FROM market_data_cleaned
LIMIT 10;

-- ### VERIFY DISTINCT ASSETS ######
SELECT DISTINCT
    "Ticker"
FROM market_data_cleaned
ORDER BY "Ticker";

-- ### Count Record Per Assets ####
SELECT
    "Ticker",
    COUNT(*) AS total_rows
FROM market_data_cleaned
GROUP BY "Ticker"
ORDER BY "Ticker";

-- #### Check Date Range ########
SELECT
    MIN("Date") AS start_date,
    MAX("Date") AS end_date
FROM market_data_cleaned;

--#### Verify Asset Classes ####
SELECT
    "Asset_Class",
    COUNT(*) AS total_rows
FROM market_data_cleaned
GROUP BY "Asset_Class"
ORDER BY "Asset_Class";

--- ### Check for the null values ####
SELECT
    COUNT(*) AS total_rows,
    COUNT("Ticker") AS ticker_not_null,
    COUNT("Date") AS date_not_null,
    COUNT("Open") AS open_not_null,
    COUNT("High") AS high_not_null,
    COUNT("Low") AS low_not_null,
    COUNT("Close") AS close_not_null,
    COUNT("Adj_Close") AS adj_close_not_null,
    COUNT("Volume") AS volume_not_null
FROM market_data_cleaned;

-- #### Finding Rows Continuing Null values ####
SELECT *
FROM market_data_cleaned
WHERE
    "Ticker" IS NULL
    OR "Date" IS NULL
    OR "Open" IS NULL
    OR "High" IS NULL
    OR "Low" IS NULL
    OR "Close" IS NULL
    OR "Adj_Close" IS NULL
    OR "Volume" IS NULL;

-- ## For Duplicate Reords ###
SELECT
    "Ticker",
    "Date",
    COUNT(*) AS duplicate_count
FROM market_data_cleaned
GROUP BY
    "Ticker",
    "Date"
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

--- #### Count Duplicate Records 
SELECT
    COUNT(*) AS duplicate_groups
FROM
(
    SELECT
        "Ticker",
        "Date"
    FROM market_data_cleaned
    GROUP BY
        "Ticker",
        "Date"
    HAVING COUNT(*) > 1
) duplicates;

--- #### Check Negative Prices #####
SELECT *
FROM market_data_cleaned
WHERE
    "Open" < 0
    OR "High" < 0
    OR "Low" < 0
    OR "Close" < 0
    OR "Adj_Close" < 0;

-- #### Check Negative Volumes ###
SELECT *
FROM market_data_cleaned
WHERE "Volume" < 0;

--- #### Very High Price Logic ####
SELECT *
FROM market_data_cleaned
WHERE
    "High" < "Open"
    OR "High" < "Low"
    OR "High" < "Close";

---#### Count Record By Year ####
SELECT
    EXTRACT(YEAR FROM "Date") AS year,
    COUNT(*) AS total_records
FROM market_data_cleaned
GROUP BY year
ORDER BY year;

---### Count Records by Asset Class and Year ####
SELECT
    "Asset_Class",
    EXTRACT(YEAR FROM "Date") AS year,
    COUNT(*) AS total_records
FROM market_data_cleaned
GROUP BY
    "Asset_Class",
    year
ORDER BY
    "Asset_Class",
    year;

----######## Create Data Quality Summary Review ####
CREATE OR REPLACE VIEW market_data_quality_summary AS
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT "Ticker") AS total_assets,
    MIN("Date") AS start_date,
    MAX("Date") AS end_date,
    MIN("Volume") AS min_volume,
    MAX("Volume") AS max_volume
FROM market_data_cleaned;


SELECT *
FROM market_data_quality_summary;

--- #### Creating the feature Table
DROP TABLE IF EXISTS market_features;

CREATE TABLE market_features
(
    "Ticker" VARCHAR(50),
    "Asset_Class" VARCHAR(50),
    "Date" DATE,

    "Close" DOUBLE PRECISION,

    "Daily_Return" DOUBLE PRECISION,

    "ma_5" DOUBLE PRECISION,
    "ma_20" DOUBLE PRECISION,

    "rolling_volatility" DOUBLE PRECISION,

    "rsi_14" DOUBLE PRECISION
);

--########## VERIFY TABLE CREATION #####
SELECT *
FROM market_features
LIMIT 5;

---### Insert Daily Returns #####
INSERT INTO market_features
(
    "Ticker",
    "Asset_Class",
    "Date",
    "Close",
    "Daily_Return"
)
SELECT
    "Ticker",
    "Asset_Class",
    "Date",
    "Close",

    (
        ("Close" -
        LAG("Close") OVER
        (
            PARTITION BY "Ticker"
            ORDER BY "Date"
        ))
        /
        LAG("Close") OVER
        (
            PARTITION BY "Ticker"
            ORDER BY "Date"
        )
    ) * 100

FROM market_data_cleaned;

---###### Verify Daily Returns #####
SELECT
    "Ticker",
    "Date",
    "Close",
    "Daily_Return"
FROM market_features
WHERE "Ticker"='AAPL'
ORDER BY "Date"
LIMIT 10;

-- ##### POPULATE MOVING AVAERAGES #####
UPDATE market_features mf
SET
    "ma_5" = calc.ma_5,
    "ma_20" = calc.ma_20
FROM
(
    SELECT
        "Ticker",
        "Date",

        AVG("Close") OVER
        (
            PARTITION BY "Ticker"
            ORDER BY "Date"
            ROWS BETWEEN 4 PRECEDING AND CURRENT ROW
        ) AS ma_5,

        AVG("Close") OVER
        (
            PARTITION BY "Ticker"
            ORDER BY "Date"
            ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
        ) AS ma_20

    FROM market_data_cleaned
) calc

WHERE
    mf."Ticker" = calc."Ticker"
    AND mf."Date" = calc."Date";

---######## Verify Moving Averages ####
SELECT
    "Ticker",
    "Date",
    "Close",
    "ma_5",
    "ma_20"
FROM market_features
WHERE "Ticker"='AAPL'
ORDER BY "Date"
LIMIT 25;

--- ####### Calculate Rolling Volatility ######
UPDATE market_features mf
SET
    "rolling_volatility" = calc.volatility
FROM
(
    SELECT
        "Ticker",
        "Date",

        STDDEV("Daily_Return") OVER
        (
            PARTITION BY "Ticker"
            ORDER BY "Date"
            ROWS BETWEEN 19 PRECEDING
            AND CURRENT ROW
        ) AS volatility

    FROM market_features
) calc

WHERE
    mf."Ticker" = calc."Ticker"
    AND mf."Date" = calc."Date";

---###### Verify Volatility ######
SELECT
    "Ticker",
    "Date",
    "Daily_Return",
    "rolling_volatility"
FROM market_features
WHERE "Ticker"='AAPL'
ORDER BY "Date"
LIMIT 30;

--- ###### Temporary RSI Placeholder ######
UPDATE market_features
SET "rsi_14" = NULL;

SELECT *
FROM market_features
LIMIT 20;


---######### Create Assets Summary 
CREATE OR REPLACE VIEW asset_summary AS

SELECT

    "Ticker",

    "Asset_Class",

    COUNT(*) AS trading_days,

    ROUND(AVG("Close")::numeric,2) AS average_close,

    ROUND(MAX("Close")::numeric,2) AS highest_close,

    ROUND(MIN("Close")::numeric,2) AS lowest_close,

    SUM("Volume") AS total_volume,

    ROUND(AVG("Daily_Return")::numeric,4) AS average_return,

    ROUND(STDDEV("Daily_Return")::numeric,4) AS volatility

FROM market_features

GROUP BY

    "Ticker",

    "Asset_Class"

ORDER BY

    "Ticker";
    
    
-- ######## 
    DROP TABLE IF EXISTS market_features;

CREATE TABLE market_features
(
    "Ticker" VARCHAR(20),

    "Asset_Class" VARCHAR(30),

    "Date" DATE,

    "Open" DOUBLE PRECISION,

    "High" DOUBLE PRECISION,

    "Low" DOUBLE PRECISION,

    "Close" DOUBLE PRECISION,

    "Adj_Close" DOUBLE PRECISION,

    "Volume" BIGINT,

    "Daily_Return" DOUBLE PRECISION,

    "ma_5" DOUBLE PRECISION,

    "ma_20" DOUBLE PRECISION,

    "rolling_volatility" DOUBLE PRECISION,

    "rsi_14" DOUBLE PRECISION
);

SELECT *
FROM market_features
LIMIT 5;


---####### INSERT INTO MARKET FEATURES


INSERT INTO market_features
(
    "Ticker",
    "Asset_Class",
    "Date",

    "Open",
    "High",
    "Low",
    "Close",
    "Adj_Close",
    "Volume"
)

SELECT

    "Ticker",

    "Asset_Class",

    "Date",

    "Open",

    "High",

    "Low",

    "Close",

    "Adj_Close",

    "Volume"

FROM market_data_cleaned

ORDER BY

    "Ticker",

    "Date";
    

---### Verify Import #####
SELECT *

FROM market_features

LIMIT 10;


---### Calculate Daily return 
UPDATE market_features mf

SET "Daily_Return" = calc.daily_return

FROM
(
    SELECT

        "Ticker",

        "Date",

        (
            (
                "Close"
                -
                LAG("Close")
                OVER
                (
                    PARTITION BY "Ticker"

                    ORDER BY "Date"
                )
            )

            /

            LAG("Close")
            OVER
            (
                PARTITION BY "Ticker"

                ORDER BY "Date"
            )

        ) * 100

        AS daily_return

    FROM market_features

) calc

WHERE

mf."Ticker" = calc."Ticker"

AND

mf."Date" = calc."Date";


---##### Verify Daily Return

SELECT

"Ticker",

"Date",

"Close",

"Daily_Return"

FROM market_features

WHERE "Ticker"='AAPL'

ORDER BY "Date"

LIMIT 15;


---##### Calculate 5-Day and 20-Day Moving Averages #####
UPDATE market_features mf

SET

"ma_5" = calc.ma5,

"ma_20" = calc.ma20

FROM
(
    SELECT

        "Ticker",

        "Date",

        AVG("Close")
        OVER
        (
            PARTITION BY "Ticker"

            ORDER BY "Date"

            ROWS BETWEEN 4 PRECEDING

            AND CURRENT ROW
        ) AS ma5,

        AVG("Close")
        OVER
        (
            PARTITION BY "Ticker"

            ORDER BY "Date"

            ROWS BETWEEN 19 PRECEDING

            AND CURRENT ROW
        ) AS ma20

    FROM market_features

) calc

WHERE

mf."Ticker"=calc."Ticker"

AND

mf."Date"=calc."Date";

---##### Verify Moving Averages #######
SELECT

"Ticker",

"Date",

"Close",

"ma_5",

"ma_20"

FROM market_features

WHERE "Ticker"='AAPL'

ORDER BY "Date"

LIMIT 30;

---########### Calculate Rolling Volatility ######
UPDATE market_features mf

SET

"rolling_volatility" = calc.volatility

FROM
(
    SELECT

        "Ticker",

        "Date",

        STDDEV("Daily_Return")

        OVER
        (
            PARTITION BY "Ticker"

            ORDER BY "Date"

            ROWS BETWEEN 19 PRECEDING

            AND CURRENT ROW
        )

        AS volatility

    FROM market_features

) calc

WHERE

mf."Ticker"=calc."Ticker"

AND

mf."Date"=calc."Date";

---########### Verify rolling volatility 
SELECT

"Ticker",

"Date",

"Daily_Return",

"rolling_volatility"

FROM market_features

WHERE "Ticker"='AAPL'

ORDER BY "Date"

LIMIT 30;

---#### Initialize RSI #######
UPDATE market_features

SET "rsi_14" = NULL;

SELECT *

FROM market_features

LIMIT 20;



---#####################################################
CREATE OR REPLACE VIEW market_data_quality_summary AS

SELECT

COUNT(*) AS total_rows,

COUNT(DISTINCT "Ticker") AS total_assets,

MIN("Date") AS start_date,

MAX("Date") AS end_date,

MIN("Volume") AS min_volume,

MAX("Volume") AS max_volume,

ROUND(AVG("Close")::numeric,2) AS average_close_price

FROM market_data_cleaned;

SELECT *

FROM market_data_quality_summary;

----################################# create asset summary view
CREATE OR REPLACE VIEW asset_summary AS

SELECT

    "Ticker",

    "Asset_Class",

    COUNT(*) AS trading_days,

    ROUND(AVG("Close")::numeric,2) AS average_close,

    ROUND(MAX("Close")::numeric,2) AS highest_close,

    ROUND(MIN("Close")::numeric,2) AS lowest_close,

    SUM("Volume") AS total_volume,

    ROUND(AVG("Daily_Return")::numeric,4) AS average_daily_return,

    ROUND(STDDEV("Daily_Return")::numeric,4) AS volatility

FROM market_features

GROUP BY

    "Ticker",

    "Asset_Class"

ORDER BY

    "Ticker";
    
SELECT *

FROM asset_summary;


---############ Create Monthly Returns View #######
CREATE OR REPLACE VIEW monthly_returns AS

SELECT

    "Ticker",

    "Asset_Class",

    DATE_TRUNC('month',"Date") AS month,

    ROUND(

        AVG("Daily_Return")::numeric,

        4

    ) AS average_monthly_return,

    ROUND(

        AVG("Close")::numeric,

        2

    ) AS average_monthly_close

FROM market_features

GROUP BY

    "Ticker",

    "Asset_Class",

    DATE_TRUNC('month',"Date")

ORDER BY

    "Ticker",

    month;
    
    
SELECT *

FROM monthly_returns

LIMIT 20;

---########## Create Yearly Returns ########
CREATE OR REPLACE VIEW yearly_returns AS

SELECT

    "Ticker",

    "Asset_Class",

    EXTRACT(YEAR FROM "Date") AS year,

    ROUND(

        AVG("Daily_Return")::numeric,

        4

    ) AS average_return,

    ROUND(

        AVG("Close")::numeric,

        2

    ) AS average_close

FROM market_features

GROUP BY

    "Ticker",

    "Asset_Class",

    EXTRACT(YEAR FROM "Date")

ORDER BY

    "Ticker",

    year;
    
SELECT *

FROM yearly_returns;


---###### Create Top Gainers View #####
CREATE OR REPLACE VIEW top_gainers AS

SELECT

    "Ticker",

    "Asset_Class",

    "Date",

    "Close",

    "Daily_Return"

FROM market_features

WHERE "Daily_Return" IS NOT NULL

ORDER BY

    "Daily_Return" DESC

LIMIT 100;

SELECT *

FROM top_gainers;

--############## Create Top Losers View ###
CREATE OR REPLACE VIEW top_losers AS

SELECT

    "Ticker",

    "Asset_Class",

    "Date",

    "Close",

    "Daily_Return"

FROM market_features

WHERE "Daily_Return" IS NOT NULL

ORDER BY

    "Daily_Return" ASC

LIMIT 100;


SELECT *

FROM top_losers;



---############ Create Volatitlity Summary 
CREATE OR REPLACE VIEW volatility_summary AS

SELECT

    "Ticker",

    "Asset_Class",

    ROUND(

        STDDEV("Daily_Return")::numeric,

        4

    ) AS volatility,

    ROUND(

        AVG("Daily_Return")::numeric,

        4

    ) AS average_return

FROM market_features

GROUP BY

    "Ticker",

    "Asset_Class"

ORDER BY

    volatility DESC;
    
    
SELECT *

FROM volatility_summary;


--########### Creating Dashboard Dataset
DROP VIEW IF EXISTS dashboard_dataset;

CREATE OR REPLACE VIEW dashboard_dataset AS

SELECT

    mf."Ticker",
    mf."Asset_Class",
    mf."Date",

    mf."Open",
    mf."High",
    mf."Low",
    mf."Close",
    mf."Adj_Close",
    mf."Volume",

    mf."Daily_Return",
    mf."ma_5",
    mf."ma_20",
    mf."rolling_volatility",
    mf."rsi_14",

    a.trading_days,
    a.average_close,
    a.highest_close,
    a.lowest_close,
    a.total_volume,
    a.average_daily_return,
    a.volatility

FROM market_features mf

INNER JOIN asset_summary a

ON mf."Ticker" = a."Ticker";

--#### Verify dataset #####
SELECT *

FROM dashboard_dataset

LIMIT 20;

SELECT COUNT(*)

FROM dashboard_dataset;



SELECT *

FROM dashboard_dataset

WHERE "Ticker"='AAPL'

ORDER BY "Date"

LIMIT 15;




SELECT *
FROM dashboard_dataset;