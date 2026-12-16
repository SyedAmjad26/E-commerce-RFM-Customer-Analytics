create view rfm_customer_segments_view as 
with rfm_base as(
select 
customerId,
(select max(invoiceDate) +interval '1 day' from cleaned_transactions_view)-max(invoiceDate) as recency,
count(distinct invoiceNumber) as frequency,
sum(totalAmount) as monetary,
max(country) as country
from cleaned_transactions_view
group by customerId
),
rfm_scores as(
select *,
ntile(4) over (order by recency desc) as r_score,
ntile(4) over (order by frequency asc) as f_score,
ntile(4) over (order by monetary asc) as m_score
from rfm_base
)
select customerId,recency,frequency,monetary,r_score,f_score,m_score,country,
concat(r_score, f_score, m_score) AS rfm_code,
case 
 when frequency = 1 and r_score >= 3 and recency <= interval '90 day' then 'New'
 when (r_score + f_score + m_score) >= 11 and recency<= interval '90 day' then 'Champions'
 when r_score >= 3 and f_score >= 3 and m_score >= 2 and recency <= interval '90 day' then 'Loyal' 
 when (r_score <= 2 or recency > interval '90 days') and f_score >= 3 and m_score >= 3 then 'At Risk'
 when r_score = 1 then 'Lost'
 when r_score >= 2 then 'Needs Attention'
 else 'QA_Error'
 end as segment,
 coalesce(recency > interval '90 day', false) AS isChurned
FROM rfm_scores;

with segment_stats as (
    select 
        segment,
        count(distinct customerId) as customers,
        sum(monetary) as segment_revenue,
        avg(monetary) as avg_spend
    from rfm_customer_segments_view
    group by segment
)
select 
    segment,
    customers,
    round(100.0 * customers / sum(customers) over(), 2) as pct_customers,
    round(segment_revenue::numeric, 2) as segment_revenue,
    round(100.0 * segment_revenue / sum(segment_revenue) over(), 2) as pct_revenue,
    round(avg_spend::numeric, 2) as segment_avg_spend,
    round((avg_spend / (sum(segment_revenue) over() / sum(customers) over()))::numeric, 2) as spend_multiplier_vs_baseline
from segment_stats
order by segment_revenue desc
