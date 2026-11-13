
import io
import uuid

import psycopg
from psycopg.rows import dict_row
from flask import Flask, jsonify, request, send_file

from db import get_db_connection
from s3 import upload_attachment, download_attachment, get_s3_client
import os


app = Flask(__name__)
app.config["MAX_CONTENT_LENGTH"] = 10 * 1024 * 1024

VALID_SEVERITIES = {"low", "medium", "high", "critical"}
VALID_STATUSES = {"open", "in_progress", "resolved"}


@app.route("/health", methods=["GET"])
def health():
    return jsonify({"status": "healthy"}), 200


@app.route("/ready", methods=["GET"])
def readiness():
    try:
        with get_db_connection() as conn:
            conn.execute("SELECT 1")

        return jsonify({"status": "ready", "database": "connected"}), 200

    except Exception:
        app.logger.exception("Database readiness check failed")
        return jsonify({"status": "not_ready"}), 503


@app.route("/incidents", methods=["POST"])
def create_incident():
    data = request.get_json(silent=True) or {}

    title = data.get("title")
    description = data.get("description", "")
    severity = data.get("severity", "medium")

    if not isinstance(title, str) or not title.strip():
        return jsonify({"error": "A title is required"}), 400

    if len(title) > 150:
        return jsonify({"error": "Title must not exceed 150 characters"}), 400

    if not isinstance(description, str):
        return jsonify({"error": "Description must be a string"}), 400

    if severity not in VALID_SEVERITIES:
        return jsonify({"error": "Invalid severity"}), 400

    incident_id = uuid.uuid4()

    try:
        with get_db_connection() as conn:
            row = conn.execute(
                """
                INSERT INTO incidents (id, title, description, severity)
                VALUES (%s, %s, %s, %s)
                RETURNING *
                """,
                (incident_id, title.strip(), description, severity),
            ).fetchone()

        return jsonify(row), 201

    except Exception:
        app.logger.exception("Failed to create incident")
        return jsonify({"error": "Could not create incident"}), 500


@app.route("/incidents", methods=["GET"])
def list_incidents():
    try:
        with get_db_connection() as conn:
            rows = conn.execute(
                """
                SELECT *
                FROM incidents
                ORDER BY created_at DESC
                """
            ).fetchall()

        return jsonify(rows), 200

    except Exception:
        app.logger.exception("Failed to list incidents")
        return jsonify({"error": "Could not retrieve incidents"}), 500


@app.route("/incidents/<uuid:incident_id>", methods=["GET"])
def get_incident(incident_id):
    try:
        with get_db_connection() as conn:
            row = conn.execute(
                "SELECT * FROM incidents WHERE id = %s",
                (incident_id,),
            ).fetchone()

        if row is None:
            return jsonify({"error": "Incident not found"}), 404

        return jsonify(row), 200

    except Exception:
        app.logger.exception("Failed to retrieve incident")
        return jsonify({"error": "Could not retrieve incident"}), 500


@app.route("/incidents/<uuid:incident_id>/status", methods=["PATCH"])
def update_incident_status(incident_id):
    data = request.get_json(silent=True) or {}
    status = data.get("status")

    if status not in VALID_STATUSES:
        return jsonify({"error": "Invalid incident status"}), 400

    try:
        with get_db_connection() as conn:
            row = conn.execute(
                """
                UPDATE incidents
                SET status = %s, updated_at = NOW()
                WHERE id = %s
                RETURNING *
                """,
                (status, incident_id),
            ).fetchone()

        if row is None:
            return jsonify({"error": "Incident not found"}), 404

        return jsonify(row), 200

    except Exception:
        app.logger.exception("Failed to update incident")
        return jsonify({"error": "Could not update incident"}), 500


@app.route("/incidents/<uuid:incident_id>/attachments", methods=["POST"])
def create_attachment(incident_id):
    uploaded_file = request.files.get("file")

    if uploaded_file is None or not uploaded_file.filename:
        return jsonify({"error": "A file is required"}), 400

    attachment_id = uuid.uuid4()
    object_key = None

    try:
        with get_db_connection() as conn:
            incident = conn.execute(
                "SELECT id FROM incidents WHERE id = %s",
                (incident_id,),
            ).fetchone()

        if incident is None:
            return jsonify({"error": "Incident not found"}), 404

        object_key = upload_attachment(uploaded_file, incident_id)

        with get_db_connection() as conn:
            row = conn.execute(
                """
                INSERT INTO incident_attachments
                    (id, incident_id, filename, s3_key)
                VALUES (%s, %s, %s, %s)
                RETURNING id, incident_id, filename, uploaded_at
                """,
                (
                    attachment_id,
                    incident_id,
                    uploaded_file.filename,
                    object_key,
                ),
            ).fetchone()

        return jsonify(row), 201

    except Exception:
        app.logger.exception("Failed to upload attachment")

        if object_key:
            try:
                get_s3_client().delete_object(
                    Bucket=os.environ["S3_BUCKET"],
                    Key=object_key,
                )
            except Exception:
                app.logger.exception("Failed to clean up uploaded S3 object")

        return jsonify({"error": "Could not upload attachment"}), 500


@app.route(
    "/incidents/<uuid:incident_id>/attachments/<uuid:attachment_id>",
    methods=["GET"],
)
def get_attachment(incident_id, attachment_id):
    try:
        with get_db_connection() as conn:
            attachment = conn.execute(
                """
                SELECT filename, s3_key
                FROM incident_attachments
                WHERE id = %s AND incident_id = %s
                """,
                (attachment_id, incident_id),
            ).fetchone()

        if attachment is None:
            return jsonify({"error": "Attachment not found"}), 404

        result = download_attachment(attachment["s3_key"])

        return send_file(
            io.BytesIO(result["Body"].read()),
            mimetype=result.get("ContentType") or "application/octet-stream",
            as_attachment=True,
            download_name=attachment["filename"],
        )

    except Exception:
        app.logger.exception("Failed to download attachment")
        return jsonify({"error": "Could not download attachment"}), 500


@app.errorhandler(413)
def file_too_large(error):
    return jsonify({"error": "File exceeds the 10 MB upload limit"}), 413


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
