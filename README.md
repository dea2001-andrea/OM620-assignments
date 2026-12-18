# Safety Stock Calculation

**Aim:** Calculate how much safety stock each product (SKU) should have, first from a raw CSV file of 760,460 transactions (Part 1), and then from a SQL database with a formula that also includes the variability of lead time (Part 2).

This project was completed for **OM 620: Tools and Technologies for Business Analytics**, part of my MS in Business Analytics at California State University San Marcos. The analysis was done in Python using a Jupyter Notebook with `pandas`, `numpy`, `scipy` and `sqlite3`, and SQL queries in SQLite.

## The business problem

A company that keeps products in stock has to decide how much of each product to hold. Customer demand is never exactly the same from one order to the next, and new stock takes time to arrive after it is ordered (the **lead time**). If demand is higher than expected while the company waits for new stock, it can run out of the product.

**Safety stock** is the extra inventory kept on top of normal stock to protect against this. Too little safety stock leads to stockouts and lost sales, and too much ties up money in inventory that sits in a warehouse. The question in this project is: **how much safety stock should each product have?**

The answer depends on how much each product's demand varies and how long it takes to restock. These are combined in the formula:

**Safety stock = z × σ × √L**

where z is the z-score of the chosen service level, σ is the standard deviation of demand and L is the lead time in days. The data first had to be cleaned, because errors such as wrong lead times or negative quantities would directly change σ and L, and therefore the safety stock.

## Approach

**Part 1** uses a CSV file and the formula above:


| Step | Task | Why it is needed |
|---|---|---|
| 1 | Load and inspect the data | Understand the structure and make column names consistent |
| 2 | Find and correct errors in the numeric columns | Lead time and order quantity go directly into the formula |
| 3 | Handle missing values | Keep all rows without distorting the grouping by SKU |
| 4 | Add helpful columns | Country and sales value give context about the transactions |
| 5 | Select the products that need safety stock | Only finished goods made to stock are held in inventory |
| 6 | Summarize demand and lead time for each SKU | Gives σ and L for each product |
| 7 | Find the z-scores for the service levels | Gives z for 75%, 90% and 95% |
| 8 | Calculate safety stock | Combines z, σ and L for each SKU |
| 9 | Analyze the results | Largest, smallest and average safety stock |
| 10 | Check the normal assumption | Compares the formula with a non-parametric method |
| **Part 2** | | |
| 11 | Explore the database and write the SQL queries | The data is stored in five SQLite tables |
| 12 | Run the SQL queries from Python | Brings the query results into pandas |
| 13 | Clean the transaction data | The join repeats orders, so each order must be counted once |
| 14 | Calculate daily demand and lead time statistics | Gives D, σD, L and σL for each SKU |
| 15 | Calculate safety stock with lead time variability | Uses a formula that includes both sources of uncertainty |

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
│   ├── transaction_data.csv          # Part 1: raw transaction data (760,460 rows, 9 columns)
│   ├── meta_data.csv                 # Part 1: description of each column
│   ├── inventory_management.db       # Part 2: SQLite database (5 tables)
│   └── safety_stock.csv              # Part 2: saved safety stock results
├── queries/                          # Part 2: SQL queries
│   ├── explore_db.sql                # exploration of the database tables
│   ├── transaction_sku_data.sql      # transactions joined to the SKU table
│   └── sku_leadtime.sql              # lead time in days for each production order
├── images/                           # screenshots of notebook outputs used in this README
├── notebooks/
│   └── safety_stock_calculation.ipynb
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
3. Open `notebooks/safety_stock_calculation.ipynb` in Jupyter or VS Code and run the cells from top to bottom. The notebook reads the data from `../data/` and the SQL queries from `../queries/`, so keep the folder structure as it is. `sqlite3` comes with Python, so it does not need to be installed.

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

# Part 1 – Safety stock from a CSV file

## Step 1 – Load and inspect the data

**Objective:** Understand how the data is structured before changing anything.

The structure of the data was checked with `.info()` and a random sample of rows with `.sample(5)`. This shows the number of rows, the column names, data types and how many values are filled in each column.

The dataset has 760,460 rows and 9 columns. Three column names do not match the metadata (`sku_numb3r` has a 3 instead of an e, and `Manufacturing Site` and `division Code` contain capital letters and spaces). They were renamed to `sku_number`, `manufacturing_site` and `division_code` so all columns follow the same naming convention.

**Next:** with consistent names, the numbers themselves could be checked, because three of these columns go directly into the safety stock calculation.

## Step 2 – Find and correct errors in the numeric columns

