{{
  config(
    materialized='table',
    partition_by={
      "field": "cohort_month",
      "data_type": "date",
      "granularity": "month"
    },
    cluster_by=["plan_tier", "region"],
    tags=['ltv', 'cohort', 'finance']
  )
}}

WITH customer_cohorts AS (
  SELECT
    DATE_TRUNC(c.onboarded_at, MONTH) AS cohort_month,
    c.customer_id,
    c.plan_tier,
    l.region_group AS region,
    l.channel,
    c.onboarded_at,
    c.churned_at,
    c.monthly_recurring_revenue AS starting_mrr,
    c.expansion_revenue,
    
    -- Months since acquisition (up to 12 months for analysis)
    DATE_DIFF(CURRENT_DATE(), c.onboarded_at, MONTH) AS months_since_acquisition,
    
    -- Churn flag
    CASE 
      WHEN c.churned_at IS NOT NULL THEN TRUE
      ELSE FALSE
    END AS has_churned,
    
    -- Current MRR (accounts for expansion/contraction)
    CASE
      WHEN c.churned_at IS NOT NULL THEN 0
      ELSE c.monthly_recurring_revenue + COALESCE(c.expansion_revenue, 0)
    END AS current_mrr
    
  FROM {{ ref('stg_customers') }} c
  JOIN {{ ref('stg_opportunities') }} o ON c.opportunity_id = o.opportunity_id
  JOIN {{ ref('stg_leads') }} l ON o.lead_id = l.lead_id
  WHERE c.onboarded_at >= DATE_SUB(CURRENT_DATE(), INTERVAL 24 MONTH)
),

monthly_cohort_metrics AS (
  SELECT
    cohort_month,
    plan_tier,
    region,
    channel,
    months_since_acquisition,
    
    -- Cohort size at each month
    COUNT(DISTINCT customer_id) AS cohort_size,
    
    -- Active customers (not churned by this month)
    COUNT(DISTINCT CASE 
      WHEN months_since_acquisition >= 0 
        AND (churned_at IS NULL 
          OR DATE_DIFF(churned_at, onboarded_at, MONTH) > months_since_acquisition)
      THEN customer_id 
    END) AS active_customers,
    
    -- Churned customers in this month
    COUNT(DISTINCT CASE 
      WHEN DATE_DIFF(churned_at, onboarded_at, MONTH) = months_since_acquisition
      THEN customer_id 
    END) AS churned_customers,
    
    -- MRR metrics
    SUM(CASE 
      WHEN months_since_acquisition >= 0 
        AND (churned_at IS NULL 
          OR DATE_DIFF(churned_at, onboarded_at, MONTH) > months_since_acquisition)
      THEN current_mrr 
    END) AS total_mrr,
    
    AVG(CASE 
      WHEN months_since_acquisition >= 0 
        AND (churned_at IS NULL 
          OR DATE_DIFF(churned_at, onboarded_at, MONTH) > months_since_acquisition)
      THEN current_mrr 
    END) AS avg_mrr,
    
    -- Expansion revenue
    SUM(CASE 
      WHEN months_since_acquisition >= 0 
        AND (churned_at IS NULL 
          OR DATE_DIFF(churned_at, onboarded_at, MONTH) > months_since_acquisition)
      THEN expansion_revenue 
    END) AS total_expansion
    
  FROM customer_cohorts
  WHERE months_since_acquisition BETWEEN 0 AND 12
  GROUP BY 1, 2, 3, 4, 5
),

cohort_retention AS (
  SELECT
    *,
    -- Retention rate (active / original cohort size)
    SAFE_DIVIDE(
      active_customers,
      FIRST_VALUE(cohort_size) OVER (
        PARTITION BY cohort_month, plan_tier, region, channel 
        ORDER BY months_since_acquisition
      )
    ) AS retention_rate,
    
    -- Churn rate
    SAFE_DIVIDE(
      churned_customers,
      LAG(active_customers, 1, cohort_size) OVER (
        PARTITION BY cohort_month, plan_tier, region, channel 
        ORDER BY months_since_acquisition
      )
    ) AS monthly_churn_rate,
    
    -- Cumulative revenue
    SUM(total_mrr) OVER (
      PARTITION BY cohort_month, plan_tier, region, channel 
      ORDER BY months_since_acquisition
    ) AS cumulative_revenue,
    
    -- Customer lifetime to date
    CASE 
      WHEN months_since_acquisition = 0 THEN 0
      ELSE AVG(months_since_acquisition) OVER (
        PARTITION BY cohort_month, plan_tier, region, channel 
        ORDER BY months_since_acquisition 
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
      )
    END AS avg_customer_lifetime
    
  FROM monthly_cohort_metrics
),

ltv_calculations AS (
  SELECT
    *,
    -- Simple LTV: Avg MRR * Expected Lifetime (based on churn)
    CASE 
      WHEN monthly_churn_rate > 0 THEN avg_mrr / monthly_churn_rate
      ELSE avg_mrr * 36  -- Conservative 3-year assumption if no churn
    END AS ltv_simple,
    
    -- Cohort-based LTV: Projected 12-month revenue
    avg_mrr * 12 * retention_rate AS ltv_12mo_projected,
    
    -- Actual LTV to date
    cumulative_revenue AS ltv_actual_to_date,
    
    -- Expansion-adjusted LTV
    (avg_mrr + SAFE_DIVIDE(total_expansion, active_customers)) * 12 * retention_rate AS ltv_with_expansion,
    
    -- Predictive LTV using survival analysis
    avg_mrr * 
      POWER(1 - monthly_churn_rate, months_since_acquisition) * 
      (1 / monthly_churn_rate) AS ltv_predictive
    
  FROM cohort_retention
)

SELECT
  *,
  -- LTV:CAC ratio (will be joined with CAC table)
  NULL AS ltv_cac_ratio,  -- Placeholder for join
  
  -- LTV efficiency score (0-100)
  100 * (ltv_12mo_projected / MAX(ltv_12mo_projected) OVER (
    PARTITION BY cohort_month
  )) AS ltv_efficiency_score,
  
  -- Growth score (expansion impact)
  SAFE_DIVIDE(total_expansion, total_mrr) * 100 AS expansion_impact_pct
  
FROM ltv_calculations
ORDER BY cohort_month DESC, months_since_acquisition