# Interview Narrative: GTM Analytics System

## When asked: "Tell me about a complex analytics project you've worked on"

### 🎯 Opening (15 seconds)
"I led the development of a production GTM analytics system that solved our $2M revenue leakage problem. Marketing couldn't identify profitable channels, and sales didn't know where deals were stuck."

### 📊 The Problem (30 seconds)
"We had 2M+ leads but couldn't answer basic questions: Which channels should we scale? Where was revenue leaking? What if CAC increased? The data was scattered across 5 systems with no single source of truth."

### 🏗️ The Solution (45 seconds)
"I built an end-to-end analytics system:
1. **Data**: Consolidated Salesforce, Marketo, and ad platforms into BigQuery
2. **Engineering**: Created 12 dbt models with comprehensive tests and documentation
3. **Metrics**: Built a metrics layer for single-source CAC, LTV, and conversion rates
4. **BI**: Developed 5 Power BI dashboards for different stakeholders
5. **Decision Framework**: Added scenario modeling for leadership testing"

### 💡 Key Insights (30 seconds)
"The system revealed three critical insights:
1. 45% of revenue was leaking at the demo stage due to missing technical docs
2. Content marketing had a 5.1 LTV:CAC ratio vs. 2.8 for social
3. A 12% price increase would increase LTV by 22% with only 8% churn"

### 🚀 Business Impact (30 seconds)
"We reallocated 30% of budget to content marketing, fixed the demo documentation, and implemented tiered pricing. Results: $2.1M annual revenue optimization, 22% CAC reduction, and 3.4-month faster payback."

### 📚 Lessons Learned (30 seconds)
"Key takeaways: 1) Start with business questions, not data 2) Build trust through rigorous testing 3) Different stakeholders need different dashboards 4) Scenario modeling bridges analytics and strategy"

---

## When asked: "How do you ensure data quality?"

### 🛡️ Framework Response
"I use a four-layer approach:

1. **Prevention**: dbt tests (uniqueness, not null, accepted values, freshness)
2. **Detection**: Automated anomaly detection on key metrics
3. **Monitoring**: Daily data quality dashboards with SLA tracking
4. **Governance**: Weekly reviews with stakeholders to align on definitions

### 🔍 Specific Example
"For CAC calculation, we had three attribution models. I implemented tests ensuring each model's CAC was within bounds (0-10K). When social CAC spiked to $2,500 (2x normal), we caught it immediately and found a tracking pixel issue."

---

## When asked: "How do you work with non-technical stakeholders?"

### 🤝 Framework Response
"Four principles:

1. **Alignment**: Weekly syncs to translate business questions into analytics
2. **Iteration**: Build MVP dashboards, gather feedback, improve
3. **Education**: Train teams on how to use and interpret dashboards
4. **Accountability**: Tie dashboard usage to business outcomes

### 🎯 Specific Example
"Marketing wanted to know which channels to scale. Instead of just showing CAC, I built a 2x2 matrix: CAC (X), LTV:CAC (Y), with bubble size as total customers. This became their weekly decision tool for budget allocation."

---

## When asked: "How do you handle conflicting priorities?"

### ⚖️ Framework Response
"I use a revenue impact framework:

1. **Quantify**: Estimate revenue impact of each project
2. **Prioritize**: Focus on highest impact per week of effort
3. **Communicate**: Clear roadmap showing why certain items come first
4. **Iterate**: Weekly adjustments based on new information

### 📈 Specific Example
"When asked to build both a new dashboard and fix data quality issues, I calculated: Dashboard = $500K potential impact, Data quality = $2M current revenue at risk. Fixed data quality first, then built the dashboard."

---

## When asked about technical challenges

### 💻 Deep Dive Example
**Challenge**: "Our LTV calculations were static 36-month averages, but churn patterns changed quarterly."

**Solution**: "I implemented cohort-based LTV using survival analysis in BigQuery. Created a model that calculated: LTV = MRR × (1 - churn_rate) ^ months / churn_rate."

**Result**: "Improved forecast accuracy by 40% and identified that Q3 cohorts had 2.5x higher LTV than Q1 due to product improvements."

---

## Questions to Ask Interviewer

### Strategic Questions
1. "What's the biggest GTM challenge you're facing that better analytics could solve?"
2. "How do you currently make decisions about marketing budget allocation?"
3. "What does success look like for this role in 6 months?"

### Technical Questions
1. "What's your current analytics stack and data maturity level?"
2. "How do you handle data quality and governance today?"
3. "What's one analytics project that failed and why?"

### Culture Questions
1. "How do analytics teams collaborate with marketing and sales here?"
2. "What's the balance between quick insights vs. scalable solutions?"
3. "How do you measure the impact of analytics work?"