-- 分析用汇总：依赖 01_clean.sql 生成的 clean 表

-- 错配记录从哪来：错配行的用户是否都出现了两次
CREATE OR REPLACE VIEW mismatch_origin AS
WITH user_rows AS (
    SELECT user_id, COUNT(*) AS n_rows FROM raw GROUP BY user_id
)
SELECT u.n_rows AS rows_per_user, COUNT(*) AS mismatched_rows
FROM raw r JOIN user_rows u USING (user_id)
WHERE NOT (("group" = 'control' AND landing_page = 'old_page')
        OR ("group" = 'treatment' AND landing_page = 'new_page'))
GROUP BY u.n_rows
ORDER BY rows_per_user;

-- 两组用户数与转化（z 检验和 SRM 检验的输入）
CREATE OR REPLACE VIEW group_summary AS
SELECT "group",
       COUNT(*)                     AS users,
       SUM(converted)               AS conversions,
       ROUND(AVG(converted), 6)     AS conversion_rate
FROM clean
GROUP BY "group"
ORDER BY "group";

-- 分国家 × 分组转化率（分群分析）
CREATE OR REPLACE VIEW country_summary AS
SELECT country, "group",
       COUNT(*) AS users, SUM(converted) AS conversions,
       ROUND(AVG(converted), 6) AS conversion_rate
FROM clean
GROUP BY country, "group"
ORDER BY country, "group";

-- 每日流量与转化（检查新奇效应 / 时间趋势）
CREATE OR REPLACE VIEW daily_summary AS
SELECT date, "group",
       COUNT(*) AS users,
       ROUND(AVG(converted), 6) AS conversion_rate
FROM clean
GROUP BY date, "group"
ORDER BY date, "group";
