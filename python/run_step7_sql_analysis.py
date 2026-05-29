"""
Step 7 SQL Analysis Runner
Marketing Campaign ROI and Customer Journey Funnel Analysis

Run from any folder inside the project:
python python/run_step7_sql_analysis.py

This runner is intentionally robust:
- Finds the project root automatically.
- Normalizes CSV column names.
- Supports user_id or customer_id.
- Supports spend files with only campaign_id and spend.
- Does not require spend_date.
- Exports every SQL result to outputs/.
"""

from pathlib import Path
import re
import sys

import duckdb
import pandas as pd


def find_project_root() -> Path:
    current = Path.cwd()
    for folder in [current] + list(current.parents):
        if (folder / "data").exists() and (folder / "sql").exists():
            return folder
    raise FileNotFoundError("Could not find project root. Make sure data/ and sql/ exist.")


def clean_columns(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df.columns = (
        df.columns.astype(str)
        .str.strip()
        .str.lower()
        .str.replace(r"[^a-z0-9]+", "_", regex=True)
        .str.strip("_")
    )
    return df


def pick_column(df: pd.DataFrame, candidates, default=None):
    for col in candidates:
        if col in df.columns:
            return col
    return default


def ensure_column(df: pd.DataFrame, col_name: str, default_value=None) -> pd.DataFrame:
    if col_name not in df.columns:
        if isinstance(default_value, range):
            df[col_name] = list(default_value)
        else:
            df[col_name] = default_value
    return df


def normalize_campaigns(df: pd.DataFrame) -> pd.DataFrame:
    df = clean_columns(df)

    campaign_id = pick_column(df, ["campaign_id", "campaignid", "id"])
    if campaign_id and campaign_id != "campaign_id":
        df = df.rename(columns={campaign_id: "campaign_id"})

    mappings = {
        "campaign_name": ["campaign_name", "campaign", "name"],
        "channel": ["channel", "marketing_channel", "source"],
        "target_segment": ["target_segment", "segment", "audience", "customer_segment"],
        "start_date": ["start_date", "campaign_start_date", "start"],
        "end_date": ["end_date", "campaign_end_date", "end"],
    }

    for final_col, candidates in mappings.items():
        source_col = pick_column(df, candidates)
        if source_col and source_col != final_col:
            df = df.rename(columns={source_col: final_col})

    df = ensure_column(df, "campaign_id", None)
    df = ensure_column(df, "campaign_name", None)
    df = ensure_column(df, "channel", "Unknown")
    df = ensure_column(df, "target_segment", "Unknown")
    df = ensure_column(df, "start_date", pd.NaT)
    df = ensure_column(df, "end_date", pd.NaT)

    df["campaign_id"] = df["campaign_id"].astype(str)
    df["campaign_name"] = df["campaign_name"].fillna(df["campaign_id"]).astype(str)
    df["channel"] = df["channel"].fillna("Unknown").astype(str)
    df["target_segment"] = df["target_segment"].fillna("Unknown").astype(str)
    df["start_date"] = pd.to_datetime(df["start_date"], errors="coerce")
    df["end_date"] = pd.to_datetime(df["end_date"], errors="coerce")

    return df[["campaign_id", "campaign_name", "channel", "target_segment", "start_date", "end_date"]].drop_duplicates()


def normalize_events(df: pd.DataFrame) -> pd.DataFrame:
    df = clean_columns(df)

    rename_map = {}

    user_col = pick_column(df, ["customer_id", "user_id", "userid", "user", "client_id"])
    if user_col:
        rename_map[user_col] = "customer_id"

    campaign_col = pick_column(df, ["campaign_id", "campaignid", "campaign"])
    if campaign_col:
        rename_map[campaign_col] = "campaign_id"

    event_time_col = pick_column(df, ["event_time", "event_timestamp", "timestamp", "time", "date", "event_date"])
    if event_time_col:
        rename_map[event_time_col] = "event_time"

    event_type_col = pick_column(df, ["event_type", "event_name", "event", "action", "activity"])
    if event_type_col:
        rename_map[event_type_col] = "event_type"

    session_col = pick_column(df, ["session_id", "sessionid", "session"])
    if session_col:
        rename_map[session_col] = "session_id"

    event_id_col = pick_column(df, ["event_id", "eventid", "id"])
    if event_id_col:
        rename_map[event_id_col] = "event_id"

    product_col = pick_column(df, ["product_category", "category", "product_cat"])
    if product_col:
        rename_map[product_col] = "product_category"

    df = df.rename(columns=rename_map)

    df = ensure_column(df, "event_id", range(1, len(df) + 1))
    df = ensure_column(df, "session_id", None)
    df = ensure_column(df, "customer_id", None)
    df = ensure_column(df, "campaign_id", None)
    df = ensure_column(df, "event_time", pd.NaT)
    df = ensure_column(df, "event_type", "event")
    df = ensure_column(df, "product_category", "Unknown")

    df["event_time"] = pd.to_datetime(df["event_time"], errors="coerce")
    df["event_date"] = df["event_time"].dt.date
    df["event_type"] = df["event_type"].fillna("event").astype(str).str.lower().str.strip()
    df["customer_id"] = df["customer_id"].astype(str)
    df["campaign_id"] = df["campaign_id"].astype(str)
    df["session_id"] = df["session_id"].astype(str)
    df["event_id"] = df["event_id"].astype(str)
    df["product_category"] = df["product_category"].fillna("Unknown").astype(str)

    return df[["event_id", "session_id", "customer_id", "campaign_id", "event_time", "event_date", "event_type", "product_category"]]


def normalize_orders(df: pd.DataFrame) -> pd.DataFrame:
    df = clean_columns(df)

    rename_map = {}

    order_id_col = pick_column(df, ["order_id", "orderid", "id", "transaction_id", "transactionid"])
    if order_id_col:
        rename_map[order_id_col] = "order_id"

    user_col = pick_column(df, ["customer_id", "user_id", "userid", "user", "client_id"])
    if user_col:
        rename_map[user_col] = "customer_id"

    campaign_col = pick_column(df, ["campaign_id", "campaignid", "campaign"])
    if campaign_col:
        rename_map[campaign_col] = "campaign_id"

    order_time_col = pick_column(df, ["order_time", "order_timestamp", "purchase_time", "timestamp", "time", "date", "order_date"])
    if order_time_col:
        rename_map[order_time_col] = "order_time"

    revenue_col = pick_column(df, ["revenue", "order_value", "amount", "sales", "total", "price", "purchase_value"])
    if revenue_col:
        rename_map[revenue_col] = "revenue"

    product_col = pick_column(df, ["product_category", "category", "product_cat"])
    if product_col:
        rename_map[product_col] = "product_category"

    df = df.rename(columns=rename_map)

    df = ensure_column(df, "order_id", range(1, len(df) + 1))
    df = ensure_column(df, "customer_id", None)
    df = ensure_column(df, "campaign_id", None)
    df = ensure_column(df, "order_time", pd.NaT)
    df = ensure_column(df, "revenue", 0)
    df = ensure_column(df, "product_category", "Unknown")

    df["order_time"] = pd.to_datetime(df["order_time"], errors="coerce")
    df["order_date"] = df["order_time"].dt.date
    df["revenue"] = pd.to_numeric(df["revenue"], errors="coerce").fillna(0)
    df["customer_id"] = df["customer_id"].astype(str)
    df["campaign_id"] = df["campaign_id"].astype(str)
    df["order_id"] = df["order_id"].astype(str)
    df["product_category"] = df["product_category"].fillna("Unknown").astype(str)

    return df[["order_id", "customer_id", "campaign_id", "order_time", "order_date", "revenue", "product_category"]]


def normalize_spend(df: pd.DataFrame) -> pd.DataFrame:
    df = clean_columns(df)

    campaign_col = pick_column(df, ["campaign_id", "campaignid", "campaign"])
    if campaign_col and campaign_col != "campaign_id":
        df = df.rename(columns={campaign_col: "campaign_id"})

    spend_col = pick_column(df, ["spend", "cost", "amount", "budget", "daily_spend", "campaign_spend"])
    if spend_col and spend_col != "spend":
        df = df.rename(columns={spend_col: "spend"})

    df = ensure_column(df, "campaign_id", None)
    df = ensure_column(df, "spend", 0)

    df["campaign_id"] = df["campaign_id"].astype(str)
    df["spend"] = pd.to_numeric(df["spend"], errors="coerce").fillna(0)

    return df[["campaign_id", "spend"]]


def load_csv(data_dir: Path, filename: str) -> pd.DataFrame:
    path = data_dir / filename
    if not path.exists():
        raise FileNotFoundError(f"Missing required file: {path}")
    return pd.read_csv(path)


def parse_sql_outputs(sql_text: str):
    pattern = r"--\s*OUTPUT:\s*([A-Za-z0-9_\-]+\.csv)\s*\n"
    parts = re.split(pattern, sql_text)

    outputs = []
    for i in range(1, len(parts), 2):
        filename = parts[i].strip()
        query = parts[i + 1].strip()
        query = query.rstrip(";").strip()
        if filename and query:
            outputs.append((filename, query))
    return outputs


def main():
    root = find_project_root()
    data_dir = root / "data"
    sql_dir = root / "sql"
    outputs_dir = root / "outputs"
    outputs_dir.mkdir(exist_ok=True)

    sql_file = sql_dir / "07_sql_analysis_duckdb.sql"
    if not sql_file.exists():
        raise FileNotFoundError(f"SQL file not found: {sql_file}")

    print(f"Project root: {root}")
    print(f"Running SQL file: {sql_file}")
    print(f"Output folder: {outputs_dir}")

    campaigns = normalize_campaigns(load_csv(data_dir, "campaigns.csv"))
    spend = normalize_spend(load_csv(data_dir, "daily_campaign_spend.csv"))
    events = normalize_events(load_csv(data_dir, "events.csv"))
    orders = normalize_orders(load_csv(data_dir, "orders.csv"))

    print("\nNormalized data:")
    print(f"campaigns: {campaigns.shape}")
    print(f"spend:     {spend.shape}")
    print(f"events:    {events.shape}")
    print(f"orders:    {orders.shape}")

    con = duckdb.connect(database=str(sql_dir / "marketing_analysis.duckdb"))

    con.register("campaigns", campaigns)
    con.register("spend", spend)
    con.register("events", events)
    con.register("orders", orders)

    sql_text = sql_file.read_text(encoding="utf-8")
    output_queries = parse_sql_outputs(sql_text)

    if not output_queries:
        raise ValueError("No queries found. Make sure the SQL file uses markers like: -- OUTPUT: filename.csv")

    print("\nExporting SQL outputs:")
    for filename, query in output_queries:
        result = con.execute(query).fetchdf()
        output_path = outputs_dir / filename
        result.to_csv(output_path, index=False)
        print(f"  OK: {filename} | rows: {len(result)}")

    print("\nStep 7 SQL Analysis completed successfully.")
    print(f"Check your files here: {outputs_dir}")


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print("\nERROR:")
        print(exc)
        sys.exit(1)
