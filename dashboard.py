import streamlit as st
from snowflake.snowpark.context import get_active_session
import pandas as pd

session = get_active_session()

st.title("Amazon Product Review Sentiment Dashboard")
st.caption("Powered by Snowflake Cortex AI - 1000+ real Amazon reviews")

# Load real data
df = session.table("real_feedback_classified").to_pandas()

# Summary metrics
col1, col2, col3, col4 = st.columns(4)
col1.metric("Total Reviews", len(df))
col2.metric("Positive", len(df[df['SENTIMENT_LABEL'] == 'Positive']))
col3.metric("Negative", len(df[df['SENTIMENT_LABEL'] == 'Negative']))
col4.metric("Neutral", len(df[df['SENTIMENT_LABEL'] == 'Neutral']))

# Sentiment breakdown by category
st.subheader("Sentiment by Product Category")
sentiment_counts = df.groupby(['PRODUCT_CATEGORY', 'SENTIMENT_LABEL']).size().reset_index(name='count')
pivot = sentiment_counts.pivot(index='PRODUCT_CATEGORY', columns='SENTIMENT_LABEL', values='count').fillna(0)
st.bar_chart(pivot)

# Rating vs Sentiment
st.subheader("Average Rating by Sentiment")
avg_rating = df.groupby('SENTIMENT_LABEL')['REVIEW_RATING'].mean().reset_index()
st.bar_chart(avg_rating.set_index('SENTIMENT_LABEL'))

# Feedback category breakdown
st.subheader("What are customers talking about?")
st.bar_chart(df['FEEDBACK_CATEGORY'].value_counts())

# Raw data table
st.subheader("Review Explorer")
sentiment_filter = st.selectbox("Filter by Sentiment", ['All', 'Positive', 'Negative', 'Neutral'])
if sentiment_filter != 'All':
    df = df[df['SENTIMENT_LABEL'] == sentiment_filter]
st.dataframe(df[['PRODUCT_NAME', 'REVIEW_RATING', 'SENTIMENT_LABEL', 'FEEDBACK_CATEGORY', 'REVIEW_TEXT']].reset_index(drop=True))
