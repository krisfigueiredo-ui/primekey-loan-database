# PrimeKey Consulting — Loan Operations Database

A relational database design for **personal and small-business lending**, covering the full loan lifecycle from application through repayment, collateral, and default collection.

Built as a graduate team project (BTE 423) by five people acting as a consulting firm, PrimeKey Consulting. The deliverable is a complete data model: conceptual, logical, and physical ERDs, a full data dictionary, a normalized relational implementation, and ten analytical queries answering real lending questions.

---

## The team

This was a team build, and the design is genuinely the product of five perspectives — an operations view, an engineering view, a financial view, and a reporting view all had to agree before a table shape was settled.

| | Role | Contribution |
|---|---|---|
| **John Munitz** | Project Lead / Lead Operations Manager | Organized and managed the core information supporting personal and small-business lending — customer details, loan structures, interest rates, and payment activity. Kept the model aligned with real-world banking operations so it could support reliable decision-making. |
| **Shanshan Liu** | Senior Operations Analyst | Translated practical loan-review workflows into a structured, scalable data model. Defined the core operational entities, drove normalization decisions, and shaped how loan performance and default risk are monitored. |
| **Haotong Liu** | Senior Data Engineer | Built and validated the database architecture — reviewing table structures, relationships, and constraints to ensure the physical model held together and enforced what the logical model promised. |
| **Kristofor Figueiredo** | Senior Financial Analyst | Defined the financial measures the schema needed to support: loan exposure, borrowing concentration, loan-to-value, and collection performance. Worked backward from the reporting questions to confirm the model could actually answer them. |
| **Arthur Luiz Bianchi** | Business Intelligence Lead | Designed the dashboards and reporting frameworks that turn the schema into readable insight, ensuring the technical model produced accessible, real-time visibility rather than just correct storage. |

The team operated under a written charter covering conduct, participation, communication, and problem-solving — agreed and signed by all five members before work began.

---

## Why this design

Three problems drove the model:

**Lifecycle management.** Personal and business loans need to be tracked continuously from application through approval, disbursement, repayment, and — where it happens — default and collection. A schema that only stores active loans can't answer questions about approval rates or time-to-decision.

**Operational efficiency.** A standardized data model that different financial institutions could adopt, rather than a schema shaped around one lender's quirks.

**Risk monitoring.** Centralized tracking of payment behavior and default indicators, so deteriorating loans surface from the data rather than from someone noticing.

---

## Data model

Ten tables. The central design decision is a **supertype/subtype split on customers**: every customer is either Personal or Business, never both, with shared attributes in `Customers` and type-specific attributes in the subtype tables.

```mermaid
erDiagram
    CUSTOMERS ||--o| PERSONAL_CUSTOMER : "is a"
    CUSTOMERS ||--o| BUSINESS_CUSTOMER : "is a"
    CUSTOMERS ||--o{ ACCOUNTS : owns
    CUSTOMERS ||--o{ LOAN_APPLICATIONS : submits
    CUSTOMERS ||--o{ LOANS : holds
    LOAN_APPLICATIONS ||--|| LOANS : becomes
    INTEREST_RATE ||--o{ LOANS : prices
    LOANS ||--o{ PAYMENTS : receives
    LOANS ||--o{ COLLATERAL : "secured by"
    LOANS ||--o{ COLLECTION_OUTREACH : triggers

    CUSTOMERS {
        char CustomerID PK
        varchar CustomerType "Personal or Business"
        varchar Email
        varchar City
        char State
        varchar RiskCategory
    }
    PERSONAL_CUSTOMER {
        char CustomerID PK "also FK to Customers"
        varchar FirstName
        varchar LastName
        date DOB
        char SSN "UNIQUE"
    }
    BUSINESS_CUSTOMER {
        char CustomerID PK "also FK to Customers"
        varchar BusinessName
        char EIN "UNIQUE"
        varchar ContactPersonName
        varchar BusinessType
    }
    LOAN_APPLICATIONS {
        char ApplicationID PK
        char CustomerID FK
        date Application_Date
        varchar Loan_Type
        decimal Requested_Amount
        varchar Application_Status
        date Decision_Date
    }
    LOANS {
        char LoanID PK
        char CustomerID FK
        char ApplicationID FK "UNIQUE - enforces 1:1"
        char RateID FK
        decimal Principal_Amount
        date Effective_Date
        date Maturity_Date
        varchar Payment_Frequency
        varchar Loan_Status
    }
    INTEREST_RATE {
        char RateID PK
        varchar Loan_Type
        decimal Prime_Rate
        decimal Margin_Rate
        date Effective_Date
    }
    PAYMENTS {
        char PaymentID PK
        char LoanID FK
        date Payment_Date
        decimal Payment_Amount
        varchar Payment_Method
    }
    COLLATERAL {
        char CollateralID PK
        char LoanID FK
        varchar Collateral_Type
        decimal Estimated_Value
        varchar Collateral_Status
    }
    COLLECTION_OUTREACH {
        char OutreachID PK
        char LoanID FK
        datetime Scheduled_Datetime
        varchar Contact_Method
        varchar Outreach_Status
        varchar Outcome_Notes
    }
    ACCOUNTS {
        char AccountID PK
        char CustomerID FK
        varchar Account_Type
        decimal Balance
        varchar Account_Status
    }
```

