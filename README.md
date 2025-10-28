# PAYMENT CARD FRAUD DATA GOVERNANCE PROJECT

---

# Project Description
This project demonstrates an **end-to-end Data Governance lifecycle**, transforming a raw transaction dataset into a trusted, secure, and high-quality data asset. The core storytelling focuses on a new data source that requires validation before being used for critical fraud analytics.

I define and implement governance policies across the entire data journey:
* **SQL:** Used for initial **Data Quality Profiling** and the enforcement of **Completeness and Validity** rules.
* **Python:** Used to apply the **Data Security Policy** through classification, hashing (anonymization of IDs), and generalization of sensitive location data.
* **Power BI:** Used to communicate data health via a **Data Quality Scorecard**, showing stakeholders the level of data trust.

The overall goal is to showcase the ability to define, manage, and enforce data policies (**DMBOK principles**), transforming data from a raw state into a reliable, compliant, and analysis-ready asset.
---

# Governing Principles & Objectives
### 1. KDQI Focus (Completeness & Validity):

The primary objective of the Data Quality policy is to ensure the integrity and reliability of all **Key Data Elements (KDEs)** essential for fraud risk analysis. Quality management efforts are prioritized on the following dimensions and fields:

* **Integrity (Completeness & Uniqueness):** The **`transaction_id`** must be 100% complete and unique to guarantee the structural integrity of the dataset for all subsequent joins and analysis.
* **Completeness & Time Risk:** Critical risk-defining fields—**`purchase_amount`**, **`payment_method`**, **`customer_age`**, **`device_type`**, **`transaction_date`**, and **`transaction_time`**—must meet the defined completeness threshold, as missing values directly compromise the ability to calculate fraud risk scores.
* **Validity & Target:** All KDEs must adhere to established business rules (e.g., **`purchase_amount`** must be positive; time/date must be recent). The target variable, **`fraud_flag`**, must be strictly boolean to ensure logical accuracy and fitness for purpose.

---

### 2. Data Security Objective (Privacy):

The core security objective is to protect customer privacy by classifying data and applying **DMBOK-aligned** anonymization techniques before the dataset is used for analysis. This policy is governed by three tiers of sensitivity:

* **High Sensitivity (Direct Identifiers):** Fields like **`customer_id`** are subject to **irreversible Hashing** to prevent the re-identification of any individual.
* **Medium Sensitivity (Semi-Identifiers):** Contextual fields such as **`location`**, **`customer_age`**, and **`ip_address`** pose a risk of being combined to re-identify a customer. These fields will be protected through **Generalization** (grouping into broader categories/ranges).
* **Compliance Target:** All final data used in the Power BI Scorecard must be **non-personally identifiable information (Non-PII)**, ensuring the project adheres to strict privacy and data protection standards.

**3. Terminology Objective (Standardization):**
The primary objective is to eliminate ambiguity in reporting and analysis by establishing a **single source of truth** for all core business and quality metrics.

* **Data Catalog Mandate:** All Key Data Elements (KDEs), metrics, and calculated fields (e.g., 'Fraud Rate', 'Completeness Rate') must have a formal, documented definition within the project's **Data Catalog/Glossary**.
* **Consistency in Reporting:** This policy ensures that the same terminology, calculation logic, and data source are used across all reports and dashboards, fostering trust and enabling consistent decision-making across the organization.
* **KDQI Formalization:** The calculation and interpretation of all Key Data Quality Indicators (KDQIs) will be standardized, guaranteeing that the Data Quality Scorecard accurately reflects the health of the data.
---

# Data Source
Dataset downloaded from Kaggle with the URL:
https://www.kaggle.com/datasets/pratyushpuri/payment-card-fraud-detection-with-ml-models-2025

- Title: Payment Card Fraud Detection 2025
- Author: Pratyush Puri

Many thanks to the author for their dataset that made the development of this project possible.
---

