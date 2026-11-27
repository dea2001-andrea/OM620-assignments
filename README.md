# OM 620 – Tools and Technologies for Business Analytics

This repository holds my assignments for **OM 620: Tools and Technologies for Business Analytics**, part of my MS in Business Analytics at California State University San Marcos. Both assignments use the same transaction dataset (760,460 transactions) and were done in Python using Jupyter Notebooks with `pandas`, `numpy` and `scipy`.

The goal of the two assignments together was to take a messy raw transaction dataset, clean it, and then use it to calculate how much **safety stock** each product should have.

## The business problem

A company that keeps products in stock has to decide how much of each product to hold. Customer demand is never exactly the same from one order to the next, and new stock takes time to arrive after it is ordered (the **lead time**). If demand is higher than expected while the company waits for new stock, it can run out of the product.

**Safety stock** is the extra inventory kept on top of normal stock to protect against this. Too little safety stock leads to stockouts and lost sales, and too much ties up money in inventory that sits in a warehouse. The question in these assignments is: **how much safety stock should each product have?**

To answer it, the transaction data first had to be cleaned (Assignment 1), because errors such as wrong lead times or negative quantities would directly change the result. The cleaned data was then used to calculate safety stock for every product (Assignment 2).

## Key terms

| Term | Meaning |
|---|---|
| **SKU** (stock keeping unit) | A unique code for one product, for example `A4287F10`. |
| **Inventory type** | FG = finished goods (ready to sell), WIP = work in progress, RM = raw material. |
| **Stocking type** | MTS = make to stock (produced in advance and kept in inventory), MTO = make to order, ATO = assemble to order. |
| **Lead time** | The number of days it takes to restock a product. |
| **Service level** | How often the company wants to be able to fill orders from stock. A 95% service level means stock should cover demand on 95% of days. |
| **z-score** | The number of standard deviations above average demand that stock needs to cover to reach a service level. |
| **Standard deviation (σ)** | How much order quantities vary around their average. Higher variability needs more safety stock. |
| **Safety stock** | Extra stock kept to cover demand that is higher than average during the lead time. |

## Repository structure

```
OM620-assignments/
├── data/
│   ├── transaction_data.csv      # raw transaction data (760,460 rows, 9 columns)
│   └── meta_data.csv             # description of each column
├── images/                       # screenshots of notebook outputs used in this README
├── notebooks/
│   └── om620_assignments.ipynb   # Assignments 1 and 2 combined in one notebook
├── .gitignore
└── README.md
```

## How to run

1. Clone the repository:
   ```
   git clone https://github.com/dea2001-andrea/OM620-assignments.git
   ```
2. Install the packages used in the notebook:
   ```
   pip install pandas numpy scipy jupyter
   ```
3. Open `notebooks/om620_assignments.ipynb` in Jupyter or VS Code and run the cells from top to bottom. The notebook reads the data with the path `../data/transaction_data.csv`.

## Dataset

Each row of `transaction_data.csv` is one transaction (one order of one product). The column descriptions come from `data/meta_data.csv`.

| Column | Description |
|---|---|
| `sku_number` | Eight-character stock keeping unit number |
| `inventory_type` | Finished good (FG), work in progress (WIP) or raw material (RM) |
| `stocking_type` | Make to stock (MTS), make to order (MTO) or assemble to order (ATO) |
| `lead_time` | Total lead time in days |
| `unit_price` | Unit price in US dollars |
| `manufacturing_site` | Manufacturing site ID, starting with the country code (US, CA, PL or JP) |
| `division_code` | Four-character business division ID |
| `transaction_date` | Date of the transaction (year-month-day) |
| `order_quantity` | Order quantity, rounded up |

---

## Assignment 1 – Data Cleaning

**Goal:** Inspect the raw transaction data, fix data quality problems and explore the subset of products that safety stock can be calculated for.

### Step 1 – Inspect the data and rename columns

The first step was to look at the structure of the data with `.info()` and a random sample of rows with `.sample(5)`. This shows the number of rows, the column names, data types and how many values are filled in each column.