### Relationship rules

| Relationship | Cardinality | On delete |
|---|---|---|
| `Customers` → `PERSONAL_CUSTOMER` | 1 : 0..1 | CASCADE |
| `Customers` → `BUSINESS_CUSTOMER` | 1 : 0..1 | CASCADE |
| `Customers` → `Accounts` | 1 : N | RESTRICT |
| `Customers` → `Loan_Applications` | 1 : N | RESTRICT |
| `Customers` → `Loans` | 1 : N | RESTRICT |
| `Loan_Applications` → `Loans` | 1 : 1 | RESTRICT |
| `Interest_Rate` → `Loans` | 1 : N | RESTRICT |
| `Loans` → `Payments` | 1 : N | CASCADE |
| `Loans` → `Collateral` | 1 : N | CASCADE |
| `Loans` → `Collection_Outreach` | 1 : N | CASCADE |

The CASCADE/RESTRICT split is deliberate. Subtype rows and loan-dependent records (payments, collateral, outreach) have no meaning without their parent, so they cascade. Customers and loans are **restricted** — you should not be able to delete a customer who has loan history, because that history is the audit trail.

---

## Business rules enforced in the schema

These live as `CHECK` constraints and keys, not as application logic, so they hold no matter what writes to the database:

- **Mutually exclusive customer types** — each customer is Personal *or* Business, never both.
- **One application, one loan** — an approved application creates exactly one loan (1:1, enforced by a UNIQUE foreign key on `Loans.ApplicationID`).
- **Non-negative balances** — `CHECK (Balance >= 0)` on accounts.
- **Positive amounts** — requested amounts, principal, payments, and collateral values must all be `> 0`.
- **Valid date ordering** — `Maturity_Date >= Effective_Date`.
- **Constrained enumerations** — `Application_Status` limited to Pending/Approved/Rejected, `Loan_Status` to Active/Closed/Defaulted, `Collateral_Status` to Active/Released/Seized, `Payment_Frequency` to Weekly/Biweekly/Semi-Monthly/Monthly.
- **Rate versioning** — `Interest_Rate` is UNIQUE on (`Loan_Type`, `Effective_Date`), so rates are versioned over time rather than overwritten. A loan references the rate that applied when it was written.
- **Natural key uniqueness** — SSN unique on personal customers, EIN unique on business customers.

---

## Analytical queries

Ten questions the model was built to answer. These drove the design — several tables exist specifically because a question below would otherwise have been unanswerable.

| # | Question | What it exercises |
|---|---|---|
| 1 | Total loan exposure by loan type | Aggregation over `Loans` |
| 2 | Which customers have the highest total borrowing | Customer-level rollup, concentration risk |
| 3 | Approval rate of applications by loan type | `Loan_Applications` status distribution |
| 4 | How much has been collected per loan | `Payments` → `Loans` join |
| 5 | Which loan types generate the most payment activity | Multi-table aggregation |
| 6 | Average loan size, Personal vs Business | Supertype/subtype join |
| 7 | Loan-to-value across collateralized loans | `Collateral` ratio analysis |
| 8 | Which contact methods are most effective in collection | `Collection_Outreach` outcome analysis |
| 9 | Which cities generate the highest lending volume | Geographic rollup via `Customers` |
| 10 | Average time to approve an application | Date arithmetic on application → decision |

### Sample query logic

Written from the schema. The team's presentation carries the actual result sets; this repository documents the model and the query logic rather than reproducing outputs.

