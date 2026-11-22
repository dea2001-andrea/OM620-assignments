# OM 620 – Tools and Technologies for Business Analytics

This repository holds my assignments for **OM 620: Tools and Technologies for Business Analytics**, part of my MS in Business Analytics at California State University San Marcos. Both assignments use the same transaction dataset (760,460 transactions) and were done in Python using Jupyter Notebooks with `pandas`, `numpy` and `scipy`.

The goal of the two assignments together was to take a messy raw transaction dataset, clean it, and then use it to calculate how much **safety stock** each product should have.

## Repository Structure

```
OM620-assignments/
├── data/
│   ├── transaction_data.csv      # raw transaction data (760,460 rows, 9 columns)
│   └── meta_data.csv             # description of each column
├── notebooks/
│   └── om620_assignments.ipynb   # Assignments 1 and 2 combined in one notebook
├── .gitignore
└── README.md
```

## How to Run

1. Clone the repository:
   ```
   git clone https://github.com/dea2001-andrea/OM620-assignments.git
   ```
2. Install the packages used in the notebook:
   ```
   pip install pandas numpy scipy jupyter
   ```
3. Open `notebooks/om620_assignments.ipynb` in Jupyter or VS Code and run the cells from top to bottom. The notebook reads the data with the path `../data/transaction_data.csv`, so keep the folder structure as it is.

## Dataset

Each row is one transaction with the SKU number, inventory type (finished goods, work in progress, raw material), stocking type (make to stock, make to order, assemble to order), lead time in days, unit price, manufacturing site, division code, transaction date and order quantity. The full column descriptions are in `data/meta_data.csv`.

## Assignment 1 – Data Cleaning

**Goal:** Inspect the raw transaction data, fix data quality problems and explore the subset of products that safety stock can be calculated for.

**Steps and observations:**
- **Column names:** three columns did not match the metadata (`sku_numb3r`, `Manufacturing Site`, `division Code`), so they were renamed to `sku_number`, `manufacturing_site` and `division_code`.
- **Lead time outliers:** 10 transactions had lead times of 2100 or 2800 days and all the other values were 14, 21 or 28. These had two extra zeroes, so it was assumed that they are data entry errors and they were changed to 21 and 28.
- **Negative unit prices:** 10 transactions had normal-looking prices with a negative sign, so they were converted to positive values with `.abs()`, under the assumption that they are data entry errors.
- **Negative order quantities:** 39,107 transactions had negative order quantities. They were initially kept, but after receiving information that these are also data entry errors, they were converted to positive values in Assignment 2.
- **Missing values:** five columns had missing values, the largest being manufacturing site (147,478 missing, about 19% of the data) and division code (53,231). The missing sites and divisions were filled with "Unknown" in order to keep the other information in the rows.
- **Country codes:** Thet were extracted from the manufacturing site ID into a new `country_code` column. Most transactions come from Canada (CA), followed by Japan (JP), the US and Poland (PL).
- **Finished goods, make to stock (FG + MTS) subset:** this is the data used for safety stock. It has **360 unique SKUs**, 20 manufacturing sites and 55 divisions (both counts include "Unknown"). A `total_sales_value` column (quantity × unit price) was created to find the top and bottom 10 transactions by quantity and sales value. The largest transaction was about $188,800.

## Assignment 2 – Safety Stock Calculation

**Goal:** Use the cleaned data to calculate safety stock for each SKU at different service levels.

**Steps:**
- Repeated the cleaning steps from Assignment 1 with the feedback applied: negative order quantities were converted to positive values, and all missing values were filled with "Unknown" instead of dropping rows.
- Filtered for FG + MTS transactions with a known SKU and used `.groupby()` and `.aggregate()` to get the minimum, maximum, average, median, variance and standard deviation of order quantity, plus the average lead time, for each of the 360 SKUs.
- Found the z-scores for the 75%, 90% and 95% service levels with `norm.ppf()` from SciPy (0.674, 1.282 and 1.645).
- Calculated safety stock with the formula **Safety stock = z × σ × √L**, where σ is the standard deviation of order quantity and L is the lead time.

**Findings (95% service level):**
- **Largest safety stock:** SKU **A4287F10**, about **347 units**. It has the highest demand variability of all SKUs (standard deviation of 41.2) and a long lead time (about 26 days).
- **Smallest safety stock:** SKU **83AE2839**, about **35 units**. It has the most stable demand (standard deviation of 5.7) and the shortest lead time (14 days).
- **Average safety stock:** about **102 units**, but the median is only about 49 units. A smaller group of high-demand, high-variability SKUs pulls the average up, so safety stock should be planned for each SKU separately rather than using one average.
- Going from a 75% to a 95% service level more than doubles the safety stock, so a higher service level is costly in terms of inventory.

**Side quest – Non-parametric safety stock:**
The normal formula assumes demand follows a normal distribution. To compare, safety stock was calculated again using **empirical quantiles** of each SKU's real order quantities (`mquantiles` from SciPy): (empirical quantile − average demand) × √L.
- On average, both methods give almost the same safety stock (about 102 units).
- The non-parametric results are less spread out: the maximum is about 265 units instead of 347.
- The normal formula seems to **overestimate** safety stock for the high-demand SKUs and **underestimate** it for the smaller SKUs. Both methods agree on which products need the most safety stock.

## Skills Applied

- Python (`pandas`, `numpy`, `scipy`)
- Data inspection and cleaning (outliers, sign errors, missing values)
- Filtering, grouping and aggregating data
- Inventory analytics (safety stock, service levels, z-scores)
- Parametric vs. non-parametric methods
- Jupyter Notebooks, Git and GitHub

## Author

**Andrea Stanić** – MS in Business Analytics student, CSUSM  
E-portfolio: [dea2001-andrea.github.io](https://dea2001-andrea.github.io)