The dataset has 760,460 rows and 9 columns. Three column names do not match the metadata (`sku_numb3r` has a 3 instead of an e, and `Manufacturing Site` and `division Code` contain capital letters and spaces). They were renamed to `sku_number`, `manufacturing_site` and `division_code` so all columns follow the same naming convention.

### Step 2 – Look for unusual numbers

`.describe()` gives summary statistics (count, mean, minimum, quartiles and maximum) for the numeric columns. The main thing to check is if the minimum and maximum values make sense compared with the rest of the data.

![Summary statistics of the raw data](images/a1_02_describe_raw.png)

Three problems stand out:
- `lead_time` has a maximum of **2,800 days**, while 75% of the values are exactly 28.
- `unit_price` has a **negative** minimum (−1,018), even though a price should not be below zero.
- `order_quantity` also has a **negative** minimum (−135).

### Step 3 – Fix the lead time outliers

Filtering for lead times above 100 days gives the values that are far from the normal range.

10 transactions have lead times of 2,100 or 2,800 days. All other lead times are 14, 21 or 28 days, so these values most likely had two zeroes added by mistake. They were changed with `.replace({2100: 21, 2800: 28})`. After the fix, the maximum lead time is 28. This matters because lead time is part of the safety stock formula, and a value of 2,800 would make the safety stock too high.

### Step 4 – Fix the negative unit prices

10 transactions have negative prices, but the numbers themselves look like normal prices (for example −987 when most prices are around 980–1,020). It was assumed that they are data entry errors with the wrong sign, and they were converted to positive values with `.abs()`. 

### Step 5 – Check the negative order quantities

39,107 transactions have negative order quantities. Negative quantities could represent returns or cancellations, so they were kept in Assignment 1. The feedback on the assignment pointed out that these are also most likely data entry errors, so in Assignment 2 they were converted to positive values with `.abs()`.

### Step 6 – Handle missing values

`.isna().sum()` counts the missing values in each column.

Five columns have missing values. The largest are `manufacturing_site` (147,478 missing, about 19% of the data) and `division_code` (53,231).
- Rows with a missing SKU, inventory type or stocking type were dropped in Assignment 1, because a transaction that cannot be linked to a product or classified cannot be used for safety stock.
- Missing manufacturing sites and divisions were filled with "Unknown", so these rows and the other information in them were kept.

After these changes, no missing values remain.

*Note:* the feedback on Assignment 1 suggested that filling **all** missing values with "Unknown" is the safer approach, because dropping a row removes the information in all its other columns. This approach was used in Assignment 2.

### Step 7 – Extract country codes

The manufacturing site ID starts with a country code (for example `CA-5A` is a site in Canada). A new `country_code` column was created by checking which letters each site ID starts with (`.str.startswith()`), and assigning US, CA, PL or JP.

![Transactions by country](images/a1_08_country_codes.png)

Most transactions come from Canada (CA), followed by Japan (JP), the US and Poland (PL). The "Unknown" values come from the missing manufacturing sites.

### Step 8 – Filter for finished goods made to stock

Safety stock only makes sense for products that are kept in inventory and ready to sell, so the data was filtered for **finished goods (FG)** with a **make to stock (MTS)** rule. Products that are made or assembled to order are not held in stock in advance.

Counting the values in the `sku_number` column of the filtered data shows how many different products there are:

![Number of unique SKUs](images/a1_10_unique_skus.png)

The filtered data has **360 unique SKUs**, 20 manufacturing sites and 55 divisions (both counts include "Unknown").   

A `total_sales_value` column (quantity × unit price) was created to find the top and bottom 10 transactions by quantity and sales value. The largest transaction was about $188,800.

---

## Assignment 2 – Safety Stock Calculation

**Goal:** Use the cleaned data to calculate safety stock for each SKU at the 75%, 90% and 95% service levels.

### Step 1 – Repeat the cleaning with the feedback applied

Assignment 2 starts again from the raw data and repeats the cleaning from Assignment 1, with two changes based on the feedback: negative order quantities are converted to positive values, and **all** missing values are filled with "Unknown" instead of dropping rows.

### Step 2 – Summarize each SKU

