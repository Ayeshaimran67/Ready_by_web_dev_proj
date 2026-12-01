const express = require('express');
const { pool, withTransaction } = require('../config/db');
const { requireAuth, wrap, fail } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth(['student']));

async function loadOrders(where, params) {
  const [orders] = await pool.query(`
    SELECT o.order_id, o.order_number, o.cafeteria_id, c.name AS cafeteria_name,
      o.status, o.total AS total_amount,
      DATE_FORMAT(s.slot_start, '%l:%i %p') AS pickup_time,
      DATE_FORMAT(o.estimated_ready_time, '%l:%i %p') AS estimated_ready,
      DATE_FORMAT(o.start_cooking_at, '%l:%i %p') AS cooking_starts
    FROM orders o
    JOIN cafeterias c ON c.cafeteria_id = o.cafeteria_id
    JOIN pickup_slots s ON s.slot_id = o.slot_id
    WHERE ${where}
    ORDER BY o.created_at DESC, o.order_id DESC`, params);
  if (!orders.length) return [];
  const [items] = await pool.query(`
    SELECT oi.order_id, oi.menu_item_id AS item_id, m.name, oi.quantity AS qty, oi.unit_price AS price
    FROM order_items oi JOIN menu_items m ON m.item_id = oi.menu_item_id
    WHERE oi.order_id IN (?)`, [orders.map((o) => o.order_id)]);
  orders.forEach((o) => { o.items = items.filter((i) => i.order_id === o.order_id); });
  return orders;
}

router.get('/', wrap(async (req, res) => {
  res.json(await loadOrders('o.student_id = ?', [req.user.user_id]));
}));

router.get('/:id', wrap(async (req, res) => {
  const [order] = await loadOrders('o.order_id = ? AND o.student_id = ?', [req.params.id, req.user.user_id]);
  // Inside GET /:id in server/src/routes/order.js, right before selecting the order:
  await pool.query(
    `UPDATE orders SET status = 'preparing' 
    WHERE order_id = ? AND student_id = ? AND status = 'placed' AND start_cooking_at <= NOW()`,
  [req.params.id, req.user.user_id]
);
  if (!order) throw fail(404, 'Order not found');
  res.json(order);
}));

