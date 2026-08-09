-- =====================================================================
-- PrimeKey Consulting — Loan Operations Database
-- Physical schema (MySQL 8.x dialect)
--
-- Personal and small-business lending: application → approval → loan →
-- repayment → collateral → collection outreach.
--
-- Written from the team's data dictionary. Table creation order respects
-- foreign key dependencies.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS primekey_loans;
USE primekey_loans;

-- ---------------------------------------------------------------------
-- Customers (supertype)
-- ---------------------------------------------------------------------
CREATE TABLE Customers (
    CustomerID      CHAR(12)     NOT NULL,
    CustomerType    VARCHAR(8)   NOT NULL,
    PhoneNumber     CHAR(12)     NOT NULL,
    Email           VARCHAR(40)  NOT NULL,
    Street_Address  VARCHAR(40)  NOT NULL,
    City            VARCHAR(20)  NOT NULL,
    State           CHAR(2)      NOT NULL,
    Zip             VARCHAR(10)  NOT NULL,
    Country         VARCHAR(30)  NOT NULL DEFAULT 'USA',
    RiskCategory    VARCHAR(15)      NULL DEFAULT NULL,
    Created_Date    DATETIME         NULL DEFAULT CURRENT_TIMESTAMP,
    Modified_Date   DATETIME         NULL DEFAULT CURRENT_TIMESTAMP
                                     ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT pk_customers      PRIMARY KEY (CustomerID),
    CONSTRAINT ck_customer_type  CHECK (CustomerType IN ('Personal','Business'))
);

