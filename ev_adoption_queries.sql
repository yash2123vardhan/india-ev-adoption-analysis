-- EV adoption among young Indian consumers: SQL analysis
-- Source: "Electric Vehicle Adoption among Young Indian Consumers" (survey 2019, n = 95; revised 2026)
-- Runs in SQLite 3.35+ and PostgreSQL. Run PART 1 once, then any query in PART 2 on its own.
--
-- The individual survey responses are not available, only the totals printed in the paper.
-- So these queries can check shares, ranges and totals. They cannot cross two questions,
-- for example intent by age.

-- ============================================================
-- PART 1. TABLES AND VIEW
-- ============================================================

DROP VIEW  IF EXISTS survey_shares;
DROP TABLE IF EXISTS survey_answers;
DROP TABLE IF EXISTS survey_numbers;
DROP TABLE IF EXISTS likert_charts;
DROP TABLE IF EXISTS market_2026;
DROP TABLE IF EXISTS paper_figures;

-- One row per answer. answer_group joins answers that the paper reads together.
CREATE TABLE survey_answers (
  question     VARCHAR(4)   NOT NULL,
  topic        VARCHAR(40)  NOT NULL,
  answer       VARCHAR(40)  NOT NULL,
  answer_group VARCHAR(40)  NOT NULL,
  respondents  INTEGER      NOT NULL,
  count_source VARCHAR(40)  NOT NULL,
  PRIMARY KEY (question, answer)
);

INSERT INTO survey_answers VALUES
  ('Q3',  'Owns an EV',        'Yes',                   'Owns an EV',         1,  'stated in paper'),
  ('Q3',  'Owns an EV',        'No',                    'Does not own one',   94, 'stated in paper'),
  ('Q4',  'Would buy an EV',   'Yes',                   'Open to buying',     37, 'rebuilt from chart (Table 3)'),
  ('Q4',  'Would buy an EV',   'Maybe',                 'Open to buying',     41, 'rebuilt from chart (Table 3)'),
  ('Q4',  'Would buy an EV',   'No',                    'Not open',           17, 'rebuilt from chart (Table 3)'),
  ('Q6',  'Main drawback',     'Few charging stations', 'Charging',           52, 'stated in paper (Table 4)'),
  ('Q6',  'Main drawback',     'Recharging takes time', 'Charging',           23, 'stated in paper (Table 4)'),
  ('Q6',  'Main drawback',     'High purchase cost',    'Purchase cost',      20, 'stated in paper (Table 4)'),
  ('Q10', 'EV market outlook', 'Success',               'Success or neutral', 45, 'stated in paper'),
  ('Q10', 'EV market outlook', 'Neutral',               'Success or neutral', 45, 'stated in paper'),
  ('Q10', 'EV market outlook', 'Failure',               'Failure',            5,  'stated in paper');

-- Summary statistics for the two numeric questions.
CREATE TABLE survey_numbers (
  question  VARCHAR(4)    PRIMARY KEY,
  topic     VARCHAR(40)   NOT NULL,
  n         INTEGER       NOT NULL,
  mean      DECIMAL(6,2)  NOT NULL,
  sd        DECIMAL(6,2)  NOT NULL,
  median    DECIMAL(6,2)  NOT NULL,
  mode      DECIMAL(6,2)  NOT NULL,
  lowest    DECIMAL(6,2)  NOT NULL,
  highest   DECIMAL(6,2)  NOT NULL,
  skewness  DECIMAL(6,2)  NOT NULL
);

INSERT INTO survey_numbers VALUES
  ('Q1', 'Age in years',              95, 22.13, 7.25,  20, 19, 15, 48, 2.53),
  ('Q7', 'Price premium in percent',  95, 18.91, 14.17, 15, 10, 0,  70, 1.72);

-- Percentages printed on the original pie charts for Q9 and Q12 (Section 6.6).
CREATE TABLE likert_charts (
  question    VARCHAR(4)  NOT NULL,
  scale_point INTEGER     NOT NULL,
  chart_pct   INTEGER     NOT NULL,
  PRIMARY KEY (question, scale_point)
);

INSERT INTO likert_charts VALUES
  ('Q9', 1, 7),  ('Q9', 2, 13),  ('Q9', 3, 20),  ('Q9', 4, 27),  ('Q9', 5, 33),
  ('Q12', 1, 7), ('Q12', 2, 13), ('Q12', 3, 20), ('Q12', 4, 27), ('Q12', 5, 33);

-- Market figures quoted in Sections 7.2 to 7.5.
CREATE TABLE market_2026 (
  metric     VARCHAR(30)    NOT NULL,
  segment    VARCHAR(40)    NOT NULL,
  period     VARCHAR(20)    NOT NULL,
  value      DECIMAL(14,2)  NOT NULL,
  cited_from VARCHAR(60)    NOT NULL,
  PRIMARY KEY (metric, segment, period)
);