# 1. Data Lineage & Initial Quality Assessment (SQL)
## Tools Used
* **PostgreSQL:** Utilized as the primary database management system for initial **Data Quality Profiling**, data validation, and the enforcement of the first set of **Data Governance rules** (e.g., handling null values and ensuring data type consistency).
* **pgAdmin 4:** Used as the graphical user interface (GUI) client to connect to the PostgreSQL server, manage the database, and review data output.
* **Visual Studio Code:** Employed as the integrated development environment (IDE) for writing, debugging, and documenting all SQL queries, which serve as the foundation for the Data Quality Policy Implementation.
---
### Data Quality Dimensions (Completeness, Validity)

The initial profiling queries were executed against the original dataset to establish the **Data Quality Baseline** across all Critical Key Data Elements (KDEs).

* **Record Count:** The dataset contains **2,133** total records, which serves as the denominator for all quality metrics.

* **Fraud Distribution:** *(Note: The fraud distribution count is usually calculated later in the analysis phase, but for initial KDQI assessment, we focus on the integrity of the flag itself.)*
    * **Result:** The `fraud_flag` domain check returned **0** violations (`Invalid_Fraud_Flag_Count = 0`). This confirms the target variable is $100\%$ valid, ensuring the subsequent fraud analysis is based on structurally correct labels.

* **Null & Inconsistency Identification (Baseline Quality):**
    * **Uniqueness & Validity (100% Pass):**
        * The **`transaction_id`** passed the Uniqueness check with **0** duplicates, ensuring **structural integrity**.
        * The **`Range Check`** (Query 3) returned **0** violations across critical numerical and temporal fields (`purchase_amount`, `customer_age`, `transaction_date`/`time`).
        * The categorical fields (`device_type`, `location`) passed the **Coherence Check**, showing clean distributions with no obvious inconsistencies (typos or case-sensitivity issues).
    * **Completeness Issues (Focus for Cleaning):** The profiling identified a single, concentrated issue that violates the Completeness policy:
        * Both **`customer_age`** and **`payment_method`** exhibited an identical count of **106** incomplete records.
        * These 106 records are **`NULL`** in `customer_age` and contain the logical null value **`'None'`** in `payment_method`. This suggests a shared data entry error at the source.
### Data Quality Policy Implementation

Based on the profiling results, the implementation of Data Governance rules was highly focused on the **106 incomplete records** to prepare the dataset for analysis.

#### * **Handling Nulls in `payment_method`:**

* **Policy:** The logical null value `'None'` in the `payment_method` column complicates analysis as it is treated as a distinct, valid category. The policy dictates standardizing this value to the SQL **`NULL`** value to accurately reflect its missing status.
* **Action (SQL):** An `UPDATE` statement was executed to convert the specific string value.
* **Result:** **106** rows were successfully updated, cleaning the logical nulls.

#### * **Handling Nulls in `customer_age`:**

* **Policy:** The `customer_age` field is critical for fraud risk analysis. With **106** missing records (approximately 5% of the data), the most conservative policy for maintaining data integrity and avoiding imputation bias was **deletion**.
* **Action (SQL):** A `DELETE` statement was executed to remove all records where `customer_age` was `NULL`.
* **Result:** **106** rows were deleted from the dataset.
* **Final Status:** After enforcement, the final record count is **2,027** ($2,133 - 106$). All remaining critical KDEs now have **$100\%$ completeness**.


---

### 2. Data Security & Privacy Policy (Python)

The objective of this phase was to apply strict privacy and anonymization policies to all Critical Key Data Elements (KDEs) to ensure the final dataset (`governed_transactions` table) is safe and compliant for downstream Fraud Modeling.

#### 🛠️ Tools Used
* **Python Libraries:** `pandas`, `hashlib`, `psycopg2`, `StringIO`.
* **Database:** PostgreSQL (`governed_transactions` table).

