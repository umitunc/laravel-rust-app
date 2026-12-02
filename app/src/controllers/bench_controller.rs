use std::collections::HashMap;
use std::time::Instant;

use laravel::axum::extract::Query;
use laravel::cache;
use laravel::db;
use laravel::prelude::*;
use laravel::time::ToSpan;
use serde::Serialize;

#[derive(Debug, Serialize)]
struct BenchItem {
    id: usize,
    uuid: String,
    title: String,
    status: &'static str,
    priority: u8,
    score: f64,
}

fn fib(n: u32) -> u64 {
    match n {
        0 => 0,
        1 => 1,
        _ => fib(n - 1) + fib(n - 2),
    }
}

pub struct BenchController;

impl BenchController {
    /// Minimal framework & HTTP router overhead benchmark.
    pub async fn ping() -> impl IntoResponse {
        Json(serde_json::json!({
            "ok": true,
            "runtime": "laravel-rust",
            "framework": "Laravel for Rust (Axum + Tokio)",
            "built_with": "laravel-rust-docker"
        }))
    }

    /// JSON serialization benchmark (default: 100 items, max: 2000).
    pub async fn json(Query(params): Query<HashMap<String, String>>) -> impl IntoResponse {
        let count = params
            .get("count")
            .and_then(|v| v.parse::<usize>().ok())
            .unwrap_or(100)
            .clamp(1, 2000);

        let started = Instant::now();
        let items: Vec<BenchItem> = (1..=count)
            .map(|i| BenchItem {
                id: i,
                uuid: format!("00000000-0000-4000-8000-{i:012}"),
                title: format!("Benchmark Task #{i} (laravel-rust-docker)"),
                status: if i % 3 == 0 { "completed" } else { "pending" },
                priority: ((i % 5) + 1) as u8,
                score: (i as f64) * 1.25,
            })
            .collect();

        Json(serde_json::json!({
            "ok": true,
            "runtime": "laravel-rust",
            "count": count,
            "elapsed_ms": started.elapsed().as_secs_f64() * 1000.0,
            "data": items
        }))
    }

    /// CPU-bound recursive Fibonacci benchmark (default: n=25, max: 35).
    pub async fn cpu(Query(params): Query<HashMap<String, String>>) -> impl IntoResponse {
        let n = params
            .get("n")
            .and_then(|v| v.parse::<u32>().ok())
            .unwrap_or(25)
            .clamp(1, 35);

        let started = Instant::now();
        let result = fib(n);
        let elapsed_ms = started.elapsed().as_secs_f64() * 1000.0;

        Json(serde_json::json!({
            "ok": true,
            "runtime": "laravel-rust",
            "n": n,
            "result": result,
            "elapsed_ms": elapsed_ms
        }))
    }

    /// PostgreSQL query roundtrip benchmark.
    pub async fn db() -> impl IntoResponse {
        let started = Instant::now();
        match db::query!("SELECT 1 AS ok, current_database() AS db")
            .select_one()
            .await
        {
            Ok(Some(row)) => {
                let ok: i32 = row.try_get("ok").unwrap_or(1);
                let db_name: String = row.try_get("db").unwrap_or_else(|_| "laravel".to_string());
                Json(serde_json::json!({
                    "ok": ok == 1,
                    "runtime": "laravel-rust",
                    "database": db_name,
                    "elapsed_ms": started.elapsed().as_secs_f64() * 1000.0
                }))
                .into_response()
            }
            Ok(None) => (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(serde_json::json!({ "ok": false, "error": "Empty database result" })),
            )
                .into_response(),
            Err(err) => (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(serde_json::json!({ "ok": false, "error": err.to_string() })),
            )
                .into_response(),
        }
    }

    /// Valkey / Redis cache write + read roundtrip benchmark.
    pub async fn cache() -> impl IntoResponse {
        let started = Instant::now();
        let key = "bench:rust:ping";
        let payload = "laravel-rust-docker";

        if let Err(err) = cache::put(key, payload, 1.minutes()).await {
            return (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(serde_json::json!({ "ok": false, "error": err.to_string() })),
            )
                .into_response();
        }

        match cache::get::<String>(key).await {
            Ok(val) => Json(serde_json::json!({
                "ok": val.as_deref() == Some(payload),
                "runtime": "laravel-rust",
                "driver": "valkey/redis",
                "elapsed_ms": started.elapsed().as_secs_f64() * 1000.0
            }))
            .into_response(),
            Err(err) => (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(serde_json::json!({ "ok": false, "error": err.to_string() })),
            )
                .into_response(),
        }
    }
}