INSERT INTO market_2026 VALUES
  ('ev_share_pct',        'Three-wheelers',          'FY2026',    61.0,     'Autocar Professional 2026c'),
  ('ev_share_pct',        'All vehicles',            'FY2026',    8.3,      'Table 6'),
  ('ev_share_pct',        'All vehicles',            'FY2025',    7.5,      'Table 6'),
  ('ev_share_pct',        'Two-wheelers',            'FY2026',    6.5,      'Autocar Professional 2026c'),
  ('ev_share_pct',        'Cars',                    'FY2026',    4.3,      'Autocar Professional 2026c'),
  ('ev_share_pct',        'Cars under Rs 12 lakh',   'Feb 2026',  1.6,      'Section 7.3'),
  ('public_chargers',     'All vehicles',            'Mar 2026',  52718,    'Section 7.2'),
  ('registered_evs',      'All vehicles',            'Jul 2026',  10000000, 'Section 7.2 (paper says over 10 million)');

-- Results printed in the paper, used by query 11 to check this file against it.
CREATE TABLE paper_figures (
  question VARCHAR(4)   NOT NULL,
  level    VARCHAR(10)  NOT NULL,
  label    VARCHAR(40)  NOT NULL,
  share    DECIMAL(5,1) NOT NULL,
  low      DECIMAL(5,1) NOT NULL,
  high     DECIMAL(5,1) NOT NULL
);

INSERT INTO paper_figures VALUES
  ('Q4',  'answer', 'Yes',                   38.9, 29.8, 49.0),
  ('Q4',  'answer', 'Maybe',                 43.2, 33.7, 53.2),
  ('Q4',  'answer', 'No',                    17.9, 11.5, 26.8),
  ('Q4',  'group',  'Open to buying',        82.1, 73.2, 88.5),
  ('Q6',  'answer', 'Few charging stations', 54.7, 44.7, 64.4),
  ('Q6',  'answer', 'Recharging takes time', 24.2, 16.7, 33.7),
  ('Q6',  'answer', 'High purchase cost',    21.1, 14.1, 30.3),
  ('Q10', 'answer', 'Success',               47.4, 37.6, 57.3),
  ('Q10', 'answer', 'Failure',               5.3,  2.3,  11.7);

-- Share of respondents and its 95% range (Wilson interval, z = 1.96),
-- for each answer and for each group of answers.
CREATE VIEW survey_shares AS
WITH counts AS (
  SELECT question, topic, 'answer' AS level, answer AS label, respondents AS k
  FROM survey_answers
  UNION ALL
  SELECT question, topic, 'group', answer_group, SUM(respondents)
  FROM survey_answers
  GROUP BY question, topic, answer_group
),
totals AS (
  SELECT question, SUM(respondents) AS n
  FROM survey_answers
  GROUP BY question
),
p AS (
  SELECT c.question, c.topic, c.level, c.label, c.k, t.n,
         1.0 * c.k / t.n AS share, 1.96 AS z
  FROM counts c
  JOIN totals t ON t.question = c.question
)
SELECT question, topic, level, label, k AS respondents, n,
       ROUND(CAST(100 * share AS NUMERIC), 1) AS share_pct,
       ROUND(CAST(100 * (share + z*z/(2*n) - z*SQRT(share*(1-share)/n + z*z/(4.0*n*n)))
             / (1 + z*z/n) AS NUMERIC), 1) AS low_pct,
       ROUND(CAST(100 * (share + z*z/(2*n) + z*SQRT(share*(1-share)/n + z*z/(4.0*n*n)))
             / (1 + z*z/n) AS NUMERIC), 1) AS high_pct
FROM p;

-- ============================================================
-- PART 2. QUERIES
-- ============================================================

-- @1 Do the answers to every question add up to 95 people?
SELECT question, topic, SUM(respondents) AS total,
       CASE WHEN SUM(respondents) = 95 THEN 'OK' ELSE 'CHECK' END AS result
FROM survey_answers
GROUP BY question, topic
ORDER BY CAST(SUBSTR(question, 2) AS INTEGER);

-- @2 How many would buy an EV? (RQ1)
SELECT label, respondents, share_pct, low_pct, high_pct
FROM survey_shares
WHERE question = 'Q4' AND level = 'answer'
ORDER BY respondents DESC;

-- @3 How big is the gap between being open to an EV and owning one? (H1)
SELECT label, respondents, share_pct, low_pct, high_pct
FROM survey_shares
WHERE level = 'group'
  AND label IN ('Open to buying', 'Owns an EV')
