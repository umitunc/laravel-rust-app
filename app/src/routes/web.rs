use crate::controllers::bench_controller::BenchController;
use crate::controllers::task_controller::TaskController;
use laravel::prelude::*;

pub fn routes(r: &mut Router) {
    r.get("/", || async {
        view(
            "welcome",
            serde_json::json!({
                "app_name": "Laravel for Rust Benchmark Suite",
                "status": "Running on Axum + Tokio + PostgreSQL + Valkey",
                "starter": "laravel-rust-docker"
            }),
        )
    });

    r.get("/up", || async {
        Json(serde_json::json!({
            "status": "ok"
        }))
    });

    r.prefix("/api").group(|r| {
        r.get("/tasks", TaskController::index);
        r.post("/tasks", TaskController::store);

        r.get("/bench/ping", BenchController::ping);
        r.get("/bench/json", BenchController::json);
        r.get("/bench/cpu", BenchController::cpu);
        r.get("/bench/db", BenchController::db);
        r.get("/bench/cache", BenchController::cache);
    });
}

