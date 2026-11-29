const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const { runSchema } = require('./src/config/db');

runSchema()
  .then(() => process.exit(0))
  .catch((err) => { console.error('Schema failed:', err.message); process.exit(1); });