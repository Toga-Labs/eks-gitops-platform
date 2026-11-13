
import os

import boto3
import psycopg
from psycopg.rows import dict_row


def get_db_connection():
    host = os.environ["DB_HOST"]
    port = int(os.getenv("DB_PORT", "5432"))
    database = os.environ["DB_NAME"]
    username = os.environ["DB_USER"]
    region = os.environ["AWS_REGION"]

    rds = boto3.client("rds", region_name=region)

    token = rds.generate_db_auth_token(
        DBHostname=host,
        Port=port,
        DBUsername=username,
        Region=region,
    )

    return psycopg.connect(
        host=host,
        port=port,
        dbname=database,
        user=username,
        password=token,
        sslmode="require",
        connect_timeout=10,
        row_factory=dict_row,
    )
