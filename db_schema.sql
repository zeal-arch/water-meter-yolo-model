CREATE DATABASE meter_reader;
CREATE USER meter_user WITH ENCRYPTED PASSWORD 'yourpass';
ALTER DATABASE meter_reader OWNER TO meter_user;
GRANT ALL PRIVILEGES ON DATABASE meter_reader TO meter_user;

CREATE TABLE meter_reading_data (
    request_id VARCHAR PRIMARY KEY,
    image_url VARCHAR NOT NULL,
    image_id VARCHAR,
    metadata JSON,
    request_timestamp TIMESTAMP,
    meter_reading_status VARCHAR,
    meter_reading VARCHAR,
    correlation_id VARCHAR,
    response_timestamp TIMESTAMP,
    extracted_reading_accurate BOOL,
    actual_reading VARCHAR,
    feedback_timestamp TIMESTAMP
);

CREATE INDEX idx_metadata_correlation_id ON meter_reading_data(correlation_id);

ALTER TABLE meter_reading_data
ADD COLUMN quality_status VARCHAR,
ADD COLUMN quality_confidence FLOAT,
ADD COLUMN last_digit_color VARCHAR,
ADD COLUMN color_confidence FLOAT,
ADD COLUMN processing_time FLOAT; 