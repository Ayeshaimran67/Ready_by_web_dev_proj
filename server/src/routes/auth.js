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
// POST /api/auth/signup — first-time enrolled student activation
router.post('/signup', wrap(async (req, res) => {
  const student_id = String(req.body.student_id || '').trim().toUpperCase();
  const email = String(req.body.email || '').trim().toLowerCase();
  const dob = String(req.body.dob || '').trim();
  const new_password = String(req.body.new_password || '');

  if (!student_id || !email || !dob) {
    throw fail(400, 'Student ID, university email, and date of birth are required');
  }
  if (new_password.length < 6) {
    throw fail(400, 'Password must be at least 6 characters');
  }

  // 1. Check official university roster
  // Line 60 (inside /signup) and Line 103 (inside /verify-student):
const [[uni]] = await pool.query(
  "SELECT id, name, is_enrolled, DATE_FORMAT(dob, '%Y-%m-%d') AS dob FROM university_students WHERE id = ?",
  [student_id]
);

  if (!uni) throw fail(404, 'Student ID not found in university records');
  if (!uni.is_enrolled) throw fail(403, 'Only currently enrolled students can activate an account');
  if (uni.dob !== dob) throw fail(401, 'Date of birth does not match university records');

  // 2. Ensure they haven't already signed up
  const [[existing]] = await pool.query(
    'SELECT user_id FROM users WHERE student_id = ? OR email = ?',
    [student_id, email]
  );
  if (existing) throw fail(400, 'An account already exists for this student. Please log in instead.');

  // 3. Create student account with their chosen password
  const hash = await bcrypt.hash(new_password, 10);
  const [ins] = await pool.query(
    `INSERT INTO users (name, email, student_id, password_hash, role, cafeteria_id, credit_balance, is_active, must_change_password)
     VALUES (?, ?, ?, ?, 'student', NULL, 0, 1, 0)`,
    [uni.name, email, student_id, hash]
  );

  const user = {
    user_id: ins.insertId,
    name: uni.name,
    email,
    student_id,
    role: 'student',
    cafeteria_id: null,
    balance: 0
  };

  const token = jwt.sign(
    { user_id: user.user_id, role: user.role, cafeteria_id: null },
    process.env.JWT_SECRET || 'readyby_secret',
    { expiresIn: '7d' }
  );

  res.status(201).json({ token, user });
}));
// POST /api/auth/verify-student — checks roster before opening set-password modal
router.post('/verify-student', wrap(async (req, res) => {
  const student_id = String(req.body.student_id || '').trim().toUpperCase();
  const email = String(req.body.email || '').trim().toLowerCase();
  const dob = String(req.body.dob || '').trim();

  const [[uni]] = await pool.query(
    'SELECT id, name, is_enrolled, DATE_FORMAT(dob, "%Y-%m-%d") AS dob FROM university_students WHERE id = ?',
    [student_id]
  );
  if (!uni) throw fail(404, 'Student ID not found in university records');
  if (!uni.is_enrolled) throw fail(403, 'Only currently enrolled students can activate an account');
  if (uni.dob !== dob) throw fail(401, 'Date of birth does not match university records');

  const [[existing]] = await pool.query(
    'SELECT user_id FROM users WHERE student_id = ? OR email = ?',
    [student_id, email]
  );
  if (existing) throw fail(400, 'Account already activated. Please go to Log in.');

  res.json({ ok: true, name: uni.name });
}));

module.exports = router;