#### 🛡️ Data Classification and Sensitivity
* **Sensitivity Review:** Based on the EDA, the columns **`customer_id`**, **`location`**, **`ip_address`**, and **`customer_age`** were classified as high sensitivity due to their potential for direct or indirect individual identification.

---

#### 📈 Exploratory Data Analysis (EDA) - Key Findings (Justification for Governance)

The EDA phase was conducted to understand fraud distribution, identify predictive signals, and **justify the Data Governance policy decisions**.

* **Payment Method:** Identified a strong signal where one specific payment method showed a significantly higher fraud rate ($\sim 15\%$) compared to the overall average ($\sim 5\%$), making it a crucial predictive feature.
* **Geographical Risk (Location):** Analysis revealed the existence of geographical **hotspots**. Certain locations had an abnormally high fraud rate, directly informing the decision to apply **Hashing** to the `location` column to protect these areas.
* **Age Risk (Customer Age):** Fraud probability was not linear but concentrated within specific **age brackets**. This finding justified the **Bucketing** policy, converting exact ages into ranges (`19-30`, `31-45`, etc.) to preserve the signal while protecting privacy.
* **Purchase Amount:** Fraudulent transactions showed a median purchase amount that was slightly lower than legitimate transactions, indicating fraudsters tend to target smaller, less conspicuous amounts.

---

#### 🔒 Anonymization and Generalization Policy Implementation

Two primary governance policies were enforced based on the findings above:

* **High Sensitivity Policy (Hashing - SHA-256):**
    * **Method:** Irreversible **SHA-256 Hashing** was used to transform unique identifiers into codes. This preserves the **recurrence** signal while destroying the original identity.
    * **Applied Fields:** `customer_id`, `location`, `ip_address`.

* **Medium Sensitivity Policy (Generalization/Bucketing):**
    * **Method:** **Generalization (Bucketing)** was applied to the continuous numerical variable `customer_age` to reduce granularity, protecting the exact age while retaining the predictive risk signal.
    * **Applied Fields:** `customer_age`.
    * **Ranges Used:** `['0-18', '19-30', '31-45', '46-60', '60+']`.

---

### 3. Data Catalog & Glossary (Terminology Standardization)

#### 3.1. Key Data Elements (KDEs) Defined
These are the core columns in the `governed_transactions` table that are critical for Fraud Risk Monitoring and Business Operations.

| KDE (Data Field) | Data Type | Business Purpose | Criticality |
| :--- | :--- | :--- | :--- |
| `transaction_id` | String | Primary Key (PK). Unique identifier for every event. | **High** (Ensures data integrity) |
| `purchase_amount` | Numeric | Monetary value of the transaction. | **High** (Core of risk analysis/loss calculation) |
| `fraud_flag` | Boolean (0/1) | Model output identifying fraudulent transactions. | **High** (Core of risk analysis/KPIs) |
| `customer_age` | Numeric | Customer's age for segmentation and risk analysis. | **Medium** (Used for critical charting) |
| `payment_method` | String | Method used for payment (e.g., Credit Card, Bank Transfer). | **Medium** (Used for completeness checks) |

#### 3.2. Key Data Quality Indicators (KDQIs) Defined
These are the formal metrics and thresholds (Rules) used in the Scorecard to measure the quality of the KDEs and the overall risk posture.

| KDQI (Metric) | Quality Dimension | KDE / Subject | Business Rule & Thresholds |
| :--- | :--- | :--- | :--- |
| **Duplicates Values** | Integrity / Uniqueness | `transaction_id` (PK) | **Rule:** Must be **zero (0)**. (Color: Black) |
| **Unknown Payment %** | Completeness / Validity | `payment_method` | **Rule:** Must be under **1.0% (0.01)**. (Color: Red if > 0.01) |
| **Fraud Rate** | Consistency / Frequency | `fraud_flag` | **Rule:** Must be under **1.0% (0.01)**. (Color: Red if > 0.01) |
| **Monetary Loss** | Accuracy / Financial Impact | `purchase_amount` | **Rule:** Must be kept under **$8,000** (Green zone). |
| **Avg. Fraud Amount** | Accuracy / Financial Impact | `purchase_amount` | **Rule:** Must be kept under **$100** (Green zone). |

