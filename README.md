# Amazon Review Sentiment Analysis Pipeline
**Snowflake · Cortex AI · SQL · Streamlit**

End-to-end pipeline that ingests 1,000+ real Amazon product reviews, scores sentiment, and classifies feedback category using Snowflake Cortex AI LLM functions — entirely in SQL, no external ML infrastructure.

---

## Stack

| Layer | Tool |
|---|---|
| Cloud Data Platform | Snowflake |
| AI/ML | Snowflake Cortex (`SENTIMENT`, `CLASSIFY_TEXT`) |
| Ingestion | Snowflake Stage |
| Automation | Snowflake Tasks (daily, incremental) |
| Dashboard | Streamlit in Snowflake |

---

## Setup

### Prerequisites
- Snowflake account
- Dataset: [Datafiniti Amazon Consumer Reviews](https://www.kaggle.com/datasets/datafiniti/consumer-reviews-of-amazon-products) — download `1429_1.csv`

### Run
1. Open a SQL Worksheet in Snowsight and run `pipeline.sql`
2. Upload `1429_1.csv` to `SENTIMENT_DB.FEEDBACK.SENTIMENT_STAGE` via **Data → Add Data** (CSV, double-quote enclosed, skip header = 1)
3. Create a Streamlit app in `SENTIMENT_DB.FEEDBACK`, paste `dashboard.py`, run on `SENTIMENT_WH`

---

## Pipeline Overview

```
Kaggle CSV → Snowflake Stage → raw_reviews
    → Cortex SENTIMENT() + CLASSIFY_TEXT()
    → feedback_classified
    → Snowflake Task (daily automation)
    → Streamlit Dashboard
```
