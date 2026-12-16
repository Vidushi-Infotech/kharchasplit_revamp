/**
 * Shared runner for scripts/run-migration-0XX.js (030 onwards): applies one
 * migrations/*.sql file without psql, with the DB credentials from .env,
 * then runs each check and prints what landed.
 *
 *   node scripts/run-migration-0XX.js
 *   node scripts/run-migration-0XX.js --user=<owner> --password='<pwd>'
 *   (or MIGRATION_DB_USER / MIGRATION_DB_PASSWORD in the environment)
 *
 * The migrations are idempotent, so re-running is safe.
 */
import { fileURLToPath } from 'url';
import { dirname, resolve } from 'path';
import { readFileSync } from 'fs';
import dotenv from 'dotenv';
import pg from 'pg';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
dotenv.config({ path: resolve(root, '.env') });

/**
 * @param {object} o
 * @param {string} o.num     '030'
 * @param {string} o.file    file name in migrations/
 * @param {string} o.title
 * @param {Array<{label: string, sql: string}>} o.checks  each query returns one row { ok: boolean }
 */
export async function runMigration({ num, file, title, checks }) {
  const args = Object.fromEntries(
    process.argv.slice(2)
      .filter((a) => a.startsWith('--'))
      .map((a) => {
        const [k, ...v] = a.slice(2).split('=');
        return [k, v.join('=') || 'true'];
      }),
  );
  const user = args.user || process.env.MIGRATION_DB_USER || process.env.DB_USER;
  const password = args.password || process.env.MIGRATION_DB_PASSWORD || process.env.DB_PASSWORD;
  const host = process.env.DB_HOST || 'localhost';
  const port = Number(process.env.DB_PORT) || 5432;
  const database = process.env.DB_NAME;
  const sql = readFileSync(resolve(root, 'migrations', file), 'utf8');

  console.log(`\n🗄  Migration ${num} — ${title}`);
  console.log(`   ${user}@${host}:${port}/${database}`);
  const client = new pg.Client({
    host, port, database, user, password,
    ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: false } : undefined,
  });
  client.on('notice', (n) => console.log(`   ↳ ${n.message}`));
  try {
    await client.connect();
  } catch (e) {
    console.error('\n   ❌ Could not connect:', e.message);
    process.exit(1);
  }
  try {
    await client.query(sql);
    console.log('   ✅ SQL applied');
  } catch (e) {
    if (e.code === '42501') {
      console.error(`\n   ❌ Permission denied: "${user}" may not change the schema.`);
      console.error('      Re-run with the owner role, e.g.:');
      console.error(`      node scripts/run-migration-${num}.js --user=<owner> --password='<pwd>'\n`);
      process.exitCode = 2;
    } else {
      console.error('\n   ❌ Migration failed:', e.message);
      process.exitCode = 1;
    }
  } finally {
    // Verify regardless: a previous run (or the server's start-up) may
    // already have applied everything.
    let failed = 0;
    for (const c of checks) {
      const ok = (await client.query(c.sql)).rows[0]?.ok === true;
      if (!ok) failed++;
      console.log(`   ${ok ? '✅' : '❌'} ${c.label}`);
    }
    if (failed) {
      process.exitCode = process.exitCode || 1;
    } else {
      console.log('   ✅ Done. Restart the API (pm2 restart kharchasplit-api).\n');
    }
    await client.end();
  }
}

/** A check that `table.column` exists. */
export const column = (table, col) => ({
  label: `${table}.${col}`,
  sql: `SELECT EXISTS (SELECT 1 FROM information_schema.columns
         WHERE table_name = '${table}' AND column_name = '${col}') AS ok`,
});