##### Color Thresholds (Alerting System)
The following color coding is used across all KDQIs to provide immediate visual alerting:

| Range / Condition | Color Code | Hex Code | Alert Level |
| :--- | :--- | :--- | :--- |
| **Perfect / Low Risk** | Green | `#107C10` | **Target Met.** Data is high quality or risk is acceptable. |
| **Warning / Monitoring**| Orange | `#FF8C00` | **Attention Required.** Approaching critical limits. |
| **Critical / Action** | Red | `#C42B1C` | **Immediate Action.** Quality failure or risk threshold exceeded. |

---

### 4. Data Quality Scorecard & Communication (Power BI)

#### Key Data Quality Indicators (KDQIs) Mapped

These indicators from the Data Catalog are actively monitored in the Power BI Scorecard, mapped to core Quality Dimensions:

* **Completeness Rate:** Monitored by the **`Unknown Payment %`** KPI.
* **Validity Rate:** Monitored by the **`Duplicates Values`** and **`Risk Flag Duplicates`** KPIs.
* **Security Compliance Rate:** Monitored by the successful implementation and audit of **Hashing/Bucketing** policies based on EDA.

#### Scorecard Visualizations & Insights

* **Scorecard Dashboard:** The primary view is structured into three clear areas: **Context/Volume** (Total Transactions), **Data Governance** (Integrity & Completeness KPIs with visual alerts), and **Risk Management** (Fraud Rate, Monetary Loss, Avg. Fraud Amount).
* **Quality Trend Analysis:** Time-series charts are used to track core KDQIs (e.g., `Unknown Payment %`) over time. This functionality is essential for identifying the **exact date and source of quality degradation** and measuring the success of remediation efforts.

#### Governance Insights (Executive Summary)

The analysis confirms two critical areas of focus: the persistent **structural quality failure** demonstrated by the **5.08% failure rate** in `payment_method` completeness, and the financial risk indicated by the **3.11% Fraud Rate**, which remains significantly above the acceptable business threshold. Data governance efforts must focus on fixing the root cause of the payment method errors.

---

### 5. Data Governance Scorecard Demonstration

The following demonstration provides a quick overview of the Scorecard's interactive capabilities and visual alerting system, focusing on its role as a proactive auditing tool.

* **Demo Format:** [15 second GIF/Video]
* **Key Action Demonstrated:** Filtering the data by the **Date Slicer** to show the dynamic response of the **Key Data Quality Indicators (KDQIs)** and **Risk KPIs**, proving the alert system functions correctly.
* **Proof Point:** The visual change in color (e.g., from **Red** to **Orange/Green**) confirms that the Scorecard's thresholds are working effectively to flag temporary deviations in data quality or fraud activity.

---
#### Visual References
* **Screenshot 1: Critical State** - ![Scorecard Critical State](assets/scorecard_critical_state.png)
* **Screenshot 2: Analysis View** - ![Scorecard Analysis Mitigation](assets/scorecard_analysis_mitigation.png)

**Demo Video:** ![Governance Risk Alert Demo](assets/governance_risk_alert_demo.gif)

---

### 6. What I Learned (Governance Focus)

This project focused on transforming raw data into a proactive governance and risk management tool. The key lessons learned are:

