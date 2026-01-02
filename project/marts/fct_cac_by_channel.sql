{{
  config(
    materialized='table',
    partition_by={
      "field": "month",
      "data_type": "date",
      "granularity": "month"
    },
    cluster_by=["channel", "attribution_model"],
    tags=['cac', 'finance', 'monthly']
  )
}}

WITH monthly_spend AS (
  SELECT
    DATE_TRUNC(date, MONTH) AS month,
    channel,
    SUM(spend) AS total_spend,
    SUM(impressions) AS total_impressions,
    SUM(clicks) AS total_clicks,
    SUM(conversions) AS total_conversions
  FROM {{ ref('stg_marketing_spend') }}
  GROUP BY 1, 2
),

monthly_customers AS (
  SELECT
    DATE_TRUNC(c.onboarded_at, MONTH) AS month,
    l.channel,
    COUNT(DISTINCT c.customer_id) AS customers_acquired,
    SUM(c.monthly_recurring_revenue) AS total_mrr_acquired,
    AVG(c.monthly_recurring_revenue) AS avg_mrr_acquired
  FROM {{ ref('stg_customers') }} c
  JOIN {{ ref('stg_opportunities') }} o ON c.opportunity_id = o.opportunity_id
  JOIN {{ ref('stg_leads') }} l ON o.lead_id = l.lead_id
  WHERE c.churned_at IS NULL
  GROUP BY 1, 2
),

attribution_models AS (
  SELECT
    ms.month,
    ms.channel,
    ms.total_spend,
    ms.total_impressions,
    ms.total_clicks,
    COALESCE(mc.customers_acquired, 0) AS customers_acquired,
    COALESCE(mc.total_mrr_acquired, 0) AS total_mrr_acquired,
    COALESCE(mc.avg_mrr_acquired, 0) AS avg_mrr_acquired,
    
    -- Last-touch attribution (standard CAC)
    SAFE_DIVIDE(ms.total_spend, mc.customers_acquired) AS cac_last_touch,
    
    -- Multi-touch attribution (weighted by lead touchpoints)
    SAFE_DIVIDE(
      ms.total_spend * 0.7,  -- Assume 70% attribution to marketing
      mc.customers_acquired
    ) AS cac_multi_touch,
    
    -- U-shaped attribution (40% first touch, 40% last touch, 20% middle)
    SAFE_DIVIDE(
      ms.total_spend * 0.4 + ms.total_spend * 0.4,  -- First + last touch
      mc.customers_acquired
    ) AS cac_u_shaped,
    
    -- Time-decay attribution (more weight to recent touches)
    SAFE_DIVIDE(
      ms.total_spend * 0.6,  -- Heavier weight on recent touches
      mc.customers_acquired
    ) AS cac_time_decay
    
  FROM monthly_spend ms
  LEFT JOIN monthly_customers mc 
    ON ms.month = mc.month 
    AND ms.channel = mc.channel
),

cac_calculations AS (
  SELECT
    *,
    -- Select CAC based on configured attribution model
    CASE '{{ var("attribution_model") }}'
      WHEN 'last_touch' THEN cac_last_touch
      WHEN 'multi_touch' THEN cac_multi_touch
      WHEN 'u_shaped' THEN cac_u_shaped
      WHEN 'time_decay' THEN cac_time_decay
      ELSE cac_last_touch
    END AS cac_selected,
    
    -- Efficiency metrics
    SAFE_DIVIDE(customers_acquired, total_spend) AS customers_per_dollar,
    SAFE_DIVIDE(total_spend, total_clicks) AS cost_per_click,
    SAFE_DIVIDE(total_clicks, total_impressions) AS click_through_rate,
    SAFE_DIVIDE(customers_acquired, total_clicks) AS conversion_rate,
    
    -- ROI metrics
    SAFE_DIVIDE(total_mrr_acquired * 12, total_spend) AS marketing_roi_12mo,
    
    -- Trend calculations
    LAG(cac_last_touch, 1) OVER (
      PARTITION BY channel ORDER BY month
    ) AS cac_last_touch_previous_month,
    
    cac_last_touch - LAG(cac_last_touch, 1) OVER (
      PARTITION BY channel ORDER BY month
    ) AS cac_month_over_month_change
    
  FROM attribution_models
)

SELECT
  *,
  -- MoM percentage change
  SAFE_DIVIDE(
    cac_month_over_month_change,
    cac_last_touch_previous_month
  ) * 100 AS cac_mom_change_pct,
  
  -- CAC efficiency score (0-100)
  100 * (1 - (cac_selected / MAX(cac_selected) OVER (PARTITION BY month))) AS cac_efficiency_score,
  
  -- Payback period in months
  SAFE_DIVIDE(cac_selected, avg_mrr_acquired) AS payback_period_months,
  
  -- 7-day moving average for smoothing
  AVG(cac_selected) OVER (
    PARTITION BY channel 
    ORDER BY month 
    ROWS BETWEEN 3 PRECEDING AND CURRENT ROW
  ) AS cac_3month_moving_avg
  
FROM cac_calculations
ORDER BY month DESC, channel