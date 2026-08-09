# PrimeKey Consulting — Data Dictionary

Loan Operations Database. Column-level specification for all tables.

Generated from the team's `PrimeKey_Data_Dictionary.docx`.

## Customers

*Description: Core customer information (supertype for Personal and Business customers)*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| CustomerID | CHAR | 12 | NO | PK | - | Unique customer identifier | Primary Key |
| CustomerType | VARCHAR | 8 | NO | - | - | Type of customer | CHECK: 'Personal' or 'Business' |
| PhoneNumber | CHAR | 12 | NO | - | - | Customer contact phone number | - |
| Email | VARCHAR | 40 | NO | - | - | Customer email address | - |
| Street_Address | VARCHAR | 40 | NO | - | - | Street address | - |
| City | VARCHAR | 20 | NO | - | - | City name | - |
| State | CHAR | 2 | NO | - | - | State abbreviation | - |
| Zip | VARCHAR | 10 | NO | - | - | Postal/ZIP code | - |
| Country | VARCHAR | 30 | NO | - | 'USA' | Country name | Default: 'USA' |
| RiskCategory | VARCHAR | 15 | YES | - | NULL | Customer risk classification | - |
| Created_Date | DATETIME | - | YES | - | CURRENT | Record creation timestamp | Auto-populated |
| Modified_Date | DATETIME | - | YES | - | CURRENT | Last modification timestamp | Auto-updated |

## PERSONAL_CUSTOMER

*Description: Personal customer subtype with individual customer details*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| CustomerID | CHAR | 12 | NO | PK,FK | - | Customer identifier | Foreign Key to Customers |
| FirstName | VARCHAR | 25 | NO | - | - | Customer first name | - |
| LastName | VARCHAR | 25 | NO | - | - | Customer last name | - |
| DOB | DATE | - | NO | - | - | Date of birth | - |
| SSN | CHAR | 9 | NO | UNIQUE | - | Social Security Number | UNIQUE constraint |

## BUSINESS_CUSTOMER

*Description: Business customer subtype with company details*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| CustomerID | CHAR | 12 | NO | PK,FK | - | Customer identifier | Foreign Key to Customers |
| BusinessName | VARCHAR | 60 | NO | - | - | Legal business name | - |
| EIN | CHAR | 9 | NO | UNIQUE | - | Employer Identification Number | UNIQUE constraint |
| ContactPersonName | VARCHAR | 60 | NO | - | - | Primary contact person | - |
| BusinessType | VARCHAR | 30 | NO | - | - | Type of business | - |

## Accounts

*Description: Customer bank accounts*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| AccountID | CHAR | 6 | NO | PK | - | Unique account identifier | Primary Key |
| CustomerID | CHAR | 12 | NO | FK | - | Owner of the account | Foreign Key to Customers |
| Account_Type | VARCHAR | 20 | NO | - | - | Type of account | - |
| Open_Date | DATE | - | NO | - | - | Account opening date | - |
| Balance | DECIMAL | 12,2 | NO | - | 0.00 | Current account balance | CHECK: Balance >= 0 |
| Account_Status | VARCHAR | 15 | NO | - | 'Active' | Account status | CHECK: 'Active' or 'Closed' |
| Close_Date | DATE | - | YES | - | NULL | Account closure date | - |

## Loan_Applications

*Description: Customer loan applications and approval status*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| ApplicationID | CHAR | 8 | NO | PK | - | Unique application identifier | Primary Key |
| CustomerID | CHAR | 12 | NO | FK | - | Applicant customer | Foreign Key to Customers |
| Application_Date | DATE | - | NO | - | - | Date application submitted | - |
| Loan_Type | VARCHAR | 25 | NO | - | - | Type of loan requested | - |
| Requested_Amount | DECIMAL | 12,2 | NO | - | - | Amount of loan requested | CHECK: > 0 |
| Application_Status | VARCHAR | 15 | NO | - | 'Pending' | Status of application | CHECK: Pending/Approved/Rejected |
| Decision_Date | DATE | - | YES | - | NULL | Date decision was made | - |

## Interest_Rate

*Description: Interest rate schedules by loan type and effective date*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| RateID | CHAR | 5 | NO | PK | - | Unique rate identifier | Primary Key |
| Loan_Type | VARCHAR | 25 | NO | UNIQUE | - | Type of loan | UNIQUE with Effective_Date |
| Prime_Rate | DECIMAL | 5,2 | NO | - | - | Prime rate percentage | CHECK: Prime_Rate >= 0 |
| Margin_Rate | DECIMAL | 5,2 | NO | - | - | Margin rate percentage | CHECK: Margin_Rate >= 0 |
| Effective_Date | DATE | - | NO | UNIQUE | - | Date rate becomes effective | UNIQUE with Loan_Type |