* **⚖️ The Governance-Utility Balance (Anonymization):** I learned how to strategically implement data governance policies (e.g., **Hashing** for `location` and **Bucketing** for `customer_age`). This ensures that crucial predictive signals discovered during EDA (e.g., age brackets, geographical hotspots) are preserved for model building while strictly adhering to data privacy and compliance requirements.
* **🔗 KDQIs Must Drive Business Action:** The most critical lesson was linking quality metrics to financial impact. The **`Unknown Payment %`** is not just a missing value problem; it represents **corrupt data that cannot be screened for fraud**, directly contributing to the elevated **`Monetary Loss`** and overall risk exposure.
* **📢 Communicating Risk Through Visual Alerting:** I mastered the use of **KDQI thresholds** and **Conditional Formatting (Red/Orange/Green)** to abstract complex financial metrics (`Fraud Rate`, `Avg. Loss`) into an executive Scorecard. This methodology forces immediate attention and action when thresholds are breached.
* **🛠️ Integrity Check for Financial KPIs:** The necessity of performing deep integrity checks on the **`fraud_flag`** itself was reinforced. Duplicates on the transaction key could lead to an artificial inflation of the **`Fraud Rate`**, demonstrating that data quality validation must prioritize the variables driving core financial KPIs.
* **📈 The Power of Trend Analysis:** The ability to instantly filter the Scorecard and see the dynamic change in color alerts proves that Governance Scorecards are not static reports, but **active auditing tools** designed to pinpoint the date and source of quality failures.

---

### 7. Governance Challenges & Strategic Recommendations

This project highlighted two major areas requiring immediate strategic intervention, leading to three concrete recommendations for the Data Engineering and Business teams.

#### 🛑 Governance Challenges Identified

* **Challenge 1: Structural Data Completeness Failure:** The persistent **~5% rate of 'Unknown Payment Method'** indicates a structural failure in the data ingestion pipeline (ETL/ELT). This data corruption is the highest priority Governance challenge, as it renders a significant portion of the transactions unusable for predictive modeling and risk control.
* **Challenge 2: Elevated Risk Posture:** The **Fraud Rate (~3.1%)** is significantly above the business's target of 1.0%, leading to a consistent **Monetary Loss** in the warning/critical zone. The inability to fully screen the 'Unknown' transactions likely contributes to this high risk.
* **Challenge 3: Managing Anonymized Signals:** While **Hashing** and **Bucketing** policies protect privacy, they introduce the complexity of managing and auditing the data transformations. This requires a formal process to ensure the anonymized columns remain usable and stable for the machine learning models.

#### 🚀 Strategic Recommendations

1.  **Mandate Pipeline Fix (Focus: Completeness):**
    * **Recommendation:** Issue a high-priority ticket to the Data Engineering team to **diagnose and repair the source of the 'Unknown Payment Method' error**. This is the only way to shift the corresponding KDQI out of the critical zone and instantly improve the coverage of the fraud model.
2.  **Model Retraining with Governed Features (Focus: Risk Reduction):**
    * **Recommendation:** Utilize the newly created governed features (`customer_age` Bucketed, `location` Hashed) to **retrain the production fraud detection model**. This ensures that the model leverages strong predictive signals while fully complying with privacy policies, leading to a more effective reduction of the **3.1% Fraud Rate**.
3.  **Establish KDQI Remediation Ownership (Focus: Accountability):**
    * **Recommendation:** Assign clear ownership to specific KDQIs. The **Data Governance/Operations team** should own the `Unknown Payment %` KPI (accountable for the fix), and the **Risk/Fraud Team** should own the `Fraud Rate` KPI (accountable for mitigation). This clarifies accountability and streamlines future actions.

---

### 8. Conclusion: Demonstrating Data Trust

This project successfully established **Data Trust** by transforming raw, siloed, and high-risk transactional data into a unified, actionable **Data Governance Scorecard**. We demonstrated that Data Governance is not merely a compliance task, but a direct driver of **financial mitigation**. By strategically implementing KDQIs with rigorous thresholds, the dashboard now proactively highlights critical failures—such as the persistent **~5% rate of 'Unknown Payment Method'**—before they translate into substantial financial losses (Monetary Loss). The integration of anonymization policies (Hashing and Bucketing) further proves that **risk analysis and privacy compliance can coexist**. This Scorecard is now the central source of truth for both Data Operations and Risk Management, ensuring that strategic decisions are based on accurate, timely, and governed data.