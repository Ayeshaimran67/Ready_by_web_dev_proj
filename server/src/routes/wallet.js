const express = require('express');
const { pool, withTransaction } = require('../config/db');
const { requireAuth, wrap, fail } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth(['student']));

const TITLES = { voucher: 'Voucher redeemed', purchase: 'Order', refund: 'Refund for order', cashout: 'Cash out' };

router.get('/', wrap(async (req, res) => {
  const [[u]] = await pool.query('SELECT credit_balance FROM users WHERE user_id = ?', [req.user.user_id]);
  const [rows] = await pool.query(`
    SELECT t.type, t.amount, t.balance_after, o.order_number,
      DATE_FORMAT(t.created_at, '%d %b, %l:%i %p') AS date
    FROM transactions t LEFT JOIN orders o ON o.order_id = t.order_id
    WHERE t.user_id = ? ORDER BY t.created_at DESC, t.transaction_id DESC`, [req.user.user_id]);
  res.json({
    balance: u.credit_balance,
    transactions: rows.map((t) => ({
      title: t.order_number ? `${TITLES[t.type]} #${t.order_number}` : TITLES[t.type],
      amount: ['voucher', 'refund'].includes(t.type) ? t.amount : -t.amount,
      date: t.date, balance_after: t.balance_after,
    })),
  });
}));

router.post('/redeem', wrap(async (req, res) => {
  const code = String(req.body.code || '').trim().toUpperCase();
  const result = await withTransaction(async (conn) => {
    const [[v]] = await conn.query('SELECT voucher_id, amount, status FROM vouchers WHERE code = ? FOR UPDATE', [code]);
    if (!v) throw fail(404, "This code isn't valid. Check it and try again.");
    if (v.status === 'redeemed') throw fail(400, 'This voucher code has already been redeemed.');
    const [[u]] = await conn.query('SELECT credit_balance FROM users WHERE user_id = ? FOR UPDATE', [req.user.user_id]);
    const after = u.credit_balance + v.amount;
    if (after > 5000) throw fail(400, 'This voucher would take your balance above Rs 5,000. Spend some credit first.');

    await conn.query("UPDATE vouchers SET status = 'redeemed', redeemed_by = ?, redeemed_at = NOW() WHERE voucher_id = ?",
      [req.user.user_id, v.voucher_id]);
    await conn.query('UPDATE users SET credit_balance = ? WHERE user_id = ?', [after, req.user.user_id]);
    await conn.query(
      "INSERT INTO transactions (user_id, type, amount, balance_after, voucher_id) VALUES (?, 'voucher', ?, ?, ?)",
      [req.user.user_id, v.amount, after, v.voucher_id]);
    return { amount: v.amount, balance: after };
  });
  res.json(result);
}));

module.exports = router;