
import os
import uuid

import boto3


def get_s3_client():
    return boto3.client(
        "s3",
        region_name=os.environ["AWS_REGION"],
    )


def upload_attachment(file, incident_id):
    bucket = os.environ["S3_BUCKET"]
    extension = os.path.splitext(file.filename or "")[1]

    object_key = f"incidents/{incident_id}/{uuid.uuid4()}{extension}"

    get_s3_client().upload_fileobj(
        file,
        bucket,
        object_key,
    )

    return object_key


def download_attachment(object_key):
    bucket = os.environ["S3_BUCKET"]

    return get_s3_client().get_object(
        Bucket=bucket,
        Key=object_key,
    )
