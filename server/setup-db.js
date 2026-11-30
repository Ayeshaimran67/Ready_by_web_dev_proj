// Usage (from the server folder):
//   node setup-db.js           create tables, then load dummy data
//   node setup-db.js schema    create tables only (erases everything)
//   node setup-db.js seed      reload dummy data only
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const { runSchema, runSeed } = require('./src/config/db');

const mode = process.argv[2] || 'all';

async function main() {
  if (!['all', 'schema', 'seed'].includes(mode)) {
    throw new Error(`Unknown option "${mode}". Use: schema, seed, or nothing for both.`);
  }
  if (mode === 'all' || mode === 'schema') await runSchema();
  if (mode === 'all' || mode === 'seed') await runSeed();
}

main()
  .then(() => process.exit(0))
  .catch((err) => { console.error('Setup failed:', err.message); process.exit(1); });