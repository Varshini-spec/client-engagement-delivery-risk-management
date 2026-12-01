CREATE TABLE Clients (
    client_id SERIAL PRIMARY KEY,
    client_account VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE Engagements (
    engagement_id VARCHAR(50) PRIMARY KEY,
    client_account VARCHAR(100),
    workstream VARCHAR(100),
    owner VARCHAR(100),
    start_date DATE,
    due_date DATE,
    allocated_budget NUMERIC,
    actual_spend NUMERIC,
    progress_percentage NUMERIC,
    status VARCHAR(50),
    client_id INTEGER,
    CONSTRAINT fk_engagement_client
        FOREIGN KEY (client_id)
        REFERENCES Clients(client_id)
);


CREATE TABLE staging_engagements (
    engagement_id VARCHAR(50),
    client_account VARCHAR(100),
    workstream VARCHAR(100),
    owner VARCHAR(100),
    start_date TEXT,
    due_date TEXT,
    allocated_budget TEXT,
    actual_spend TEXT,
    progress_percentage TEXT,
    status VARCHAR(50)
);

CREATE TABLE etl_rejected_records (
    engagement_id VARCHAR(50),
    client_account VARCHAR(100),
    workstream VARCHAR(100),
    owner VARCHAR(100),
    start_date TEXT,
    due_date TEXT,
    allocated_budget TEXT,
    actual_spend TEXT,
    progress_percentage TEXT,
    status VARCHAR(50),
    rejection_reason TEXT,
    rejected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

