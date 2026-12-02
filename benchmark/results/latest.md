# Laravel for Rust vs. PHP/Laravel Benchmark Report

> Generated with **laravel-rust-docker**

- **Date:** 2026-12-02T18:51:54.795Z
- **Concurrency:** 50 workers
- **Duration:** 5s per scenario
- **Rust Target:** `http://127.0.0.1:8000`
- **PHP Target:** `http://127.0.0.1:8085` (online)

| Scenario | Rust RPS | PHP RPS | Rust Avg | PHP Avg | Rust P95 | PHP P95 | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ping (Router Overhead) | 20272.9 | 8370.2 | 2.46ms | 5.96ms | 3.75ms | 9.12ms | **2.42x** |
| JSON (100 Items) | 11489.6 | 7825.1 | 4.35ms | 6.38ms | 6.24ms | 9.49ms | **1.47x** |
| CPU (Fibonacci n=25) | 13525.0 | 3142.4 | 3.69ms | 15.88ms | 5.45ms | 21.99ms | **4.30x** |
| Database (PostgreSQL) | 16004.9 | 7091.9 | 3.12ms | 7.04ms | 4.44ms | 11.23ms | **2.26x** |
| Cache (Valkey / Redis) | 16199.6 | 7342.9 | 3.08ms | 6.80ms | 4.32ms | 9.38ms | **2.21x** |
