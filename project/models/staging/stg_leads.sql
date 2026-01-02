{{
  config(
    materialized='view',
    tags=['staging', 'daily']
  )
}}

WITH leads AS (
  SELECT
    -- Primary key
    CAST(lead_id AS STRING) AS lead_id,
    
    -- Timestamps
    TIMESTAMP(created_at) AS created_at,
    TIMESTAMP(opportunity_created_at) AS opportunity_created_at,
    
    -- Marketing attributes
    CAST(channel AS STRING) AS channel,
    CAST(campaign_id AS STRING) AS campaign_id,
    CAST(subchannel AS STRING) AS subchannel,
    
    -- Lead attributes
    CAST(lead_score AS INT64) AS lead_score,
    CAST(company_size AS STRING) AS company_size,
    CAST(region AS STRING) AS region,
    
    -- Conversion flags
    CAST(converted_to_opportunity AS BOOL) AS converted_to_opportunity,
    
    -- Attribution data (JSON)
    JSON_EXTRACT_SCALAR(marketing_attribution, '$.first_touch') AS attribution_first_touch,
    JSON_EXTRACT_SCALAR(marketing_attribution, '$.last_touch') AS attribution_last_touch,
    JSON_EXTRACT_SCALAR(marketing_attribution, '$.weight') AS attribution_weight,
    
    -- Metadata
    CURRENT_TIMESTAMP() AS _loaded_at,
    'salesforce' AS _source
    
  FROM {{ source('raw', 'leads') }}
  WHERE created_at IS NOT NULL
    AND lead_id IS NOT NULL
    AND DATE(created_at) >= '{{ var("start_date") }}'
),

enriched AS (
  SELECT
    *,
    -- Business logic: Lead qualification
    CASE 
      WHEN lead_score >= 80 THEN 'hot'
      WHEN lead_score >= 60 THEN 'warm'
      ELSE 'cold'
    END AS lead_temperature,
    
    -- Time-based fields
    EXTRACT(DATE FROM created_at) AS created_date,
    EXTRACT(WEEK FROM created_at) AS created_week,
    EXTRACT(MONTH FROM created_at) AS created_month,
    EXTRACT(QUARTER FROM created_at) AS created_quarter,
    EXTRACT(YEAR FROM created_at) AS created_year,
    
    -- Regional grouping
    CASE 
      WHEN region IN ('US', 'CA') THEN 'North America'
      WHEN region IN ('GB', 'DE', 'FR') THEN 'Europe'
      WHEN region IN ('AU', 'NZ') THEN 'APAC'
      ELSE 'Other'
    END AS region_group
    
  FROM leads
)

SELECT * FROM enriched