{{
  config(
    materialized='incremental',
    unique_key='funnel_date_channel_key',
    partition_by={
      "field": "date",
      "data_type": "date",
      "granularity": "day"
    },
    cluster_by=["channel", "region"],
    tags=['funnel', 'incremental', 'daily']
  )
}}

WITH daily_leads AS (
  SELECT
    DATE(created_at) AS date,
    channel,
    region_group AS region,
    lead_temperature,
    COUNT(DISTINCT lead_id) AS leads,
    COUNT(DISTINCT CASE 
      WHEN converted_to_opportunity THEN lead_id 
    END) AS mqls,
    SUM(CASE 
      WHEN lead_score >= 60 THEN 1 ELSE 0 
    END) AS qualified_leads
  FROM {{ ref('stg_leads') }}
  WHERE created_at IS NOT NULL
  {% if is_incremental() %}
    AND DATE(created_at) >= DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY)
  {% endif %}
  GROUP BY 1, 2, 3, 4
),

daily_opportunities AS (
  SELECT
    DATE(o.stage_changed_at) AS date,
    l.channel,
    l.region_group AS region,
    o.stage,
    COUNT(DISTINCT o.opportunity_id) AS opportunities,
    SUM(o.deal_size) AS total_deal_size,
    AVG(o.days_in_stage) AS avg_days_in_stage
  FROM {{ ref('stg_opportunities') }} o
  JOIN {{ ref('stg_leads') }} l ON o.lead_id = l.lead_id
  WHERE o.stage_changed_at IS NOT NULL
  {% if is_incremental() %}
    AND DATE(o.stage_changed_at) >= DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY)
  {% endif %}
  GROUP BY 1, 2, 3, 4
),

daily_customers AS (
  SELECT
    DATE(c.onboarded_at) AS date,
    l.channel,
    l.region_group AS region,
    COUNT(DISTINCT c.customer_id) AS customers,
    SUM(c.monthly_recurring_revenue) AS total_mrr,
    AVG(c.monthly_recurring_revenue) AS avg_mrr
  FROM {{ ref('stg_customers') }} c
  JOIN {{ ref('stg_opportunities') }} o ON c.opportunity_id = o.opportunity_id
  JOIN {{ ref('stg_leads') }} l ON o.lead_id = l.lead_id
  WHERE c.onboarded_at IS NOT NULL
    AND c.churned_at IS NULL
  {% if is_incremental() %}
    AND DATE(c.onboarded_at) >= DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY)
  {% endif %}
  GROUP BY 1, 2, 3
),

funnel_aggregated AS (
  SELECT
    COALESCE(dl.date, do.date, dc.date) AS date,
    COALESCE(dl.channel, do.channel, dc.channel) AS channel,
    COALESCE(dl.region, do.region, dc.region) AS region,
    -- Lead metrics
    COALESCE(dl.leads, 0) AS leads,
    COALESCE(dl.mqls, 0) AS mqls,
    COALESCE(dl.qualified_leads, 0) AS qualified_leads,
    
    -- Opportunity metrics by stage
    COALESCE(SUM(CASE WHEN do.stage = 'demo' THEN do.opportunities ELSE 0 END), 0) AS demos,
    COALESCE(SUM(CASE WHEN do.stage = 'trial' THEN do.opportunities ELSE 0 END), 0) AS trials,
    COALESCE(SUM(CASE WHEN do.stage = 'negotiation' THEN do.opportunities ELSE 0 END), 0) AS negotiations,
    COALESCE(SUM(CASE WHEN do.stage = 'closed_won' THEN do.opportunities ELSE 0 END), 0) AS closed_won,
    COALESCE(SUM(CASE WHEN do.stage = 'closed_lost' THEN do.opportunities ELSE 0 END), 0) AS closed_lost,
    
    -- Deal size metrics
    COALESCE(SUM(CASE WHEN do.stage = 'closed_won' THEN do.total_deal_size ELSE 0 END), 0) AS won_revenue,
    
    -- Customer metrics
    COALESCE(dc.customers, 0) AS customers,
    COALESCE(dc.total_mrr, 0) AS total_mrr,
    COALESCE(dc.avg_mrr, 0) AS avg_mrr,
    
    -- Time in stage metrics
    COALESCE(AVG(CASE WHEN do.stage = 'demo' THEN do.avg_days_in_stage END), 0) AS avg_demo_days,
    COALESCE(AVG(CASE WHEN do.stage = 'trial' THEN do.avg_days_in_stage END), 0) AS avg_trial_days
    
  FROM daily_leads dl
  FULL OUTER JOIN daily_opportunities do 
    ON dl.date = do.date 
    AND dl.channel = do.channel 
    AND dl.region = do.region
  FULL OUTER JOIN daily_customers dc 
    ON dl.date = dc.date 
    AND dl.channel = dc.channel 
    AND dl.region = dc.region
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16
),

conversion_calculations AS (
  SELECT
    *,
    -- Conversion rates
    SAFE_DIVIDE(mqls, leads) AS lead_to_mql_rate,
    SAFE_DIVIDE(demos, mqls) AS mql_to_demo_rate,
    SAFE_DIVIDE(trials, demos) AS demo_to_trial_rate,
    SAFE_DIVIDE(closed_won, trials) AS trial_to_closed_rate,
    SAFE_DIVIDE(customers, leads) AS overall_conversion_rate,
    
    -- Win/loss rates
    SAFE_DIVIDE(closed_won, closed_won + closed_lost) AS win_rate,
    
    -- Revenue metrics
    SAFE_DIVIDE(won_revenue, leads) AS revenue_per_lead,
    SAFE_DIVIDE(won_revenue, customers) AS average_contract_value,
    
    -- Efficiency metrics
    SAFE_DIVIDE(qualified_leads, leads) AS lead_qualification_rate,
    
    -- Composite key for incremental
    CONCAT(CAST(date AS STRING), '_', channel, '_', region) AS funnel_date_channel_key
    
  FROM funnel_aggregated
)

SELECT * FROM conversion_calculations