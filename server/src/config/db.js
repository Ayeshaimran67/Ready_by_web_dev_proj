// const mongoose = require('mongoose');

// async function connectDB() {
//   const uri = process.env.MONGO_URI;
//   if (!uri) {
//     console.error('MONGO_URI is missing. Copy .env.example to .env and fill it in.');
//     process.exit(1);
//   }
//   try {
//     await mongoose.connect(uri);
//     console.log('MongoDB connected');
//   } catch (err) {
//     console.error('MongoDB connection failed:', err.message);
//     process.exit(1);
//   }
// }

// module.exports = connectDB;



const mysql = require('mysql2/promise');

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  // no database selected yet, so it connects to MySQL itself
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

module.exports = connectDB;
module.exports.pool = pool;