-- PayBridge SQL requests covering domain business logic.
-- Schema based on provided tables: raw_messages, transactions, field_mappings,
-- logs, transaction_details, tags, transaction_tags.

-- =========================
-- CRUD: transactions (domain entity)
-- =========================

-- Create (insert) a transaction
INSERT INTO transactions (
    raw_message_id,
    transaction_ref,
    amount,
    currency,
    status,
    created_at
) VALUES (
             :raw_message_id,
             :transaction_ref,
             :amount,
             :currency,
             :status,
             :created_at
         );

-- Read (get by id)
SELECT
    t.id,
    t.raw_message_id,
    t.transaction_ref,
    t.amount,
    t.currency,
    t.status,
    t.created_at
FROM transactions t
WHERE t.id = :id;

-- Update (amount, currency, status)
UPDATE transactions
SET
    amount = :amount,
    currency = :currency,
    status = :status
WHERE id = :id;

-- Delete
DELETE FROM transactions
WHERE id = :id;

-- =========================
-- Search with dynamic filters, pagination, sorting
-- =========================
-- Filters: date range, status list, raw_message_id, amount range, currency, transaction_ref.
-- Sorting: dynamic column + direction (whitelist in app layer).
SELECT
    t.id,
    t.transaction_ref,
    t.amount,
    t.currency,
    t.status,
    t.created_at,
    t.raw_message_id
FROM transactions t
WHERE
    (:from_date IS NULL OR t.created_at >= :from_date) AND
    (:to_date IS NULL OR t.created_at < :to_date) AND
    (:raw_message_id IS NULL OR t.raw_message_id = :raw_message_id) AND
    (:currency IS NULL OR t.currency = :currency) AND
    (:min_amount IS NULL OR t.amount >= :min_amount) AND
    (:max_amount IS NULL OR t.amount <= :max_amount) AND
    (:transaction_ref IS NULL OR t.transaction_ref = :transaction_ref) AND
    (:status_list_is_empty = TRUE OR t.status IN (:status_list))
ORDER BY
    -- Example: ORDER BY created_at DESC
    -- Build this from a whitelist in Java (avoid SQL injection).
    :sort_column :sort_direction
    LIMIT :limit OFFSET :offset;

-- =========================
-- Search with joined data (use-case: transaction view)
-- =========================
-- Show transaction with raw message format, ISO-8583 details, and tags.
SELECT
    t.id,
    t.transaction_ref,
    t.amount,
    t.currency,
    t.status,
    t.created_at,
    rm.format AS raw_format,
    td.mti,
    td.processing_code,
    td.response_code,
    ARRAY_AGG(tag.name ORDER BY tag.name) AS tags
FROM transactions t
         JOIN raw_messages rm ON rm.id = t.raw_message_id
         LEFT JOIN transaction_details td ON td.transaction_id = t.id
         LEFT JOIN transaction_tags tt ON tt.transaction_id = t.id
         LEFT JOIN tags tag ON tag.id = tt.tag_id
WHERE t.id = :id
GROUP BY
    t.id,
    t.transaction_ref,
    t.amount,
    t.currency,
    t.status,
    t.created_at,
    rm.format,
    td.mti,
    td.processing_code,
    td.response_code;

-- =========================
-- Statistic query
-- =========================
-- Count transactions per status for a date range.
SELECT
    t.status,
    COUNT(*) AS tx_count,
    SUM(t.amount) AS total_amount
FROM transactions t
WHERE
    (:from_date IS NULL OR t.created_at >= :from_date) AND
    (:to_date IS NULL OR t.created_at < :to_date)
GROUP BY t.status;

-- =========================
-- Top-something query
-- =========================
-- Top tags by total processed amount in a date range.
SELECT
    tag.id,
    tag.name,
    COUNT(*) AS tx_count,
    SUM(t.amount) AS total_amount
FROM transactions t
         JOIN transaction_tags tt ON tt.transaction_id = t.id
         JOIN tags tag ON tag.id = tt.tag_id
WHERE
    (:from_date IS NULL OR t.created_at >= :from_date) AND
    (:to_date IS NULL OR t.created_at < :to_date)
GROUP BY tag.id, tag.name
ORDER BY total_amount DESC
    LIMIT :limit;

-- =========================
-- Notes for OOD use-cases
-- =========================
-- This script assumes use-cases around:
-- 1) parsing raw ISO-8583 -> transaction + transaction_details
-- 2) viewing transaction details with raw message + tags
-- 3) operational reporting (status counts, top tags)
-- Discuss with your mentor if you need extra queries (e.g., retry queues,
-- reconciliation mismatches, per-bank latency, or error breakdowns).
