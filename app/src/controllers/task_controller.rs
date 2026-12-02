use laravel::prelude::*;
use laravel::validation::Validate;
use serde::{Deserialize, Serialize};

#[derive(Debug, Serialize, Deserialize)]
pub struct TaskItem {
    pub id: u64,
    pub title: String,
    pub completed: bool,
}

#[derive(Debug, Deserialize, Validate)]
pub struct CreateTaskRequest {
    pub title: String,
}

pub struct TaskController;

impl TaskController {
    pub async fn index() -> impl IntoResponse {
        let tasks = vec![
            TaskItem {
                id: 1,
                title: "Boot Docker Compose stack with laravel-rust-docker".to_string(),
                completed: true,
            },
            TaskItem {
                id: 2,
                title: "Run Laravel for Rust vs. PHP/Laravel stress tests".to_string(),
                completed: false,
            },
        ];

        Json(serde_json::json!({
            "data": tasks
        }))
    }

    pub async fn store(Json(payload): Json<CreateTaskRequest>) -> impl IntoResponse {
        let created = TaskItem {
            id: 3,
            title: payload.title,
            completed: false,
        };

        (
            StatusCode::CREATED,
            Json(serde_json::json!({
                "data": created
            })),
        )
    }
}

