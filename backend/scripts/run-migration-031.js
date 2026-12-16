/**
 * Apply migrations/031_multi_currency.sql: the user's country, currency
 * source and time zone, a currency on personal budgets / accounts / bills,
 * PayPal.me / Revolut.me payment links, fx_rates.source, and payments saved
 * with a symbol ("₹") get their group's code.
 *
 *   cd /var/www/websites/kharchasplit/api/public_html
 *   node scripts/run-migration-031.js [--user=<owner> --password='<pwd>']
 */
import { runMigration, column } from './lib/runMigration.js';

await runMigration({
  num: '031',
  file: '031_multi_currency.sql',
  title: 'multi-currency',
  checks: [
    column('users', 'country_code'),
    column('users', 'currency_source'),
    column('users', 'timezone'),
    column('users', 'payment_link'),
    column('personal_budgets', 'currency'),
    column('personal_accounts', 'currency'),
    column('personal_bills', 'currency'),
    column('fx_rates', 'source'),
    {
      label: 'every payment has a 3-letter currency code',
      sql: "SELECT NOT EXISTS (SELECT 1 FROM settlements WHERE currency !~ '^[A-Z]{3}$') AS ok",
    },
  ],
});
