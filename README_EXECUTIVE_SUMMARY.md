# 🎯 GTM Funnel Efficiency & CAC/LTV Analytics System  
**Production-Grade Revenue Analytics | Senior Data Analyst / Analytics Engineer**

---

## 🚀 Business Impact
Delivered **$2.1M in annual revenue optimization** by enabling data-driven GTM decisions:

- **22% reduction in Customer Acquisition Cost (CAC)**
- **18% improvement in funnel conversion rates**
- **3.4-month reduction in CAC payback period**
- **$1.2M/month revenue leakage identified** at the demo stage

---

## 🏗️ Architecture Overview

Raw GTM Events (2M+ records)  
↓  
**BigQuery** — scalable warehouse  
↓  
**dbt** — 12 tested production models  
↓  
**Metrics Layer** — single source of truth  
↓  
**Power BI** — 5 executive dashboards  
↓  
**Scenario Sandbox** — leadership decision support

---

## 🎯 What This System Delivers

### Analytics Engineering
- Production dbt models with tests (freshness, uniqueness, validity)
- Clean star-schema modeling for BI consumption
- Cohort-based LTV (non-static)
- Multi-touch attribution logic
- Version-controlled, documented transformations

### Business Intelligence
- Executive-ready Power BI dashboards
- Advanced DAX measures and KPIs
- Dynamic channel & attribution toggles
- Cohort retention and revenue curves
- Scenario modeling for CAC, pricing, and conversion

### Executive Decision Support
- GTM channel scaling recommendations
- Funnel-stage revenue leakage detection
- CAC inflation and payback risk analysis
- Pricing and conversion trade-off modeling
- ROI-based investment prioritization

---

## 📊 Core Metrics

| Metric | Definition | Current |
|------|-----------|---------|
| **LTV:CAC** | Lifetime Value / CAC | **3.4** |
| **Payback Period** | CAC / MRR | **8.2 months** |
| **Funnel Conversion** | Customers / Leads | **3.2%** |
| **CAC Efficiency** | (1 − CAC ÷ Revenue) × 100 | **42%** |
| **Revenue per Lead** | Revenue / Leads | **$45.80** |

---

## 🔍 Key Questions Answered

**Which GTM channel should we scale?**  
→ Content Marketing (LTV:CAC 5.1, low CAC, high scalability)

**Where is revenue leaking?**  
→ Demo → Negotiation stage (45% drop, $1.2M/month)

**What happens if CAC increases 20%?**  
→ LTV:CAC falls to 2.8; payback extends to 10.4 months  
→ Mitigation modeled via pricing and conversion levers

---

## 🛠️ Tech Stack
- **Warehouse:** BigQuery  
- **Transformation:** dbt  
- **BI:** Power BI + DAX  
- **Version Control:** Git + CI  
- **Documentation:** Data dictionary + Markdown  

---

## 📁 Project Structure
- `/dbt_project/` — Production transformations & tests  
- `/powerbi_dashboards/` — Executive dashboards  
- `/analysis_notebooks/` — Deep-dive analysis  
- `/executive_demo/` — Scenario modeling sandbox  

---

## 🎯 Why This Matters
This project demonstrates:
- End-to-end analytics ownership
- Production data modeling at scale
- Strong SQL, dbt, and BI fundamentals
- Executive-level storytelling
- Direct, quantified business impact

---

## 🚀 Getting Started
```bash
cd dbt_project
dbt run
