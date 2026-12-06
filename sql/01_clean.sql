-- 数据清洗：与 src/abtest/data.py 的 clean_ab_data() 口径一致
-- 运行方式：python -m abtest.sql_clean  （或在 DuckDB 中直接执行，路径相对仓库根目录）

-- 第 1 步：识别错配记录（对照组必须看旧页面，实验组必须看新页面）
CREATE OR REPLACE TABLE raw AS
SELECT * FROM read_csv_auto('data/raw/ab_data.csv', timestampformat = '%Y-%m-%d %H:%M:%S.%f');

CREATE OR REPLACE TABLE aligned AS
SELECT *
FROM raw
WHERE (("group" = 'control'   AND landing_page = 'old_page')
    OR ("group" = 'treatment' AND landing_page = 'new_page'));

-- 第 2 步：同一用户只保留首次曝光（随机化单位是用户，保证独立性）
CREATE OR REPLACE TABLE dedup AS
SELECT * EXCLUDE (rn)
FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY "timestamp") AS rn
    FROM aligned
)
WHERE rn = 1;

-- 第 3 步：关联国家，生成分析表
CREATE OR REPLACE TABLE clean AS
SELECT d.user_id, d."timestamp", d."group", d.landing_page, d.converted,
       c.country,
       CAST(d."timestamp" AS DATE)                 AS date,
       CAST(d."group" = 'treatment' AS INTEGER)    AS treatment
FROM dedup d
LEFT JOIN read_csv_auto('data/raw/countries.csv') c USING (user_id);

-- 清洗日志
CREATE OR REPLACE TABLE cleaning_log AS
SELECT
    (SELECT COUNT(*) FROM raw)                                   AS raw_rows,
    (SELECT COUNT(*) FROM raw) - (SELECT COUNT(*) FROM aligned)  AS mismatched_rows_removed,
    (SELECT COUNT(*) FROM aligned) - (SELECT COUNT(*) FROM dedup) AS duplicate_user_rows_removed,
    (SELECT COUNT(*) FROM clean WHERE country IS NULL)          AS missing_country,
    (SELECT COUNT(*) FROM clean)                                 AS clean_rows;
