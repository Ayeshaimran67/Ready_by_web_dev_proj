const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

const isRemote = process.env.DB_HOST && process.env.DB_HOST !== 'localhost' && process.env.DB_HOST !== '127.0.0.1';

const connectionSettings = {
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  timezone: '+05:00',
  ...(isRemote ? { ssl: { rejectUnauthorized: false } } : {}),
};

const pool = mysql.createPool({
  ...connectionSettings,
  database: process.env.DB_NAME || 'readyby_db',
  waitForConnections: true,
  connectionLimit: 10,
  decimalNumbers: true,
});

pool.on('connection', (conn) => {
  conn.query("SET time_zone = '+05:00'");
});

async function connectDB() {
  try {
    const conn = await pool.getConnection();
    await conn.query("SET time_zone = '+05:00'");
    await conn.ping();
    conn.release();
    console.log('MySQL connected');
  } catch (err) {
    console.error('MySQL connection failed:', err.message);
    process.exit(1);
  }
}

// schema.sql and seed.sql live in the project root, three folders up from here.
const ROOT = path.join(__dirname, '..', '..', '..');
const SCHEMA_FILE = path.join(ROOT, 'schema.sql');
const SEED_FILE = path.join(ROOT, 'seed.sql');

// Runs one .sql file on its own one-off connection, because the files hold
// many statements and the pool does not allow that.
async function runSqlFile(file) {
  const conn = await mysql.createConnection({ ...connectionSettings, multipleStatements: true });
  try {
    await conn.query(fs.readFileSync(file, 'utf8'));
  } finally {
    await conn.end();
  }
}

// Drops and recreates readyby_db and its tables (erases all data).
async function runSchema(file = SCHEMA_FILE) {
  await runSqlFile(file);
  console.log('schema.sql executed: readyby_db and tables created');
}

// Empties the tables and loads the dummy data (needs the schema first).
async function runSeed(file = SEED_FILE) {
  await runSqlFile(file);
  console.log('seed.sql executed: dummy data loaded');
}

async function withTransaction(fn) {
  const conn = await pool.getConnection();
  try {
    await conn.query("SET time_zone = '+05:00'");
    await conn.beginTransaction();
    const result = await fn(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

module.exports = connectDB;
module.exports.pool = pool;
module.exports.withTransaction = withTransaction;
module.exports.runSchema = runSchema;
module.exports.runSeed = runSeed;