#!/usr/bin/env node
/**
 * Laravel for Rust vs. PHP/Laravel Stress Test & Comparison Runner
 * Built with laravel-rust-docker
 */

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { performance } from 'node:perf_hooks';

const args = process.argv.slice(2);
function getArg(name, fallback) {
  const idx = args.indexOf(`--${name}`);
  if (idx !== -1 && args[idx + 1] !== undefined) return args[idx + 1];
  return fallback;
}

const RUST_URL = getArg('rust-url', process.env.RUST_URL || 'http://127.0.0.1:8000');
const PHP_URL = getArg('php-url', process.env.PHP_URL || 'http://127.0.0.1:8085');
const CONCURRENCY = Math.max(1, parseInt(getArg('concurrency', '50'), 10));
const DURATION_SEC = Math.max(1, parseInt(getArg('duration', '5'), 10));

const SCENARIOS = [
  { name: 'Ping (Router Overhead)', path: '/api/bench/ping' },
  { name: 'JSON (100 Items)', path: '/api/bench/json?count=100' },
  { name: 'CPU (Fibonacci n=25)', path: '/api/bench/cpu?n=25' },
  { name: 'Database (PostgreSQL)', path: '/api/bench/db' },
  { name: 'Cache (Valkey / Redis)', path: '/api/bench/cache' },
];

function singleRequest(urlStr, agent) {
  return new Promise((resolve) => {
    const start = performance.now();
    const req = http.get(urlStr, { agent }, (res) => {
      res.on('data', () => {});
      res.on('end', () => {
        resolve({
          ok: res.statusCode >= 200 && res.statusCode < 300,
          ms: performance.now() - start,
        });
      });
    });
    req.on('error', () => {
      resolve({ ok: false, ms: performance.now() - start });
    });
    req.setTimeout(10000, () => {
      req.destroy();
      resolve({ ok: false, ms: performance.now() - start });
    });
  });
}

async function isReachable(baseUrl) {
  const agent = new http.Agent({ keepAlive: false });
  const res = await singleRequest(`${baseUrl}/up`, agent);
  agent.destroy();
  return res.ok;
}

async function runScenario(baseUrl, scenarioPath, concurrency, durationSec) {
  const url = `${baseUrl}${scenarioPath}`;
  const agent = new http.Agent({ keepAlive: true, maxSockets: concurrency });

  // Warmup
  await Promise.all(Array.from({ length: Math.min(10, concurrency) }, () => singleRequest(url, agent)));

  const latencies = [];
  let okCount = 0;
  let errCount = 0;
  const deadline = performance.now() + durationSec * 1000;
  const started = performance.now();

  async function worker() {
    while (performance.now() < deadline) {
      const res = await singleRequest(url, agent);
      latencies.push(res.ms);
      if (res.ok) okCount++;
      else errCount++;
    }
  }

  await Promise.all(Array.from({ length: concurrency }, () => worker()));
  const elapsedSec = (performance.now() - started) / 1000;
  agent.destroy();

  latencies.sort((a, b) => a - b);
  const total = okCount + errCount;
  const avg = latencies.reduce((a, b) => a + b, 0) / (latencies.length || 1);
  const p50 = latencies[Math.floor(latencies.length * 0.50)] || 0;
  const p95 = latencies[Math.min(latencies.length - 1, Math.floor(latencies.length * 0.95))] || 0;
  const p99 = latencies[Math.min(latencies.length - 1, Math.floor(latencies.length * 0.99))] || 0;
  const rps = okCount / Math.max(elapsedSec, 0.001);

  return { total, okCount, errCount, rps, avg, p50, p95, p99, elapsedSec };
}

function pad(str, len, alignRight = false) {
  const s = String(str);
  if (s.length >= len) return s;
  return alignRight ? ' '.repeat(len - s.length) + s : s + ' '.repeat(len - s.length);
}

