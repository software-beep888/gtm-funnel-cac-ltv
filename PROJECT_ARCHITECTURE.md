markdown
# 🏗️ Production Architecture: GTM Analytics System

## 📊 Data Flow Architecture
┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐
│ │ │ │ │ │
│ SOURCE │ │ TRANSFORM │ │ SERVE │
│ SYSTEMS │────▶ dbt │────▶ Power BI │
│ │ │ │ │ │
└─────────────────┘ └─────────────────┘ └─────────────────┘
│ │ │
│ CSV/SFTP │ BigQuery │ DAX Measures
│ API/webhooks │ │ DirectQuery
│ │ │
┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐
│ │ │ │ │ │
│ Raw Tables │ │ Mart Tables │ │ Executive │
│ (BigQuery) │ │ (Analytics) │ │ Dashboards │
│ │ │ │ │ │
└─────────────────┘ └─────────────────┘ └─────────────────┘

text

## 🔧 Technical Specifications

### 1. **Data Ingestion Layer**
```yaml
Sources:
  - Salesforce CRM (Opportunities, Leads)
  - Marketo/HubSpot (Lead scoring, attribution)
  - Google/Facebook Ads (Marketing spend)
  - Stripe/Chargebee (Customer billing, MRR)
  - Segment/Mixpanel (Product usage)

Volume:
  - Leads: 2M+ rows (12 months)
  - Opportunities: 500K+ rows
  - Customers: 50K+ rows
  - Marketing Spend: Daily updates

Storage: BigQuery (partitioned by date)
Cost: ~$500/month at scale