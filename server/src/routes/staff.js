const express = require('express');
const { pool } = require('../config/db');
const { requireAuth, wrap, fail } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth(['staff']));

const EXTRA_WAIT = { normal: 0, busy: 5, very_busy: 10 };

router.get('/cafeteria', wrap(async (req, res) => {
  const [[c]] = await pool.query(`
    SELECT c.name, c.busy_level,
      (SELECT COALESCE(ROUND(AVG(prep_time_min)), 10) FROM menu_items WHERE cafeteria_id = c.cafeteria_id) AS base_wait
    FROM cafeterias c WHERE c.cafeteria_id = ?`, [req.user.cafeteria_id]);
  if (!c) throw fail(404, 'Cafeteria not found');
  const [[u]] = await pool.query('SELECT name FROM users WHERE user_id = ?', [req.user.user_id]);
  res.json({
    cafeteria_name: c.name, staff_name: u.name, kitchenStatus: c.busy_level,
    extraWait: EXTRA_WAIT[c.busy_level], baseWait: Number(c.base_wait),
  });
}));

router.post('/kitchen', wrap(async (req, res) => {
  const { status } = req.body;
  if (!Object.hasOwn(EXTRA_WAIT, status)) throw fail(400, 'Invalid kitchen status');
  await pool.query('UPDATE cafeterias SET busy_level = ? WHERE cafeteria_id = ?', [status, req.user.cafeteria_id]);
  res.json({ kitchenStatus: status, extraWait: EXTRA_WAIT[status] });
}));

router.get('/orders', wrap(async (req, res) => {
  const cid = req.user.cafeteria_id;
  const [orders] = await pool.query(`
    SELECT o.order_id, o.order_number, o.status, u.name AS student_name,
      DATE_FORMAT(s.slot_start, '%l:%i %p') AS pickup_time
    FROM orders o
    JOIN users u ON u.user_id = o.student_id
    JOIN pickup_slots s ON s.slot_id = o.slot_id
    WHERE o.cafeteria_id = ? AND o.status IN ('placed','preparing','ready')
    ORDER BY s.slot_start, o.order_id`, [cid]);
  let items = [];
  if (orders.length) {
    [items] = await pool.query(`
      SELECT oi.order_id, m.name, oi.quantity AS qty
      FROM order_items oi JOIN menu_items m ON m.item_id = oi.menu_item_id
      WHERE oi.order_id IN (?)`, [orders.map((o) => o.order_id)]);
  }
  orders.forEach((o) => { o.items = items.filter((i) => i.order_id === o.order_id); });
  const [[{ collected }]] = await pool.query(
    "SELECT COUNT(*) AS collected FROM orders WHERE cafeteria_id = ? AND status = 'collected' AND DATE(collected_at) = CURDATE()", [cid]);
  res.json({ orders, collected_today: collected });
}));

router.post('/orders/:id/status', wrap(async (req, res) => {
  const next = req.body.status;
  const col = { ready: 'ready_at', collected: 'collected_at' }[next];
  if (!col) throw fail(400, 'Invalid status');
  const allowedFrom = next === 'ready' ? ['placed', 'preparing'] : ['ready'];
  const [r] = await pool.query(
    `UPDATE orders SET status = ?, ${col} = NOW() WHERE order_id = ? AND cafeteria_id = ? AND status IN (?)`,
    [next, req.params.id, req.user.cafeteria_id, allowedFrom]);
  if (!r.affectedRows) throw fail(400, 'This order can no longer be changed');
  res.json({ ok: true });
}));

router.get('/menu', wrap(async (req, res) => {
  const [rows] = await pool.query(`
    SELECT item_id, name, price, prep_time_min AS prep_time_mins, is_available
    FROM menu_items WHERE cafeteria_id = ? ORDER BY item_id`, [req.user.cafeteria_id]);
  res.json(rows.map((r) => ({ ...r, is_available: !!r.is_available })));
}));

router.post('/menu/:itemId', wrap(async (req, res) => {
  const { price, prep_time_mins, is_available } = req.body;
  const sets = [], vals = [];
  if (price !== undefined) {
    if (!(Number(price) >= 0)) throw fail(400, 'Invalid price');
    sets.push('price = ?'); vals.push(Number(price));
  }
  if (prep_time_mins !== undefined) {
    const p = Number(prep_time_mins);
    if (!Number.isInteger(p) || p < 1) throw fail(400, 'Invalid prep time');
    sets.push('prep_time_min = ?'); vals.push(p);
  }
  if (is_available !== undefined) { sets.push('is_available = ?'); vals.push(is_available ? 1 : 0); }
  if (!sets.length) throw fail(400, 'Nothing to update');
  const [r] = await pool.query(
    `UPDATE menu_items SET ${sets.join(', ')} WHERE item_id = ? AND cafeteria_id = ?`,
    [...vals, req.params.itemId, req.user.cafeteria_id]);
  if (!r.affectedRows) throw fail(404, 'Item not found');
  res.json({ ok: true });
}));

const DEFAULT_DISH_IMAGE = 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=600&q=80';

router.post('/menu', wrap(async (req, res) => {
  const name = String(req.body.name || '').trim();
  const description = String(req.body.description || '').trim() || null;
  const price = Number(req.body.price);
  const prep = Number(req.body.prep_time_mins);
  const image_url = String(req.body.image_url || '').trim() || DEFAULT_DISH_IMAGE;

  if (!name) throw fail(400, 'Enter a dish name');
  if (!(price >= 0)) throw fail(400, 'Enter a valid price');
  if (!Number.isInteger(prep) || prep < 1) throw fail(400, 'Enter a valid prep time');

  const [r] = await pool.query(
    `INSERT INTO menu_items (cafeteria_id, name, description, price, prep_time_min, image_url, is_available)
     VALUES (?, ?, ?, ?, ?, ?, 1)`,
    [req.user.cafeteria_id, name, description, price, prep, image_url]);

  res.status(201).json({
    item_id: r.insertId,
    name,
    price,
    prep_time_mins: prep,
    image_url,
    is_available: true
  });
}));

module.exports = router;