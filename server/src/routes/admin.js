const express = require('express');
const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const { pool } = require('../config/db');
const { requireAuth, wrap, fail } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth(['admin']));

function makeVoucherCode() {
  const part = () => crypto.randomBytes(2).toString('hex').toUpperCase();
  return `RB-${part()}-${part()}`;
}

function makeTempPassword() {
  return `K7p-${crypto.randomBytes(2).toString('hex')}-4mTd`;
}

// GET /api/admin/vouchers — list all vouchers with redeemer name
router.get('/vouchers', wrap(async (req, res) => {
  const [rows] = await pool.query(`
    SELECT v.voucher_id, v.code, v.amount, v.status,
      u.name AS redeemed_by,
      DATE_FORMAT(COALESCE(v.redeemed_at, v.created_at), '%d %b, %l:%i %p') AS date
    FROM vouchers v
    LEFT JOIN users u ON u.user_id = v.redeemed_by
    ORDER BY v.voucher_id DESC
  `);
  res.json(rows);
}));

// POST /api/admin/vouchers — generate N new vouchers in MySQL
router.post('/vouchers', wrap(async (req, res) => {
  const amount = Number(req.body.amount);
  const quantity = Math.min(Math.max(Number(req.body.quantity) || 1, 1), 20);
  if (![500, 1000, 2000].includes(amount)) throw fail(400, 'Invalid voucher amount');

  const values = [];
  for (let i = 0; i < quantity; i++) {
    values.push([makeVoucherCode(), amount, 'unused', req.user.user_id]);
  }
  await pool.query(
    'INSERT INTO vouchers (code, amount, status, created_by) VALUES ?',
    [values]
  );
  res.status(201).json({ ok: true, count: quantity });
}));

// GET /api/admin/staff — list active staff accounts + cafeterias
router.get('/staff', wrap(async (req, res) => {
  const [staff] = await pool.query(`
    SELECT u.user_id, u.name, u.email, u.cafeteria_id, c.name AS cafeteria
    FROM users u
    LEFT JOIN cafeterias c ON c.cafeteria_id = u.cafeteria_id
    WHERE u.role = 'staff' AND u.is_active = 1
    ORDER BY u.user_id ASC
  `);
  const [cafeterias] = await pool.query(
    'SELECT cafeteria_id, name FROM cafeterias ORDER BY cafeteria_id ASC'
  );
  res.json({ staff, cafeterias });
}));

// POST /api/admin/staff — create a new staff account with temp password
router.post('/staff', wrap(async (req, res) => {
  const name = String(req.body.name || '').trim();
  const email = String(req.body.email || '').trim().toLowerCase();
  const cafeteria_id = Number(req.body.cafeteria_id);
  if (!name || !email || !cafeteria_id) throw fail(400, 'Name, email, and cafeteria are required');

  const tempPassword = makeTempPassword();
  const hash = await bcrypt.hash(tempPassword, 10);

  try {
    const [r] = await pool.query(
      `INSERT INTO users (name, email, password_hash, role, cafeteria_id, credit_balance, is_active, must_change_password)
       VALUES (?, ?, ?, 'staff', ?, 0, 1, 1)`,
      [name, email, hash, cafeteria_id]
    );
    res.status(201).json({ user_id: r.insertId, tempPassword });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') throw fail(400, 'An account with that email already exists');
    throw err;
  }
}));

// POST /api/admin/staff/:id/reset-password — issue a new temp password
router.post('/staff/:id/reset-password', wrap(async (req, res) => {
  const tempPassword = makeTempPassword();
  const hash = await bcrypt.hash(tempPassword, 10);
  const [r] = await pool.query(
    "UPDATE users SET password_hash = ?, must_change_password = 1 WHERE user_id = ? AND role = 'staff'",
    [hash, req.params.id]
  );
  if (!r.affectedRows) throw fail(404, 'Staff member not found');
  res.json({ tempPassword });
}));

// DELETE /api/admin/staff/:id — deactivate staff account
router.delete('/staff/:id', wrap(async (req, res) => {
  const [r] = await pool.query(
    "UPDATE users SET is_active = 0 WHERE user_id = ? AND role = 'staff'",
    [req.params.id]
  );
  if (!r.affectedRows) throw fail(404, 'Staff member not found');
  res.json({ ok: true });
}));

module.exports = router;