router.post('/', wrap(async (req, res) => {
  const { cafeteria_id, slot_id, items } = req.body;
  if (!cafeteria_id || !slot_id || !Array.isArray(items) || !items.length) {
    throw fail(400, 'Missing order details');
  }
  const wanted = new Map();                       // item_id -> qty (merges duplicates)
  for (const i of items) {
    const qty = Number(i.qty), id = Number(i.item_id);
    if (!Number.isInteger(qty) || qty < 1) throw fail(400, 'Invalid quantity');
    wanted.set(id, (wanted.get(id) || 0) + qty);
  }

  const orderId = await withTransaction(async (conn) => {
    const [[cafe]] = await conn.query('SELECT is_open FROM cafeterias WHERE cafeteria_id = ?', [cafeteria_id]);
    if (!cafe) throw fail(404, 'Cafeteria not found');
    if (!cafe.is_open) throw fail(400, 'This cafeteria is closed right now');

    const [menu] = await conn.query(
      'SELECT item_id, price, prep_time_min, is_available FROM menu_items WHERE cafeteria_id = ? AND item_id IN (?)',
      [cafeteria_id, [...wanted.keys()]]);
    if (menu.length !== wanted.size) throw fail(400, 'Some items are not on this menu');
    if (menu.some((m) => !m.is_available)) throw fail(400, 'Some items are sold out');

    const total = menu.reduce((s, m) => s + m.price * wanted.get(m.item_id), 0);
    const prep = Math.max(...menu.map((m) => m.prep_time_min));

    const [[user]] = await conn.query('SELECT credit_balance FROM users WHERE user_id = ? FOR UPDATE', [req.user.user_id]);
    if (user.credit_balance < total) throw fail(400, 'Not enough balance');

    const [[slot]] = await conn.query(
      'SELECT booked_count, capacity FROM pickup_slots WHERE slot_id = ? AND cafeteria_id = ? AND slot_start > NOW() FOR UPDATE',
      [slot_id, cafeteria_id]);
    if (!slot) throw fail(400, 'That pickup slot is no longer available');
    if (slot.booked_count >= slot.capacity) throw fail(400, 'That pickup slot is full');

    const [[{ next }]] = await conn.query(
      'SELECT COALESCE(MAX(order_number), 100) + 1 AS next FROM orders WHERE cafeteria_id = ?', [cafeteria_id]);

    const [ins] = await conn.query(`
      INSERT INTO orders (order_number, student_id, cafeteria_id, slot_id, estimated_ready_time, start_cooking_at, total)
      SELECT ?, ?, ?, slot_id, slot_start, DATE_SUB(slot_start, INTERVAL ? MINUTE), ?
      FROM pickup_slots WHERE slot_id = ?`,
      [next, req.user.user_id, cafeteria_id, prep, total, slot_id]);

    await conn.query(
      'INSERT INTO order_items (order_id, menu_item_id, quantity, unit_price, prep_time_min) VALUES ?',
      [menu.map((m) => [ins.insertId, m.item_id, wanted.get(m.item_id), m.price, m.prep_time_min])]);
    await conn.query('UPDATE pickup_slots SET booked_count = booked_count + 1 WHERE slot_id = ?', [slot_id]);

    const after = user.credit_balance - total;
    await conn.query('UPDATE users SET credit_balance = ? WHERE user_id = ?', [after, req.user.user_id]);
    await conn.query(
      "INSERT INTO transactions (user_id, type, amount, balance_after, order_id) VALUES (?, 'purchase', ?, ?, ?)",
      [req.user.user_id, total, after, ins.insertId]);
    return ins.insertId;
  });
  res.status(201).json({ order_id: orderId });
}));

router.post('/:id/cancel', wrap(async (req, res) => {
  const balance = await withTransaction(async (conn) => {
    const [[o]] = await conn.query(
      'SELECT order_id, status, total, slot_id FROM orders WHERE order_id = ? AND student_id = ? FOR UPDATE',
      [req.params.id, req.user.user_id]);
    if (!o) throw fail(404, 'Order not found');
    if (o.status !== 'placed') throw fail(400, "Cooking has started, so this order can't be cancelled.");

    await conn.query("UPDATE orders SET status = 'cancelled', cancelled_at = NOW() WHERE order_id = ?", [o.order_id]);
    await conn.query('UPDATE pickup_slots SET booked_count = booked_count - 1 WHERE slot_id = ?', [o.slot_id]);
    const [[u]] = await conn.query('SELECT credit_balance FROM users WHERE user_id = ? FOR UPDATE', [req.user.user_id]);
    const after = u.credit_balance + o.total;
    await conn.query('UPDATE users SET credit_balance = ? WHERE user_id = ?', [after, req.user.user_id]);
    await conn.query(
      "INSERT INTO transactions (user_id, type, amount, balance_after, order_id) VALUES (?, 'refund', ?, ?, ?)",
      [req.user.user_id, o.total, after, o.order_id]);
    return after;
  });
  res.json({ balance });
}));
//
// POST /api/orders/:id/demo-start-cooking — simulates clock reaching start_cooking_at (placed -> preparing only)
router.post('/:id/demo-start-cooking', wrap(async (req, res) => {
  const [r] = await pool.query(
    `UPDATE orders 
     SET status = 'preparing', start_cooking_at = NOW() 
     WHERE order_id = ? AND student_id = ? AND status = 'placed'`,
    [req.params.id, req.user.user_id]
  );
  if (!r.affectedRows) {
    throw fail(400, 'Order has already started cooking or cannot be advanced');
  }
  res.json({ ok: true, status: 'preparing' });
}));

module.exports = router;