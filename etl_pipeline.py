import csv
import psycopg
from datetime import datetime
from getpass import getpass

# Step 1: Read CSV
with open("new_engagements.csv", "r", newline="", encoding="utf-8-sig") as file:
    reader = csv.DictReader(file)
    records = list(reader)

# Step 2: Validate records
valid_records = []
rejected_records = []

for row in records:
    reasons = []

    try:
        start_date = datetime.strptime(row["start_date"], "%d-%m-%Y")
        due_date = datetime.strptime(row["due_date"], "%d-%m-%Y")

        actual_spend = float(row["actual_spend"])
        allocated_budget = float(row["allocated_budget"])
        progress = float(row["progress_percentage"])

        if actual_spend > allocated_budget:
            reasons.append("Actual spend exceeds allocated budget")

        if not 0 <= progress <= 100:
            reasons.append("Progress percentage outside 0-100")

        if start_date > due_date:
            reasons.append("Start date is after due date")

    except (ValueError, TypeError) as error:
        reasons.append(f"Invalid date or numeric value: {error}")

    if reasons:
        rejected_records.append((row, "; ".join(reasons)))
    else:
        valid_records.append(row)



# Step 3: Prepare database loading
staging_inserted = 0
staging_skipped = 0
main_inserted = 0
main_skipped = 0

valid_ids = [row["engagement_id"] for row in valid_records]

try:
    with psycopg.connect(
        host="localhost",
        port=5432,
        dbname="Client_Engagement_DB",
        user="postgres",
        password=getpass("Enter PostgreSQL password: ")
    ) as conn:

        with conn.cursor() as cur:

            # Step 4: Load valid records into staging
            for row in valid_records:

                cur.execute(
                    """
                    SELECT 1
                    FROM staging_engagements
                    WHERE engagement_id = %s
                    """,
                    (row["engagement_id"],)
                )

                if cur.fetchone():
                    staging_skipped += 1

                else:
                    cur.execute(
                        """
                        INSERT INTO staging_engagements (
                            engagement_id, client_account, workstream,
                            owner, start_date, due_date,
                            allocated_budget, actual_spend,
                            progress_percentage, status
                        )
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                        """,
                        (
                            row["engagement_id"],
                            row["client_account"],
                            row["workstream"],
                            row["owner"],
                            row["start_date"],
                            row["due_date"],
                            row["allocated_budget"],
                            row["actual_spend"],
                            row["progress_percentage"],
                            row["status"]
                        )
                    )

                    staging_inserted += 1

            # Step 5: Count records already in main table
            cur.execute(
                """
                SELECT COUNT(*)
                FROM staging_engagements s
                WHERE s.engagement_id = ANY(%s)
                  AND EXISTS (
                      SELECT 1
                      FROM Engagements e
                      WHERE e.engagement_id = s.engagement_id
                  )
                """,
                (valid_ids,)
            )

            main_skipped = cur.fetchone()[0]

            # Step 6: Insert new records into main table
            cur.execute(
                """
                INSERT INTO Engagements (
                    engagement_id, client_account, workstream,
                    owner, start_date, due_date,
                    allocated_budget, actual_spend,
                    progress_percentage, status, client_id
                )
                SELECT
                    s.engagement_id,
                    s.client_account,
                    s.workstream,
                    s.owner,
                    TO_DATE(s.start_date, 'DD-MM-YYYY'),
                    TO_DATE(s.due_date, 'DD-MM-YYYY'),
                    CAST(s.allocated_budget AS NUMERIC),
                    CAST(s.actual_spend AS NUMERIC),
                    CAST(s.progress_percentage AS NUMERIC),
                    s.status,
                    c.client_id
                FROM staging_engagements s
                JOIN Clients c
                    ON s.client_account = c.client_account
                WHERE s.engagement_id = ANY(%s)
                  AND NOT EXISTS (
                      SELECT 1
                      FROM Engagements e
                      WHERE e.engagement_id = s.engagement_id
                  )
                RETURNING engagement_id
                """,
                (valid_ids,)
            )

            main_inserted = len(cur.fetchall())

            # Step 7: Store rejected records
            rejected_inserted = 0
            rejected_skipped = 0

            for row, reason in rejected_records:
                cur.execute(
                    """
                    INSERT INTO etl_rejected_records (
                        engagement_id, client_account, workstream,
                        owner, start_date, due_date,
                        allocated_budget, actual_spend,
                        progress_percentage, status, rejection_reason
                    )
                    SELECT %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s
                    WHERE NOT EXISTS (
                        SELECT 1
                        FROM etl_rejected_records
                        WHERE engagement_id = %s
                          AND rejection_reason = %s
                    )
                    """,
                    (
                        row["engagement_id"],
                        row["client_account"],
                        row["workstream"],
                        row["owner"],
                        row["start_date"],
                        row["due_date"],
                        row["allocated_budget"],
                        row["actual_spend"],
                        row["progress_percentage"],
                        row["status"],
                        reason,
                        row["engagement_id"],
                        reason
                    )
                )

                if cur.rowcount == 1:
                    rejected_inserted += 1
                else:
                    rejected_skipped += 1



    print("\nETL Pipeline Completed Successfully!")
    print("Total records:", len(records))
    print("Valid records:", len(valid_records))
    print("Rejected records:", len(rejected_records))
    print("Inserted into staging:", staging_inserted)
    print("Skipped in staging:", staging_skipped)
    print("Inserted into main table:", main_inserted)
    print("Already present in main table:", main_skipped)
    print("Rejected records inserted:", rejected_inserted)
    print("Duplicate rejected records skipped:", rejected_skipped)

except Exception as error:
    print("ETL Pipeline Failed:", error)