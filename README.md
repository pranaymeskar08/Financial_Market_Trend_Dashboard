# 📊 Financial Market Trend Dashboard

A complete financial market analytics platform combining **Python**, **PostgreSQL**, and **Power BI** — covering data collection, ETL, technical indicator engineering, risk analytics, and a 6-page interactive dashboard suite.

Built as an end-to-end portfolio project: real market data (via Yahoo Finance), a proper relational data model, and dashboards designed around genuine BI best practices — not just charts for the sake of charts.

---

## 🖥️ Dashboard Previews

### 1. Executive Overview
*A 360° snapshot of the entire market — KPIs, asset class breakdown, and top movers.*

![Executive Overview](images/Executive_overview.png)

### 2. Technical Analysis
*Deep technical indicators for a single selected ticker — moving averages, RSI, volatility, correlation heatmap.*

![Technical Analysis](images/Technical_analysis.png)

### 3. Risk & Performance
*Cross-asset risk/return ranking — gainers, losers, Sharpe ratio, and a risk/return scatter.*

![Risk & Performance](images/Risk_and_performance.png)

### 4. Market Comparison
*Asset-class-level comparison — volume share, volatility, and performance over time.*

![Market Comparison](images/Market_comparision.png)

### 5. Asset Drill-down
*A dedicated single-asset deep dive, reachable via drillthrough from any other page.*

![Asset Drill-down](images/Assets_drill_down.png)


---

## 🧱 Tech Stack

| Layer | Tools |
|---|---|
| Data Source | Yahoo Finance (`yfinance`) |
| Data Processing | Python, pandas, NumPy |
| Data Warehouse | PostgreSQL |
| Visualization | Power BI (DAX, Power Query, custom theme) |
| Version Control | Git / GitHub |

---

## 🗂️ Project Structure

```
Financial_Market_Trend_Dashboard/
├── python/                    # Jupyter notebooks — ETL, indicators, exports
├── data/
│   └── exports/                # CSV exports consumed by Power BI
├── powerbi/
│   ├── Financial_Market_Analytics.pbix
│   └── theme/
│       └── Financial_Dashboard_Theme.json
├── images/
│   └── All the screenshots/             # Dashboard preview images used in this README
├── .gitignore
└── README.md
```

---

## ⚙️ Key Technical Features

- **Full ETL pipeline**: raw price data → PostgreSQL → validated, feature-engineered exports
- **Custom technical indicators**: RSI (14-day, Wilder's smoothing), 5/20/50-day moving averages, 20-day rolling volatility
- **Risk analytics**: Sharpe ratio (simplified, no risk-free rate — documented as a deliberate design choice), Beta vs. S&P 500 (1-year, computed via covariance/variance), drawdown analysis with peak/trough detection
- **Star-schema data model** in Power BI (`dashboard_dataset` fact table + `Dim_Date` dimension), avoiding many-to-many relationships
- **Drillthrough navigation**: right-click any ticker on any page to jump straight into its dedicated Asset Drill-down view
- **Data quality monitoring**: an automated Python-computed quality check (missing values, duplicate rows, date continuity, price validity) surfaced live on the Data Summary page
- **Custom Power BI theme**: consistent dark-mode color palette across all 6 pages, applied via an importable theme JSON

---

## 🚀 Getting Started

1. Clone this repository:
   ```
   git clone https://github.com/yourusername/Financial_Market_Trend_Dashboard.git
   ```
2. Open the notebooks in `python/` to review or re-run the data pipeline (requires `pandas`, `numpy`, `yfinance` — see notebook imports).
3. Open `powerbi/Financial_Market_Analytics.pbix` in Power BI Desktop.
4. If prompted, update the data source path under **Transform Data → Data source settings** to match your local `data/exports/` folder.

---

## 📈 Data Coverage

Multi-asset-class dataset spanning Stocks, Cryptocurrency, ETFs, Indices, Commodities, and Forex, sourced from Yahoo Finance and refreshed via the Python pipeline in `python/`.

---

## 👤 Author

**Pranay Meskar**
[Linkedin](https://www.linkedin.com/in/pranay-meskar-b2bb08413/)  • [Email](pranaymeskar11@gmail.com)