The data has one row per transaction, but the safety stock formula needs one row per product. The FG + MTS transactions with a known SKU were grouped by `sku_number` with `.groupby()`, and `.aggregate()` calculated the minimum, maximum, average, median, variance and standard deviation of order quantity, plus the average lead time, for each SKU in one step.

![Statistics for each SKU](images/a2_02_sku_stats.png)

The result has **360 rows**, one for each SKU. The "Unknown" SKU was filtered out, because grouping would otherwise treat all unknown products as one product.

### Step 3 – Find the z-scores for each service level

The z-score shows how many standard deviations above average demand the stock has to cover. It was calculated with `norm.ppf()` from SciPy, which uses the standard normal distribution.

The z-scores are **0.674** (75%), **1.282** (90%) and **1.645** (95%). A higher service level needs a higher z-score, which means more safety stock.

### Step 4 – Calculate safety stock

Safety stock was calculated for each SKU with the formula:

**Safety stock = z × σ × √L**

where z is the z-score, σ is the standard deviation of order quantity and L is the average lead time in days.

![Safety stock at the three service levels](images/a2_04_safety_stock.png)

Safety stock grows quickly with the service level. For example, SKU `00D0DF3B` needs about 71 units at 75%, 134 at 90% and 173 at 95%. Going from a 75% to a 95% service level more than doubles the safety stock.

### Step 5 – Find the largest and smallest safety stock (95% service level)

Sorting the SKUs by `safety_stock_95` shows the products with the largest and smallest safety stock.

![SKU with the largest safety stock](images/a2_05_largest.png)

![SKU with the smallest safety stock](images/a2_06_smallest.png)

- **Largest:** SKU **A4287F10**, about **347 units**. It has the highest demand variability of all SKUs (standard deviation of 41.2) and a long lead time (about 26 days).
- **Smallest:** SKU **83AE2839**, about **35 units**. It has the most stable demand (standard deviation of 5.7) and the shortest lead time (14 days).

### Step 6 – Average safety stock across all SKUs

The average safety stock is about **102 units**, but the median is only about 49 units. A smaller group of high-demand, high-variability SKUs pull the average up, so safety stock should be planned for each SKU separately rather than using one average.

---

## Side quest – Non-parametric safety stock

The formula above assumes that demand follows a **normal distribution**, but real demand does not have this distribution in most cases. As a comparison, safety stock was calculated again without assuming a distribution, using the actual order quantities of each SKU.

1. For each SKU, the **empirical quantile** was found with `mquantiles` from SciPy. For example, the 95% quantile is the order size that 95% of that SKU's orders stay below.
2. The average demand was subtracted from the quantile, which gives how far above average the stock needs to reach.
3. The result was multiplied by the square root of the lead time, like in the original formula.

**Non-parametric safety stock = (empirical quantile − average demand) × √L**

![Normal vs. non-parametric safety stock](images/a2_09_np_vs_normal.png)

The normal formula seems to **overestimate** safety stock for the high-demand SKUs and **underestimate** it for the smaller SKUs. Both methods agree on which products need the most safety stock.

---

## Summary of findings

- The raw data had several errors that would have changed the safety stock results: lead times with extra zeroes, negative prices and quantities, and missing values.
- After cleaning and filtering, safety stock was calculated for **360 finished-goods, make-to-stock SKUs**.
- At a 95% service level, safety stock ranges from about **35 units** (SKU 83AE2839) to about **347 units** (SKU A4287F10), with an average of about **102** and a median of about **49**.
- The SKUs that need the most safety stock combine **high demand variability** with **long lead times**.
- A higher service level is expensive: going from 75% to 95% more than doubles the safety stock.
- The normal formula and the non-parametric method give similar averages, but the normal formula gives more safety stock to the largest SKUs and less to many smaller ones.

## Skills applied

- Python (`pandas`, `numpy`, `scipy`)
- Data inspection and cleaning (outliers, sign errors, missing values)
- Filtering, grouping and aggregating data
- Inventory analytics (safety stock, service levels, z-scores)
- Parametric vs. non-parametric methods
- Jupyter Notebooks, Git and GitHub

## Author

**Andrea Stanić** – MS in Business Analytics student, CSUSM  
E-portfolio: [dea2001-andrea.github.io](https://dea2001-andrea.github.io)