async function main() {
  console.log('==============================================================================');
  console.log(' Laravel for Rust vs. PHP/Laravel — Stress Test & Benchmark Suite');
  console.log(' Built with laravel-rust-docker');
  console.log('==============================================================================');
  console.log(` Concurrency : ${CONCURRENCY} workers`);
  console.log(` Duration    : ${DURATION_SEC}s per scenario`);
  console.log(` Rust Target : ${RUST_URL}`);
  console.log(` PHP Target  : ${PHP_URL}`);
  console.log('------------------------------------------------------------------------------\n');

  const rustUp = await isReachable(RUST_URL);
  if (!rustUp) {
    console.error(`ERROR: Laravel for Rust is not reachable at ${RUST_URL}/up`);
    console.error('Start the stack first with: docker compose up -d');
    process.exit(1);
  }

  const phpUp = await isReachable(PHP_URL);
  if (!phpUp) {
    console.log(`NOTE: PHP/Laravel baseline is not running at ${PHP_URL}.`);
    console.log('      Run "docker compose --profile benchmark up -d" to include PHP comparison.\n');
  }

  const results = [];

  for (const sc of SCENARIOS) {
    process.stdout.write(`Running [${sc.name}] -> Rust... `);
    const rust = await runScenario(RUST_URL, sc.path, CONCURRENCY, DURATION_SEC);
    process.stdout.write(`${rust.rps.toFixed(1)} req/s`);

    let php = null;
    if (phpUp) {
      process.stdout.write(' | PHP... ');
      php = await runScenario(PHP_URL, sc.path, CONCURRENCY, DURATION_SEC);
      const speedup = rust.rps / Math.max(php.rps, 0.01);
      process.stdout.write(`${php.rps.toFixed(1)} req/s (${speedup.toFixed(2)}x faster)`);
    }
    process.stdout.write('\n');
    results.push({ scenario: sc.name, path: sc.path, rust, php });
  }

  console.log('\n=== Benchmark Summary ===\n');
  const header = [
    pad('Scenario', 26),
    pad('Rust RPS', 11, true),
    pad('PHP RPS', 11, true),
    pad('Rust Avg', 10, true),
    pad('PHP Avg', 10, true),
    pad('Rust P95', 10, true),
    pad('PHP P95', 10, true),
    pad('Speedup', 10, true),
  ].join(' | ');
  console.log(header);
  console.log('-'.repeat(header.length));

  const mdRows = [];
  for (const r of results) {
    const rustRps = r.rust.rps.toFixed(1);
    const phpRps = r.php ? r.php.rps.toFixed(1) : 'N/A';
    const rustAvg = `${r.rust.avg.toFixed(2)}ms`;
    const phpAvg = r.php ? `${r.php.avg.toFixed(2)}ms` : 'N/A';
    const rustP95 = `${r.rust.p95.toFixed(2)}ms`;
    const phpP95 = r.php ? `${r.php.p95.toFixed(2)}ms` : 'N/A';
    const speedup = r.php ? `${(r.rust.rps / Math.max(r.php.rps, 0.01)).toFixed(2)}x` : '-';

    console.log(
      [
        pad(r.scenario, 26),
        pad(rustRps, 11, true),
        pad(phpRps, 11, true),
        pad(rustAvg, 10, true),
        pad(phpAvg, 10, true),
        pad(rustP95, 10, true),
        pad(phpP95, 10, true),
        pad(speedup, 10, true),
      ].join(' | ')
    );

    mdRows.push(`| ${r.scenario} | ${rustRps} | ${phpRps} | ${rustAvg} | ${phpAvg} | ${rustP95} | ${phpP95} | **${speedup}** |`);
  }

  const resultsDir = path.resolve(process.cwd(), 'benchmark', 'results');
  fs.mkdirSync(resultsDir, { recursive: true });

  const md = [
    '# Laravel for Rust vs. PHP/Laravel Benchmark Report',
    '',
    '> Generated with **laravel-rust-docker**',
    '',
    `- **Date:** ${new Date().toISOString()}`,
    `- **Concurrency:** ${CONCURRENCY} workers`,
    `- **Duration:** ${DURATION_SEC}s per scenario`,
    `- **Rust Target:** \`${RUST_URL}\``,
    `- **PHP Target:** \`${PHP_URL}\` (${phpUp ? 'online' : 'offline'})`,
    '',
    '| Scenario | Rust RPS | PHP RPS | Rust Avg | PHP Avg | Rust P95 | PHP P95 | Speedup |',
    '| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |',
    ...mdRows,
    '',
  ].join('\n');

  fs.writeFileSync(path.join(resultsDir, 'latest.md'), md, 'utf8');
  fs.writeFileSync(
    path.join(resultsDir, 'latest.json'),
    JSON.stringify(
      {
        generated_by: 'laravel-rust-docker',
        timestamp: new Date().toISOString(),
        concurrency: CONCURRENCY,
        duration_sec: DURATION_SEC,
        results,
      },
      null,
      2
    ),
    'utf8'
  );

  console.log(`\nSaved reports to benchmark/results/latest.md and benchmark/results/latest.json`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});