-- ---------------------------------------------------------------------
-- Personal / Business subtypes
-- Exclusivity (a customer in exactly one subtype) is NOT fully enforced
-- here -- see the trigger note at the bottom of this file.
-- ---------------------------------------------------------------------
CREATE TABLE PERSONAL_CUSTOMER (
    CustomerID  CHAR(12)    NOT NULL,
    FirstName   VARCHAR(25) NOT NULL,
    LastName    VARCHAR(25) NOT NULL,
    DOB         DATE        NOT NULL,
    SSN         CHAR(9)     NOT NULL,
    CONSTRAINT pk_personal   PRIMARY KEY (CustomerID),
    CONSTRAINT uq_personal_ssn UNIQUE (SSN),
    CONSTRAINT fk_personal_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE BUSINESS_CUSTOMER (
    CustomerID        CHAR(12)    NOT NULL,
    BusinessName      VARCHAR(60) NOT NULL,
    EIN               CHAR(9)     NOT NULL,
    ContactPersonName VARCHAR(60) NOT NULL,
    BusinessType      VARCHAR(30) NOT NULL,
    CONSTRAINT pk_business   PRIMARY KEY (CustomerID),
    CONSTRAINT uq_business_ein UNIQUE (EIN),
    CONSTRAINT fk_business_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- Accounts
-- ---------------------------------------------------------------------
CREATE TABLE Accounts (
    AccountID      CHAR(6)       NOT NULL,
    CustomerID     CHAR(12)      NOT NULL,
    Account_Type   VARCHAR(20)   NOT NULL,
    Open_Date      DATE          NOT NULL,
    Balance        DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    Account_Status VARCHAR(15)   NOT NULL DEFAULT 'Active',
    Close_Date     DATE              NULL DEFAULT NULL,
    CONSTRAINT pk_accounts     PRIMARY KEY (AccountID),
    CONSTRAINT fk_accounts_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_balance_nonneg CHECK (Balance >= 0),
    CONSTRAINT ck_account_status CHECK (Account_Status IN ('Active','Closed'))
);

-- ---------------------------------------------------------------------
-- Loan applications
-- ---------------------------------------------------------------------
CREATE TABLE Loan_Applications (
    ApplicationID      CHAR(8)       NOT NULL,
    CustomerID         CHAR(12)      NOT NULL,
    Application_Date   DATE          NOT NULL,
    Loan_Type          VARCHAR(25)   NOT NULL,
    Requested_Amount   DECIMAL(12,2) NOT NULL,
    Application_Status VARCHAR(15)   NOT NULL DEFAULT 'Pending',
    Decision_Date      DATE              NULL DEFAULT NULL,
    CONSTRAINT pk_applications PRIMARY KEY (ApplicationID),
    CONSTRAINT fk_app_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_requested_amount CHECK (Requested_Amount > 0),
    CONSTRAINT ck_app_status
        CHECK (Application_Status IN ('Pending','Approved','Rejected'))
);

-- ---------------------------------------------------------------------
-- Interest rates -- versioned by (Loan_Type, Effective_Date) so historical
-- loans keep the rate that applied when they were written.
-- ---------------------------------------------------------------------
CREATE TABLE Interest_Rate (
    RateID         CHAR(5)      NOT NULL,
    Loan_Type      VARCHAR(25)  NOT NULL,
    Prime_Rate     DECIMAL(5,2) NOT NULL,
    Margin_Rate    DECIMAL(5,2) NOT NULL,
    Effective_Date DATE         NOT NULL,
    CONSTRAINT pk_interest_rate PRIMARY KEY (RateID),
    CONSTRAINT uq_rate_type_date UNIQUE (Loan_Type, Effective_Date),
    CONSTRAINT ck_prime_nonneg  CHECK (Prime_Rate  >= 0),
    CONSTRAINT ck_margin_nonneg CHECK (Margin_Rate >= 0)
);

-- ---------------------------------------------------------------------
-- Loans -- one approved application produces exactly one loan, enforced
-- by the UNIQUE constraint on ApplicationID.
-- ---------------------------------------------------------------------
CREATE TABLE Loans (
    LoanID            CHAR(10)      NOT NULL,
    CustomerID        CHAR(12)      NOT NULL,
    ApplicationID     CHAR(8)       NOT NULL,
    RateID            CHAR(5)       NOT NULL,
    Loan_Type         VARCHAR(25)   NOT NULL,
    Principal_Amount  DECIMAL(12,2) NOT NULL,
    Effective_Date    DATE          NOT NULL,
    Maturity_Date     DATE          NOT NULL,
    Payment_Frequency VARCHAR(15)   NOT NULL,
    Loan_Status       VARCHAR(15)   NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_loans PRIMARY KEY (LoanID),
    CONSTRAINT uq_loan_application UNIQUE (ApplicationID),
    CONSTRAINT fk_loans_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_loans_application FOREIGN KEY (ApplicationID)
        REFERENCES Loan_Applications (ApplicationID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_loans_rate FOREIGN KEY (RateID)
        REFERENCES Interest_Rate (RateID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_principal_positive CHECK (Principal_Amount > 0),
    CONSTRAINT ck_maturity_after_effective
        CHECK (Maturity_Date >= Effective_Date),
    CONSTRAINT ck_payment_frequency
        CHECK (Payment_Frequency IN
               ('Weekly','Biweekly','Semi-Monthly','Monthly')),
    CONSTRAINT ck_loan_status
        CHECK (Loan_Status IN ('Active','Closed','Defaulted'))
);

-- ---------------------------------------------------------------------
-- Payments
-- ---------------------------------------------------------------------
CREATE TABLE Payments (
    PaymentID      CHAR(10)      NOT NULL,
    LoanID         CHAR(10)      NOT NULL,
    Payment_Date   DATE          NOT NULL,
    Payment_Amount DECIMAL(12,2) NOT NULL,
    Payment_Method VARCHAR(20)   NOT NULL,
    CONSTRAINT pk_payments PRIMARY KEY (PaymentID),
    CONSTRAINT fk_payments_loan FOREIGN KEY (LoanID)
        REFERENCES Loans (LoanID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT ck_payment_positive CHECK (Payment_Amount > 0)
);

-- ---------------------------------------------------------------------
-- Collateral
-- ---------------------------------------------------------------------
CREATE TABLE Collateral (
    CollateralID      CHAR(9)       NOT NULL,
    LoanID            CHAR(10)      NOT NULL,
    Collateral_Type   VARCHAR(25)   NOT NULL,
    Estimated_Value   DECIMAL(12,2) NOT NULL,
    Collateral_Status VARCHAR(15)   NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_collateral PRIMARY KEY (CollateralID),
    CONSTRAINT fk_collateral_loan FOREIGN KEY (LoanID)
        REFERENCES Loans (LoanID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT ck_collateral_value CHECK (Estimated_Value > 0),
    CONSTRAINT ck_collateral_status
        CHECK (Collateral_Status IN ('Active','Released','Seized'))
);

-- ---------------------------------------------------------------------
-- Collection outreach
-- ---------------------------------------------------------------------
CREATE TABLE Collection_Outreach (
    OutreachID         CHAR(9)      NOT NULL,
    LoanID             CHAR(10)     NOT NULL,
    Scheduled_Datetime DATETIME     NOT NULL,
    Contact_Method     VARCHAR(20)  NOT NULL,
    Outreach_Status    VARCHAR(15)  NOT NULL DEFAULT 'Scheduled',
    Outcome_Notes      VARCHAR(255)     NULL DEFAULT NULL,
    CONSTRAINT pk_outreach PRIMARY KEY (OutreachID),
    CONSTRAINT fk_outreach_loan FOREIGN KEY (LoanID)
        REFERENCES Loans (LoanID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT ck_outreach_status
        CHECK (Outreach_Status IN ('Scheduled','Completed','Failed','Cancelled'))
);

-- ---------------------------------------------------------------------
-- Indexes on foreign keys used by the reporting queries.
-- MySQL auto-indexes FK columns, but these are stated explicitly for
-- portability to engines that do not.
-- ---------------------------------------------------------------------
CREATE INDEX ix_accounts_customer  ON Accounts            (CustomerID);
CREATE INDEX ix_app_customer       ON Loan_Applications   (CustomerID);
CREATE INDEX ix_loans_customer     ON Loans               (CustomerID);
CREATE INDEX ix_loans_rate         ON Loans               (RateID);
CREATE INDEX ix_payments_loan      ON Payments            (LoanID);
CREATE INDEX ix_collateral_loan    ON Collateral          (LoanID);
CREATE INDEX ix_outreach_loan      ON Collection_Outreach (LoanID);
CREATE INDEX ix_app_status_type    ON Loan_Applications   (Application_Status, Loan_Type);
CREATE INDEX ix_customers_city     ON Customers           (City);

-- =====================================================================
-- KNOWN GAP: subtype exclusivity
--
-- The schema above does not prevent the same CustomerID appearing in both
-- PERSONAL_CUSTOMER and BUSINESS_CUSTOMER. Standard SQL has no native
-- disjoint-subtype constraint. Two ways to close it:
--
--   1. Triggers -- BEFORE INSERT on each subtype, reject the row if the
--      CustomerID already exists in the sibling table.
--
--   2. Discriminator + composite FK -- carry CustomerType into each
--      subtype table as a generated column fixed to its own value, and
--      make the foreign key composite on (CustomerID, CustomerType).
--      This pushes enforcement into the FK itself, no trigger required.
--
-- Option 2 below, shown for PERSONAL_CUSTOMER:
--
--   ALTER TABLE Customers ADD UNIQUE (CustomerID, CustomerType);
--   ALTER TABLE PERSONAL_CUSTOMER
--     ADD COLUMN CustomerType VARCHAR(8)
--       GENERATED ALWAYS AS ('Personal') STORED,
--     ADD CONSTRAINT fk_personal_type
--       FOREIGN KEY (CustomerID, CustomerType)
--       REFERENCES Customers (CustomerID, CustomerType);
--
-- The team documented this as an open gap rather than claiming it solved.
-- =====================================================================
