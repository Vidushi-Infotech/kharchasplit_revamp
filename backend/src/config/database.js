import { Pool, types } from 'pg';
import dotenv from 'dotenv';

dotenv.config();

// A DATE column (an expense's day, a bill's due day) is a calendar day, not
// an instant: send it on as 'YYYY-MM-DD'. By default the driver made it
// midnight in the server's time zone (India), which apps elsewhere showed
// as the day before ("2026-11-26T18:30:00Z" for 27 Nov), and which never
// equalled a 'YYYY-MM-DD' string in code that compares days.
types.setTypeParser(1082, (value) => value);

// Connection settings shared by the pool and standalone clients
// (e.g. the cache-invalidation listener in services/cacheBus.js).
const connectionConfig = {
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 5432,
  database: process.env.DB_NAME || 'kharchasplit',
  user: process.env.DB_USER || 'kharchasplit',
  password: process.env.DB_PASSWORD,
  // Managed Postgres that requires TLS: DB_SSL=true.
  ...(process.env.DB_SSL === 'true' ? { ssl: { rejectUnauthorized: false } } : {}),
};

// PostgreSQL connection pool
// Pool size guide: max = (CPU cores * 2) + disk spindles
// For a single-node setup with SSD, 10 is a good default.
// AWS RDS micro/small instances cap at ~60 connections total,
// so leave headroom for migrations, monitoring, and other services.
const pool = new Pool({
  ...connectionConfig,
  min: parseInt(process.env.DB_POOL_MIN) || 2,
  max: parseInt(process.env.DB_POOL_MAX) || 10,
  idleTimeoutMillis: 30000,       // close idle connections after 30s
  connectionTimeoutMillis: 5000,  // wait up to 5s for a connection (2s was too aggressive under load)
  application_name: 'kharchasplit-api',  // visible in pg_stat_activity
  statement_timeout: 30000,       // kill queries running longer than 30s
  // Kill any transaction left idle for 30s — guards against a bug where
  // we BEGIN and never COMMIT (e.g. awaiting an external API mid-txn),
  // which would otherwise hold a pool slot forever. 10 such bugs across
  // the codebase = total pool exhaustion = full outage. Cheap insurance.
  idle_in_transaction_session_timeout: 30000,
  // TCP keepalives. Production traffic goes Cloudflare → LB → pg, and
  // NAT entries on the path expire after a few minutes of silence. Without
  // keepalives the pool hands out a half-open socket, the first query
  // fails with "Connection terminated unexpectedly", pool replaces the
  // client — repeat per quiet period. keepAlive makes the OS send probes
  // so connections stay genuinely alive.
  keepAlive: true,
  keepAliveInitialDelayMillis: 10000,
});

// Log pool errors but do NOT crash — the pool self-heals by replacing dead connections.
// process.exit(-1) here would kill the server on any transient network blip.
pool.on('error', (err) => {
  console.error('[Pool] Idle client error (connection will be replaced):', err.message);
});

// Helper function to execute queries
const SLOW_QUERY_THRESHOLD_MS = 100;
const query = async (text, params) => {
  const start = Date.now();
  try {
    const res = await pool.query(text, params);
    const duration = Date.now() - start;
    // Only log slow queries to avoid blocking event loop
    if (duration >= SLOW_QUERY_THRESHOLD_MS) {
      console.warn(`[Pool] Slow query (${duration}ms):`, { text: text.substring(0, 120), rows: res.rowCount });
    }
    return res;
  } catch (error) {
    console.error('[Pool] Query error:', error.message);
    throw error;
  }
};

// Transaction helper
const transaction = async (callback) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await callback(client);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    try {
      await client.query('ROLLBACK');
    } catch (rollbackError) {
      // Connection may already be dead — log but don't mask the original error
      console.error('[Pool] Rollback failed:', rollbackError.message);
    }
    throw error;
  } finally {
    client.release();
  }
};

// Test connection and log pool config
const testConnection = async () => {
  try {
    const res = await query('SELECT NOW()');
    console.log('[Pool] Connection test successful:', res.rows[0].now);
    console.log(`[Pool] Config: min=${pool.options.min}, max=${pool.options.max}, idleTimeout=${pool.options.idleTimeoutMillis}ms, connectTimeout=${pool.options.connectionTimeoutMillis}ms`);
    return true;
  } catch (error) {
    console.error('[Pool] Connection test failed:', error.message);
    return false;
  }
};

/**
 * Get pool health metrics — call from a /health or /metrics endpoint.
 * Returns: { total, idle, waiting }
 *   total   = active connections in the pool
 *   idle    = connections sitting unused
 *   waiting = queued callers waiting for a free connection (>0 = pool saturated)
 */
const getPoolMetrics = () => ({
  total: pool.totalCount,
  idle: pool.idleCount,
  waiting: pool.waitingCount,
});

export {
  connectionConfig,
  pool,
  query,
  transaction,
  testConnection,
  getPoolMetrics,
};
