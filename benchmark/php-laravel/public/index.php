<?php

declare(strict_types=1);

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

function jsonResponse(array $payload, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json');
    echo json_encode($payload, JSON_UNESCAPED_SLASHES);
    exit;
}

function fib(int $n): int
{
    if ($n <= 1) {
        return $n;
    }

    return fib($n - 1) + fib($n - 2);
}

if ($path === '/up' && $method === 'GET') {
    jsonResponse(['status' => 'ok', 'runtime' => 'php-laravel-baseline']);
}

if ($path === '/' && $method === 'GET') {
    jsonResponse([
        'app' => 'PHP 8.4 / Laravel Baseline',
        'runtime' => 'PHP ' . PHP_VERSION . ' (FPM + Nginx + OPcache)',
        'companion_to' => 'laravel-rust-docker',
        'endpoints' => [
            'GET /up',
            'GET /api/tasks',
            'POST /api/tasks',
            'GET /api/bench/ping',
            'GET /api/bench/json?count=100',
            'GET /api/bench/cpu?n=25',
            'GET /api/bench/db',
            'GET /api/bench/cache',
        ],
    ]);
}

if ($path === '/api/tasks' && $method === 'GET') {
    jsonResponse([
        'data' => [
            [
                'id' => 1,
                'title' => 'Boot Docker Compose stack with laravel-rust-docker',
                'completed' => true,
            ],
            [
                'id' => 2,
                'title' => 'Run Laravel for Rust vs. PHP/Laravel stress tests',
                'completed' => false,
            ],
        ],
    ]);
}

if ($path === '/api/tasks' && $method === 'POST') {
    $raw = file_get_contents('php://input') ?: '{}';
    $body = json_decode($raw, true);
    $title = is_array($body) && isset($body['title']) ? (string) $body['title'] : 'Untitled';
    jsonResponse([
        'data' => [
            'id' => 3,
            'title' => $title,
            'completed' => false,
        ],
    ], 201);
}

if ($path === '/api/bench/ping' && $method === 'GET') {
    jsonResponse([
        'ok' => true,
        'runtime' => 'php-laravel-baseline',
        'framework' => 'PHP ' . PHP_VERSION . ' (FPM + Nginx + OPcache)',
        'built_with' => 'laravel-rust-docker',
    ]);
}

if ($path === '/api/bench/json' && $method === 'GET') {
    $count = max(1, min(2000, (int) ($_GET['count'] ?? 100)));
    $started = hrtime(true);
    $items = [];
    for ($i = 1; $i <= $count; $i++) {
        $items[] = [
            'id' => $i,
            'uuid' => sprintf('00000000-0000-4000-8000-%012d', $i),
            'title' => "Benchmark Task #{$i} (laravel-rust-docker)",
            'status' => ($i % 3 === 0) ? 'completed' : 'pending',
            'priority' => ($i % 5) + 1,
            'score' => $i * 1.25,
        ];
    }
    $elapsedMs = (hrtime(true) - $started) / 1_000_000;

    jsonResponse([
        'ok' => true,
        'runtime' => 'php-laravel-baseline',
        'count' => $count,
        'elapsed_ms' => $elapsedMs,
        'data' => $items,
    ]);
}

if ($path === '/api/bench/cpu' && $method === 'GET') {
    $n = max(1, min(35, (int) ($_GET['n'] ?? 25)));
    $started = hrtime(true);
    $result = fib($n);
    $elapsedMs = (hrtime(true) - $started) / 1_000_000;

    jsonResponse([
        'ok' => true,
        'runtime' => 'php-laravel-baseline',
        'n' => $n,
        'result' => $result,
        'elapsed_ms' => $elapsedMs,
    ]);
}

if ($path === '/api/bench/db' && $method === 'GET') {
    $started = hrtime(true);
    $host = getenv('DB_HOST') ?: 'postgres';
    $port = getenv('DB_PORT') ?: '5432';
    $db = getenv('DB_DATABASE') ?: 'laravel';
    $user = getenv('DB_USERNAME') ?: 'postgres';
    $pass = getenv('DB_PASSWORD') ?: 'secret';

    try {
        $pdo = new PDO(
            "pgsql:host={$host};port={$port};dbname={$db}",
            $user,
            $pass,
            [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_PERSISTENT => true,
            ]
        );
        $row = $pdo->query('SELECT 1 AS ok, current_database() AS db')->fetch(PDO::FETCH_ASSOC);
        $elapsedMs = (hrtime(true) - $started) / 1_000_000;

        jsonResponse([
            'ok' => ((int) ($row['ok'] ?? 0)) === 1,
            'runtime' => 'php-laravel-baseline',
            'database' => $row['db'] ?? $db,
            'elapsed_ms' => $elapsedMs,
        ]);
    } catch (Throwable $e) {
        jsonResponse(['ok' => false, 'error' => $e->getMessage()], 500);
    }
}

if ($path === '/api/bench/cache' && $method === 'GET') {
    $started = hrtime(true);
    try {
        $redis = new Redis();
        $redis->pconnect('valkey', 6379, 2.0);
        $redis->select(1);
        $key = 'bench:php:ping';
        $payload = 'laravel-rust-docker';
        $redis->setex($key, 60, $payload);
        $val = $redis->get($key);
        $elapsedMs = (hrtime(true) - $started) / 1_000_000;

        jsonResponse([
            'ok' => $val === $payload,
            'runtime' => 'php-laravel-baseline',
            'driver' => 'valkey/redis',
            'elapsed_ms' => $elapsedMs,
        ]);
    } catch (Throwable $e) {
        jsonResponse(['ok' => false, 'error' => $e->getMessage()], 500);
    }
}

jsonResponse(['error' => 'Not Found', 'path' => $path], 404);

