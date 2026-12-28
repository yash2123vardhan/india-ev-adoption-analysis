# India EV adoption analysis

SQL analysis of a 2019 online survey on electric vehicle (EV) adoption among young
Indian consumers, compared with market figures up to 2026.

Based on the paper "Electric Vehicle Adoption among Young Indian Consumers" by
Guncha Bhatia, Ishita Bhatia, Mudit Gupta, Sachin Saini and Yash Vardhan
(Aryabhatta College, University of Delhi).

All five authors contributed equally.

## Headline results (95 respondents)
- 82% said they would or might buy an EV; 1 person already owned one.
- Scarce charging stations was the most common main drawback (55%).
- The median acceptable price premium was 15%.

## What's inside
`ev_adoption_queries.sql` builds the tables and runs 12 queries: shares with 95%
Wilson intervals, chi-square tests, and a check against the paper's figures.

## How to run
With Python 3 and nothing else to install:

```bash
python3 run_queries.py
```

You can also run the SQL file yourself in SQLite 3.35+ (with math functions) or
PostgreSQL: run Part 1 once, then any query in Part 2.

## Graphs
![Would you buy an EV?](charts/intent.png)

![Open to an EV vs. owning one](charts/gap.png)

![Main drawback](charts/drawbacks.png)

![Price premium](charts/premium.png)

![Market outlook](charts/outlook.png)

![EV share by segment](charts/market.png)

![Q9 and Q12 chart check](charts/scale_check.png)

To draw them again (saved in `charts/`):

```bash
pip install -r requirements.txt
python3 make_charts.py             # all graphs
python3 make_charts.py drawbacks   # just one
```

Names: `intent`, `gap`, `drawbacks`, `premium`, `outlook`, `market`, `scale_check`.
Queries 1, 5, 6, 11 and 12 are checks or single figures, so they have no graph.

## Limitations
- Small convenience sample, mostly students, so it doesn't represent India.
- Only published totals are available, not individual responses.
- The Q9 and Q12 chart percentages match the scale values themselves (query 9),
  so don't read them as real answers.
