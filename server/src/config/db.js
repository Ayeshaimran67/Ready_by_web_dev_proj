const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

const connectionSettings = {
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
};

const pool = mysql.createPool({
  ...connectionSettings,
  // no database selected here, so it can connect before readyby_db exists
  // (after running the schema, add:  
  database: process.env.DB_NAME || 'readyby_db',
  waitForConnections: true,
  connectionLimit: 10,
  decimalNumbers: true,
});

async function connectDB() {
  try {
    const conn = await pool.getConnection();
    await conn.ping();
    conn.release();
    console.log('MySQL connected');
  } catch (err) {
    console.error('MySQL connection failed:', err.message);
    process.exit(1);
  }
}

// Runs schema.sql (drops, recreates and seeds readyby_db).
// schema.sql lives in the project root, three folders up from here.
// Uses its own one-off connection because the file holds many statements.
async function runSchema(file = path.join(__dirname, '..', '..', '..', 'schema.sql')) {
  const conn = await mysql.createConnection({ ...connectionSettings, multipleStatements: true });
  try {
    await conn.query(fs.readFileSync(file, 'utf8'));
    console.log('schema.sql executed: readyby_db created and seeded');
  } finally {
    await conn.end();
  }
}

module.exports = connectDB;
module.exports.pool = pool;
module.exports.runSchema = runSchema;