**Objective:** Find values that cannot be right and correct them, since a wrong lead time or a wrong sign would change the safety stock.

`.describe()` gives summary statistics (count, mean, minimum, quartiles and maximum) for the numeric columns. The main thing to check is if the minimum and maximum values make sense compared with the rest of the data.

![Summary statistics of the raw data](images/step2_describe_raw.png)

Three problems stand out, and each was corrected:

- **Lead time:** the maximum is **2,800 days**, while 75% of the values are exactly 28. Filtering for lead times above 100 days shows 10 transactions with 2,100 or 2,800 days. All other lead times are 14, 21 or 28 days, so these values most likely had two zeroes added by mistake. They were changed with `.replace({2100: 21, 2800: 28})`. Without this fix, a lead time of 2,800 would make the safety stock far too high.
- **Unit price:** 10 transactions have negative prices, but the numbers look like normal prices (for example −987 when most prices are around 980–1,020). They are data entry errors with the wrong sign and were converted to positive values with `.abs()`.
- **Order quantity:** 39,107 transactions have negative quantities. They follow the same pattern as the prices (normal quantities with the wrong sign), so they were also converted with `.abs()`. This matters because the standard deviation of order quantity is part of the formula, and keeping the negative values would make demand look more variable than it is.

After the corrections, the maximum lead time is 28 days and there are no negative prices or quantities:

![Summary statistics after the corrections](images/step2_describe_clean.png)

**Next:** the numbers were correct, but some columns still had missing values.

## Step 3 – Handle missing values

**Objective:** Make sure missing values do not remove useful information or distort the grouping by SKU later.

`.isna().sum()` counts the missing values in each column. Five columns have missing values. The largest are `manufacturing_site` (147,478 missing, about 19% of the data) and `division_code` (53,231), followed by stocking type (15,173), inventory type (13,042) and SKU (2,623).

Each transaction has several layers of information (SKU, inventory type, stocking type, site and division). Dropping a row because one of them is missing would also remove the information in all the others, so **all missing values were filled with "Unknown"** instead. This keeps every row. Rows that cannot be used for safety stock (an "Unknown" inventory type, stocking type or SKU) are removed in Step 5, when the products are selected. After this step, no missing values remain.

**Next:** before selecting the products, two helpful columns were added.

## Step 4 – Add helpful columns: country and sales value

**Objective:** Add context about where the transactions come from and how large they are. These columns are not part of the formula, but help describe the products.

The manufacturing site ID starts with a country code (for example `CA-5A` is a site in Canada). A new `country_code` column was created by checking which letters each site ID starts with (`.str.startswith()`), and assigning US, CA, PL or JP.

![Transactions by country](images/step4_country_codes.png)

Most transactions come from Canada (CA), followed by Japan (JP), the US and Poland (PL). The "Unknown" values come from the missing manufacturing sites.

A `total_sales_value` column (quantity × unit price) was also created, to find the largest transactions.

**Next:** the data was narrowed down to the products that safety stock can be calculated for.

## Step 5 – Select the products that need safety stock

**Objective:** Keep only the transactions relevant for safety stock and describe the selection.

Safety stock only makes sense for products that are kept in inventory and ready to sell, so the data was filtered for **finished goods (FG)** with a **make to stock (MTS)** policy. Products that are made or assembled to order are not held in stock in advance. Transactions with an "Unknown" SKU were also removed, because grouping by SKU would otherwise treat all unknown products as one product.

Counting the values in the `sku_number` column of the filtered data shows how many different products there are:

![Number of unique SKUs](images/step5_unique_skus.png)

The selected data has **360 unique SKUs**, 20 manufacturing sites and 55 divisions (both counts include "Unknown"). The largest transactions are around 180–190 units and close to $190,000 (the largest is about $188,800), all with a lead time of 28 days.

**Next:** the data still had one row per transaction, but the formula needs σ and L for each product.

## Step 6 – Summarize demand and lead time for each SKU

**Objective:** Create one row per SKU with the inputs for the formula.

The FG + MTS transactions were grouped by `sku_number` with `.groupby()`, and `.aggregate()` calculated the minimum, maximum, average, median, variance and standard deviation of order quantity, plus the average lead time, for each SKU in one step.

![Statistics for each SKU](images/step6_sku_stats.png)

The result has **360 rows**, one for each SKU. The `std_quantity` column is σ and `avg_lead_time` is L.

**Next:** the last missing part of the formula was z.

## Step 7 – Find the z-scores for the service levels

**Objective:** Find the z-score for the 75%, 90% and 95% service levels.

