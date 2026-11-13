
-- Incident management database schema

-- Main incidents table
CREATE TABLE incidents (
    id UUID PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    description TEXT,
    severity VARCHAR(20) NOT NULL
        CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    status VARCHAR(20) NOT NULL DEFAULT 'open'
        CHECK (status IN ('open', 'in_progress', 'resolved')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes for incident queries
CREATE INDEX idx_incidents_status
    ON incidents(status);

CREATE INDEX idx_incidents_created_at
    ON incidents(created_at);

-- Incident attachments metadata
CREATE TABLE incident_attachments (
    id UUID PRIMARY KEY,
    incident_id UUID NOT NULL
        REFERENCES incidents(id) ON DELETE CASCADE,
    filename VARCHAR(255) NOT NULL,
    s3_key VARCHAR(1024) NOT NULL UNIQUE,
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Index for retrieving attachments by incident
CREATE INDEX idx_attachments_incident_id
    ON incident_attachments(incident_id);