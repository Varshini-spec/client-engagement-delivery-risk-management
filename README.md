# Client Engagement Delivery & Risk Management

## Project Overview
This project demonstrates a simple Python-based ETL pipeline that processes client engagement data from CSV files and loads it into a PostgreSQL database.

The project focuses on data validation, duplicate handling, data quality, and analysing client engagement performance.

## Technologies Used
- Python
- PostgreSQL
- SQL
- Psycopg
- CSV

## Project Workflow

1. Read engagement records from a CSV file using Python.
2. Validate records based on budget, progress percentage, and date conditions.
3. Load valid records into a staging table.
4. Insert new records into the main Engagements table.
5. Check for existing engagement IDs using SQL `WHERE NOT EXISTS` and skip duplicate records.
6. Store invalid records in a rejected-records table with rejection reasons.

## Database Tables

- **Clients:** Stores client information.
- **Engagements:** Stores the main engagement records.
- **staging_engagements:** Temporarily stores incoming records.
- **etl_rejected_records:** Stores invalid records and their rejection reasons.

## Data Validation Rules

- Actual spend should not exceed allocated budget.
- Progress percentage should be between 0 and 100.
- Start date should not be later than due date.
- Invalid date or numeric values are rejected.

## Project Files

- `etl_pipeline.py` – Python ETL pipeline.
- `new_engagements.csv` – Sample engagement data.

## How to Run

### Prerequisites
- Python installed
- PostgreSQL installed
- Required database and tables created

### Install the required Python package

```bash
python -m pip install "psycopg[binary]"
```

### Run the ETL pipeline

```bash
python etl_pipeline.py
```

Enter your PostgreSQL password when prompted.

## Key Features

- Working with CSV files using Python.
- Connecting Python applications to PostgreSQL.
- Implementing data validation.
- Handling duplicate and rejected records.
- Using SQL for database operations and data analysis.

## Sample ETL Output

The pipeline was tested with 7 records:

- Total records processed: 7
- Valid records: 6
- Rejected records: 1
- Rejection reason: Actual spend exceeded allocated budget.

  ## Future Improvements

- Add logging to track ETL pipeline execution.
- Schedule automated pipeline execution.
- Add unit tests to improve data validation and reliability.



## Database Schema

### 1. Main Database Tables

```mermaid
erDiagram
    Clients ||--o{ Engagements : has

    Clients {
        int client_id PK
        varchar client_account
    }

    Engagements {
        varchar engagement_id PK
        varchar client_account
        varchar workstream
        varchar owner
        date start_date
        date due_date
        numeric allocated_budget
        numeric actual_spend
        numeric progress_percentage
        varchar status
        int client_id FK
    }
```

### 2. ETL Support Tables

```mermaid
erDiagram
    staging_engagements {
        varchar engagement_id
        varchar client_account
        varchar workstream
        varchar owner
        text start_date
        text due_date
        text allocated_budget
        text actual_spend
        text progress_percentage
        varchar status
    }

    etl_rejected_records {
        varchar engagement_id
        varchar client_account
        varchar workstream
        varchar owner
        text start_date
        text due_date
        text allocated_budget
        text actual_spend
        text progress_percentage
        varchar status
        text rejection_reason
        timestamp rejected_at
    }
```