**Q6 — average loan size, Personal vs Business:**

```sql
SELECT  c.CustomerType,
        COUNT(DISTINCT l.LoanID)      AS loan_count,
        AVG(l.Principal_Amount)       AS avg_loan_size,
        SUM(l.Principal_Amount)       AS total_exposure
FROM    Customers c
JOIN    Loans     l ON l.CustomerID = c.CustomerID
GROUP BY c.CustomerType;
```

**Q7 — loan-to-value on collateralized loans:**

```sql
SELECT  l.LoanID,
        l.Loan_Type,
        l.Principal_Amount,
        SUM(col.Estimated_Value)                              AS collateral_value,
        l.Principal_Amount / SUM(col.Estimated_Value)         AS loan_to_value
FROM    Loans      l
JOIN    Collateral col ON col.LoanID = l.LoanID
WHERE   col.Collateral_Status = 'Active'
GROUP BY l.LoanID, l.Loan_Type, l.Principal_Amount
ORDER BY loan_to_value DESC;
```

**Q10 — average days to approve:**

```sql
SELECT  Loan_Type,
        COUNT(*)                                              AS decided_applications,
        AVG(DATEDIFF(Decision_Date, Application_Date))        AS avg_days_to_decision
FROM    Loan_Applications
WHERE   Application_Status <> 'Pending'
  AND   Decision_Date IS NOT NULL
GROUP BY Loan_Type;
```

**Q3 — approval rate by loan type:**

```sql
SELECT  Loan_Type,
        COUNT(*)                                                        AS total_applications,
        SUM(Application_Status = 'Approved')                            AS approved,
        SUM(Application_Status = 'Approved') * 1.0 / COUNT(*)           AS approval_rate
FROM    Loan_Applications
GROUP BY Loan_Type;
```

---

## Design challenges

**Inheritance mapping.** Relational databases have no native inheritance, so the mutually exclusive Personal/Business split has to be built by hand. The team implemented it as separate subtype tables sharing the supertype's primary key. Full enforcement of the *exclusivity* — guaranteeing a customer can't appear in both subtype tables — was noted as beyond what the model implements; doing it properly needs a trigger or a discriminator-plus-check pattern, and the team documented this as a known gap rather than claiming it was solved.

**Constraint enforcement.** Deciding what belongs in the schema versus the application. The team pushed rules like non-negative balances and valid payment frequencies into `CHECK` constraints so they can't be bypassed, accepting reduced flexibility in exchange for guarantees that hold regardless of what writes to the database.

**Rate versioning.** An early design stored a single rate per loan type, which breaks the moment rates change — historical loans would silently re-price. Making `Interest_Rate` unique on (`Loan_Type`, `Effective_Date`) and having loans reference a specific `RateID` fixed it.

---

## What I'd revisit

- **Enforce subtype exclusivity properly**, via a trigger or a discriminator column with a composite foreign key, rather than documenting it as a gap.
- **Add a payment schedule table.** `Payment_Frequency` on the loan describes the cadence but there's no expected-payment schedule to compare actual payments against, so "missed payment" can't be derived — only "no payment row exists," which is not the same thing.
- **Add balance derivation for loans.** Outstanding principal is currently implied by principal minus payments, which ignores interest allocation. A real system needs an amortization split.
- **Index the foreign keys** used by the reporting queries — `Payments.LoanID`, `Loans.CustomerID`, `Loan_Applications.CustomerID` — since every analytical query above joins on them.

---

## Repository contents

```
PrimeKey-Loan-Database/
├── README.md                  # this report
├── schema.sql                 # full DDL — tables, keys, constraints, indexes
├── docs/
│   ├── data-dictionary.md     # column-level spec for all 10 tables
│   └── PrimeKey_Data_Dictionary.docx
└── slides/
    └── PrimeKey-Loan-Operations-Database.pptx   # project presentation
```

[`schema.sql`](schema.sql) is runnable MySQL 8 DDL. It creates the tables in dependency order with every key, `CHECK` constraint, and reporting index described above, and closes with two concrete implementations for the subtype-exclusivity gap.

---

## Note on data

This is an **academic database design**. The schema defines fields such as SSN and EIN because a real lending system requires them, but no production or personal data is included in this repository — the model is structure only, and any data used in the course project was synthetic.

Course project, BTE 423. Shared with credit to the full team above.