The z-score shows how many standard deviations above average demand the stock has to cover. It was calculated with `norm.ppf()` from SciPy, which uses the standard normal distribution.

The z-scores are **0.674** (75%), **1.282** (90%) and **1.645** (95%). A higher service level needs a higher z-score, which means more safety stock.

## Step 8 – Calculate safety stock

**Objective:** Combine z, σ and L to calculate the safety stock of each SKU.

Safety stock was calculated for each SKU with the formula **Safety stock = z × σ × √L**, using `np.sqrt()` for the square root of the lead time.

![Safety stock at the three service levels](images/step8_safety_stock.png)

Safety stock grows quickly with the service level. For example, SKU `00D0DF3B` needs about 71 units at 75%, 134 at 90% and 173 at 95%. Going from a 75% to a 95% service level more than doubles the safety stock.

**Next:** with a safety stock for every SKU, the results were compared across all products at the 95% service level.

## Step 9 – Analyze the results

**Objective:** Find the largest, smallest and average safety stock at the 95% service level, and explain the differences.

Sorting the SKUs by `safety_stock_95` shows the products with the largest and smallest safety stock.

![SKU with the largest safety stock](images/step9_largest.png)

![SKU with the smallest safety stock](images/step9_smallest.png)

- **Largest:** SKU **A4287F10**, about **347 units**. It has the highest demand variability of all SKUs (standard deviation of 41.2) and a long lead time (about 26 days).
- **Smallest:** SKU **83AE2839**, about **35 units**. It has the most stable demand (standard deviation of 5.7) and the shortest lead time (14 days).
- **Average:** about **102 units**, but the median is only about 49 units. A smaller group of high-demand, high-variability SKUs pull the average up, so safety stock should be planned for each SKU separately rather than using one average.

**Next:** these results rely on the formula's assumption that demand is normally distributed, so the last step checks that assumption.

## Step 10 – Check the normal assumption with a non-parametric method

**Objective:** Calculate safety stock without assuming any distribution, and compare it with the formula.

The formula assumes that demand follows a **normal distribution**, but real demand does not have this distribution in most cases. As a comparison, safety stock was calculated again using the actual order quantities of each SKU.

1. For each SKU, the **empirical quantile** was found with `mquantiles` from SciPy. For example, the 95% quantile is the order size that 95% of that SKU's orders stay below.
2. The average demand was subtracted from the quantile, which gives how far above average the stock needs to reach.
3. The result was multiplied by the square root of the lead time, like in the original formula.

**Non-parametric safety stock = (empirical quantile − average demand) × √L**

![Normal vs. non-parametric safety stock](images/step10_np_vs_normal.png)

On average, the two methods give almost the same safety stock (about 102 units), but the non-parametric results are less spread out (a maximum of about 265 units instead of 347). The normal formula seems to **overestimate** safety stock for the high-demand SKUs and **underestimate** it for the smaller SKUs. Both methods agree on which products need the most safety stock.

---

# Part 2 – Safety stock from a SQL database, with lead time variability

Part 1 treated the lead time of each SKU as fixed and used data from a CSV file. Part 2 repeats the calculation under more realistic conditions: the data is stored in a **SQLite database**, so it is pulled with **SQL queries** run from Python, and safety stock is calculated with a formula that includes the **variability of both demand and lead time**:

**SS = z × √(L × σD² + D × σL²)**

where z is the service-level coefficient, L the average lead time (days), σL the standard deviation of lead time, D the average daily demand and σD the standard deviation of daily demand. Because lead time is in days, demand is also measured per day.

## Step 11 – Explore the database and write the queries

**Objective:** Understand the five tables in the database and write two queries that return the data needed for the calculation.

General `SELECT` queries were run on each table first (`queries/explore_db.sql`). The database has a SKU table (1,249 rows), a lead time table (100,118 rows) and one transaction table for each year from 2022 to 2024 (500,589 orders in total). Three findings shaped the rest of the analysis:

- Every column is stored as text and missing values are stored as `"NA"`, so the queries need `CAST` before any calculation.
- The SKU table has only **508 unique SKUs in 1,249 rows**, because some SKUs are listed up to 9 times with different types and prices. Joining on `sku_number` therefore repeats transactions.
- Lead times range from 0 to 57 days, with an average of about 26 days and a standard deviation of about 8, so lead time variability matters.

Two queries were saved in the `queries` folder:

