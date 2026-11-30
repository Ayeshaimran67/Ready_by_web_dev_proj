const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { pool } = require('../config/db');
const { requireAuth, wrap, fail } = require('../middleware/auth');

const router = express.Router();

const publicUser = (u) => ({
  user_id: u.user_id, name: u.name, email: u.email, role: u.role,
  cafeteria_id: u.cafeteria_id, balance: u.credit_balance,
  must_change_password: !!u.must_change_password,
});

router.post('/login', wrap(async (req, res) => {
  const { identifier, password } = req.body;
  if (!identifier || !password) throw fail(400, 'Enter your email and password');
  const id = String(identifier).trim();
  const [rows] = await pool.query(
    'SELECT * FROM users WHERE (email = ? OR student_id = ?) AND is_active = 1', [id, id]);
  const u = rows[0];
  if (!u || !(await bcrypt.compare(password, u.password_hash))) {
    throw fail(401, 'Incorrect email or password');
  }
  const token = jwt.sign(
    { user_id: u.user_id, role: u.role, cafeteria_id: u.cafeteria_id },
    process.env.JWT_SECRET, { expiresIn: '8h' });
  res.json({ token, user: publicUser(u) });
}));

router.get('/me', requireAuth(), wrap(async (req, res) => {
  const [rows] = await pool.query('SELECT * FROM users WHERE user_id = ?', [req.user.user_id]);
  if (!rows[0]) throw fail(401, 'Account not found');
  res.json(publicUser(rows[0]));
}));

router.post('/change-password', requireAuth(), wrap(async (req, res) => {
  const password = String(req.body.password || '');
  if (password.length < 8) throw fail(400, 'Password must be at least 8 characters');
  const hash = await bcrypt.hash(password, 10);
  await pool.query('UPDATE users SET password_hash = ?, must_change_password = 0 WHERE user_id = ?',
    [hash, req.user.user_id]);
  res.json({ ok: true });
}));

module.exports = router;