ORDER BY respondents DESC;

-- @4 Which drawback matters most? (RQ2)
SELECT RANK() OVER (ORDER BY respondents DESC) AS place,
       label, respondents, share_pct, low_pct, high_pct,
       CASE WHEN low_pct  > 100.0 / 3 THEN 'above equal split'
            WHEN high_pct < 100.0 / 3 THEN 'below equal split'
            ELSE 'could be equal' END AS against_equal_split
FROM survey_shares
WHERE question = 'Q6' AND level = 'answer'
ORDER BY place;

-- @5 Could the drawback answers be an even split by chance? (H2, chi-square test)
WITH expected AS (
  SELECT SUM(respondents) / 3.0 AS e
  FROM survey_answers WHERE question = 'Q6'
),
test AS (
  SELECT SUM((respondents - e) * (respondents - e) / e) AS chi2
  FROM survey_answers, expected
  WHERE question = 'Q6'
)
SELECT ROUND(CAST(chi2 AS NUMERIC), 1)          AS chi_square,
       2                                        AS degrees_of_freedom,
       ROUND(CAST(EXP(-chi2 / 2) AS NUMERIC), 5) AS p_value  -- exact for 2 degrees of freedom
FROM test;

-- @6 Is second place (charging time) really ahead of third (purchase cost)?
-- chi-square with 1 degree of freedom: a real difference needs more than 3.84
SELECT a.respondents AS charging_time, b.respondents AS purchase_cost,
       ROUND(CAST(1.0 * (a.respondents - b.respondents) * (a.respondents - b.respondents)
             / (a.respondents + b.respondents) AS NUMERIC), 2) AS chi_square,
       3.84 AS needed
FROM survey_answers a
JOIN survey_answers b ON b.question = a.question
WHERE a.question = 'Q6'
  AND a.answer = 'Recharging takes time'
  AND b.answer = 'High purchase cost';

-- @7 How much extra would people pay? (RQ3, H3)
SELECT topic, median, mean,
       ROUND(CAST(mean - 1.9855 * sd / SQRT(n) AS NUMERIC), 1) AS mean_low,   -- t value for 94 df
       ROUND(CAST(mean + 1.9855 * sd / SQRT(n) AS NUMERIC), 1) AS mean_high,
       mode, lowest, highest, skewness,
       CASE WHEN median < mean AND skewness > 0
            THEN 'a few high answers pull the mean up'
            ELSE 'no right skew' END AS reading
FROM survey_numbers
WHERE question = 'Q7';

-- @8 What did people expect from the EV market? (RQ4, H4)
SELECT label, respondents, share_pct, low_pct, high_pct
FROM survey_shares
WHERE question = 'Q10' AND level = 'answer'
ORDER BY CASE label WHEN 'Success' THEN 1 WHEN 'Neutral' THEN 2 ELSE 3 END;

-- @9 Do the Q9 and Q12 charts show real answers?
-- If the chart plotted the scale values 1 to 5, each slice is value / 15.
SELECT scale_point,
       MAX(CASE WHEN question = 'Q9'  THEN chart_pct END) AS q9_chart_pct,
       MAX(CASE WHEN question = 'Q12' THEN chart_pct END) AS q12_chart_pct,
       ROUND(CAST(100.0 * scale_point / 15 AS NUMERIC), 0) AS scale_value_pct
FROM likert_charts
GROUP BY scale_point
ORDER BY scale_point;

-- @10 Which vehicles went electric by 2026? (share of sales within each segment)
SELECT segment, period, value AS ev_share_pct
FROM market_2026
WHERE metric = 'ev_share_pct' AND period <> 'FY2025'
ORDER BY value DESC;

-- @11 How many EVs share one public charger?
SELECT ROUND(CAST(1.0 * e.value / c.value AS NUMERIC), 0) AS evs_per_public_charger
FROM market_2026 e, market_2026 c
WHERE e.metric = 'registered_evs' AND c.metric = 'public_chargers';

-- @12 Do these queries match the paper?
SELECT s.question, s.label,
       s.share_pct, p.share AS paper_share,
       s.low_pct,   p.low   AS paper_low,
       s.high_pct,  p.high  AS paper_high,
       CASE WHEN ABS(s.share_pct - p.share) < 0.05
             AND ABS(s.low_pct   - p.low)   < 0.05
             AND ABS(s.high_pct  - p.high)  < 0.05
            THEN 'match' ELSE 'DIFFERENT' END AS result
FROM paper_figures p
JOIN survey_shares s
  ON s.question = p.question AND s.level = p.level AND s.label = p.label
ORDER BY CAST(SUBSTR(s.question, 2) AS INTEGER), s.respondents DESC;