- **`transaction_sku_data.sql`** joins each year's transactions to the SKU table with a `LEFT JOIN` and stacks the three years with `UNION ALL` (not `UNION`, which would remove duplicate rows), adding each SKU's inventory type, stocking type and unit price.
- **`sku_leadtime.sql`** calculates the lead time of every production order by subtracting the two dates with SQLite's `julianday()` function, because dates stored as text cannot be subtracted directly. Rows with a `"NA"` SKU are removed with `WHERE`.

## Step 12 – Run the SQL queries from Python

**Objective:** Turn the two queries into the pandas DataFrames `transaction_data` and `lead_time`.

The notebook connects to the database with `sqlite3.connect()`, reads each saved `.sql` file, and runs it with `pd.read_sql_query()`, which returns the result as a DataFrame. Counting the rows confirms the duplicate problem found in Step 11:

![Rows after the join compared with unique orders](images/step12_duplicate_rows.png)

The joined table has 1,930,537 rows, but there are only 500,589 real orders.

## Step 13 – Clean the transaction data

**Objective:** Make sure every order is counted exactly once and can be tied to a product.

Orders with a `"NA"` SKU were removed, and only one row was kept per `order_id`. Without this step, SKUs listed several times in the SKU table would look like they have 2–9 times more demand than they really do. **499,898 orders** remain, which is exactly the 500,589 original orders minus the 691 without a SKU.

## Step 14 – Calculate daily demand and lead time statistics

**Objective:** Calculate D, σD, L and σL for every SKU.

Orders were summed by SKU and day. A SKU is not ordered every day, and the days without orders count as **zero demand**, otherwise the average would be too high. The average and standard deviation of daily demand were therefore calculated over all 1,095 days in the data, using each SKU's total and squared total demand. The average and standard deviation of lead time were calculated from the `lead_time` table with `.groupby()`.

## Step 15 – Calculate safety stock with lead time variability

**Objective:** Combine the demand and lead time statistics and calculate safety stock at the 80%, 90% and 95% service levels.

The two tables were merged on `sku_number` and the formula was applied, with z values of 0.8416 (80%), 1.2816 (90%) and 1.6449 (95%).

![SKUs with the largest safety stock](images/step15_safety_stock.png)

![Summary of safety stock at the three service levels](images/step15_summary.png)

Safety stock was calculated for **507 SKUs**. At the 95% service level, the median is about **109 units** but the mean is about **475**, and the largest is SKU 0F77CE34 with about **2,121 units**. The SKUs with the largest safety stock have high and unpredictable daily demand. Raising the service level from 80% to 95% almost doubles the safety stock for every SKU (1.6449 / 0.8416 ≈ 1.95). The results are saved to `data/safety_stock.csv`.

---

## Summary of findings

- The raw data had several errors that would have changed the safety stock results: lead times with extra zeroes, negative prices and quantities, and missing values.
- After cleaning and selecting the products, safety stock was calculated for **360 finished-goods, make-to-stock SKUs**.
- At a 95% service level, safety stock ranges from about **35 units** (SKU 83AE2839) to about **347 units** (SKU A4287F10), with an average of about **102** and a median of about **49**.
- The SKUs that need the most safety stock combine **high demand variability** with **long lead times**.
- A higher service level is expensive: going from 75% to 95% more than doubles the safety stock.
- The normal formula and the non-parametric method give similar averages, but the normal formula gives more safety stock to the largest SKUs and less to many smaller ones.
- **Part 2:** joining the transactions to a SKU table with repeated listings multiplied the orders (1.93 million rows for 500,589 orders). Counting each order once was essential, otherwise demand and safety stock would have been several times too high.
- **Part 2:** with lead time variability and days without orders included, safety stock for 507 SKUs at 95% has a median of about 109 units and a maximum of about 2,121 units.

**Recommendation:** Set safety stock for each SKU separately, include lead time variability wherever production times change, and check the non-parametric results for the high-variability SKUs with long lead times, where the methods differ the most. The duplicate listings in the SKU table should be cleaned before its stocking types and prices are used, for example to value the safety stock in dollars.

## Skills applied

- Python (`pandas`, `numpy`, `scipy`, `sqlite3`)
- SQL (SQLite: `LEFT JOIN`, `UNION ALL`, `CAST`, `julianday()`)
- Data inspection and cleaning (outliers, sign errors, missing values)
- Filtering, grouping and aggregating data
- Inventory analytics (safety stock, service levels, z-scores, lead time variability)
- Parametric vs. non-parametric methods
- Jupyter Notebooks, Git and GitHub

## Author

**Andrea Stanić** – MS in Business Analytics student, CSUSM  
E-portfolio: [dea2001-andrea.github.io](https://dea2001-andrea.github.io)
