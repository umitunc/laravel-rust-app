-- ==============================================================================
-- PostgreSQL Initialization Script for Laravel for Rust
-- Runs once when the PostgreSQL volume is first initialized.
-- ==============================================================================

-- Useful extensions for modern Laravel for Rust applications
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Dedicated isolated database for running `cargo test` without polluting dev data
SELECT 'CREATE DATABASE laravel_testing'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'laravel_testing')\gexec