## Loans

*Description: Active and historical loan records*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| LoanID | CHAR | 10 | NO | PK | - | Unique loan identifier | Primary Key |
| CustomerID | CHAR | 12 | NO | FK | - | Loan holder | Foreign Key to Customers |
| ApplicationID | CHAR | 8 | NO | FK,UQ | - | Associated application | FK to Loan_Applications, UNIQUE |
| RateID | CHAR | 5 | NO | FK | - | Applicable interest rate | Foreign Key to Interest_Rate |
| Loan_Type | VARCHAR | 25 | NO | - | - | Type of loan | - |
| Principal_Amount | DECIMAL | 12,2 | NO | - | - | Original loan amount | CHECK: > 0 |
| Effective_Date | DATE | - | NO | - | - | Loan start date | - |
| Maturity_Date | DATE | - | NO | - | - | Loan end/due date | CHECK: >= Effective_Date |
| Payment_Frequency | VARCHAR | 15 | NO | - | - | Payment schedule | CHECK: Weekly/Biweekly/etc |
| Loan_Status | VARCHAR | 15 | NO | - | 'Active' | Current loan status | CHECK: Active/Closed/Defaulted |

## Payments

*Description: Payment transactions against loans*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| PaymentID | CHAR | 10 | NO | PK | - | Unique payment identifier | Primary Key |
| LoanID | CHAR | 10 | NO | FK | - | Loan being paid | Foreign Key to Loans |
| Payment_Date | DATE | - | NO | - | - | Date payment was made | - |
| Payment_Amount | DECIMAL | 12,2 | NO | - | - | Amount of payment | CHECK: Payment_Amount > 0 |
| Payment_Method | VARCHAR | 20 | NO | - | - | Method of payment | - |

## Collateral

*Description: Assets pledged as security for loans*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| CollateralID | CHAR | 9 | NO | PK | - | Unique collateral identifier | Primary Key |
| LoanID | CHAR | 10 | NO | FK | - | Associated loan | Foreign Key to Loans |
| Collateral_Type | VARCHAR | 25 | NO | - | - | Type of collateral | - |
| Estimated_Value | DECIMAL | 12,2 | NO | - | - | Appraised value | CHECK: Estimated_Value > 0 |
| Collateral_Status | VARCHAR | 15 | NO | - | 'Active' | Status of collateral | CHECK: Active/Released/Seized |

## Collection_Outreach

*Description: Collection activities and customer contact attempts*

| Column Name | Data Type | Length | Null | Key | Default | Description | Constraints |
|---|---|---|---|---|---|---|---|
| OutreachID | CHAR | 9 | NO | PK | - | Unique outreach identifier | Primary Key |
| LoanID | CHAR | 10 | NO | FK | - | Loan requiring outreach | Foreign Key to Loans |
| Scheduled_Datetime | DATETIME | - | NO | - | - | Scheduled contact time | - |
| Contact_Method | VARCHAR | 20 | NO | - | - | Method of contact | - |
| Outreach_Status | VARCHAR | 15 | NO | - | 'Scheduled' | Status of outreach attempt | CHECK: Scheduled/Completed/etc |
| Outcome_Notes | VARCHAR | 255 | YES | - | NULL | Notes about the outcome | - |

RELATIONSHIP SUMMARY
Entity Relationships
Customers → PERSONAL_CUSTOMER (1:0..1, CASCADE)
Customers → BUSINESS_CUSTOMER (1:0..1, CASCADE)
Customers → Accounts (1:N, RESTRICT)
Customers → Loan_Applications (1:N, RESTRICT)
Customers → Loans (1:N, RESTRICT)
Loan_Applications → Loans (1:1, RESTRICT)
Interest_Rate → Loans (1:N, RESTRICT)
Loans → Payments (1:N, CASCADE)
Loans → Collateral (1:N, CASCADE)
Loans → Collection_Outreach (1:N, CASCADE)
BUSINESS RULES
Customer Type Enforcement: Each customer must be either Personal OR Business (mutually exclusive subtypes)
Application-to-Loan: One approved application can create exactly one loan (1:1 relationship)
Rate Assignment: Interest rates are specific to loan type and effective date
Balance Constraints: Account balances cannot be negative
Date Validation: Loan maturity dates must be after or equal to effective dates
Payment Frequency: Limited to Weekly, Biweekly, Semi-Monthly, or Monthly