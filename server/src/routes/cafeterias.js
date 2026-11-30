const express = require('express');
const { pool } = require('../config/db');
const { requireAuth, wrap, fail } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth());

const EXTRA_WAIT = { normal: 0, busy: 5, very_busy: 10 };
const fmt = (t) => {                       // '10:00:00' -> '10:00 AM'
  const [h, m] = t.split(':').map(Number);
  return `${h % 12 || 12}:${String(m).padStart(2, '0')} ${h >= 12 ? 'PM' : 'AM'}`;
};

// Creates today's 30-minute slots (opening to closing time) if they don't exist yet
async function ensureTodaySlots(cafeteriaId) {
  const [[c]] = await pool.query(
    'SELECT opens_at, closes_at, default_slot_limit FROM cafeterias WHERE cafeteria_id = ?', [cafeteriaId]);
  if (!c) return;
  const toMin = (t) => { const [h, m] = t.split(':').map(Number); return h * 60 + m; };
  const toTime = (min) => `${String(Math.floor(min / 60)).padStart(2, '0')}:${String(min % 60).padStart(2, '0')}:00`;
  const rows = [];
  for (let m = toMin(c.opens_at); m + 30 <= toMin(c.closes_at); m += 30) rows.push([m, m + 30]);
  if (!rows.length) return;
  const placeholders = rows.map(() => '(?, TIMESTAMP(CURDATE(), ?), TIMESTAMP(CURDATE(), ?), ?)').join(', ');
  const params = rows.flatMap(([a, b]) => [cafeteriaId, toTime(a), toTime(b), c.default_slot_limit]);
  await pool.query(
    `INSERT IGNORE INTO pickup_slots (cafeteria_id, slot_start, slot_end, capacity) VALUES ${placeholders}`, params);
}

async function getCafes(id) {
  const [rows] = await pool.query(`
    SELECT c.cafeteria_id AS id, c.name, c.location, c.is_open, c.busy_level, c.opens_at,
      (SELECT COUNT(*) FROM orders o WHERE o.cafeteria_id = c.cafeteria_id
         AND o.status IN ('placed','preparing')) AS queue_count,
      (SELECT COALESCE(ROUND(AVG(m.prep_time_min)), 10) FROM menu_items m
         WHERE m.cafeteria_id = c.cafeteria_id) AS base_wait,
      (SELECT DATE_FORMAT(MIN(s.slot_start), '%l:%i %p') FROM pickup_slots s
         WHERE s.cafeteria_id = c.cafeteria_id AND s.booked_count < s.capacity
           AND s.slot_start > NOW()) AS next_slot
    FROM cafeterias c ${id ? 'WHERE c.cafeteria_id = ?' : ''}
    ORDER BY c.cafeteria_id`, id ? [id] : []);
  return rows.map((r) => ({
    id: r.id, name: r.name, location: r.location,
    isOpen: !!r.is_open, kitchenStatus: r.busy_level,
    baseWait: Number(r.base_wait), extraWait: EXTRA_WAIT[r.busy_level],
    nextSlot: r.next_slot || '–', queueCount: r.queue_count,
    opensAt: `Opens at ${fmt(r.opens_at)}`,
  }));
}

router.get('/', wrap(async (req, res) => {
  const [ids] = await pool.query('SELECT cafeteria_id FROM cafeterias');
  for (const { cafeteria_id } of ids) await ensureTodaySlots(cafeteria_id);
  res.json(await getCafes());
}));

router.get('/:id', wrap(async (req, res) => {
  await ensureTodaySlots(req.params.id);
  const [cafe] = await getCafes(req.params.id);
  if (!cafe) throw fail(404, 'Cafeteria not found');
  res.json(cafe);
}));

router.get('/:id/menu', wrap(async (req, res) => {
  const [rows] = await pool.query(`
    SELECT item_id, name, description, price, prep_time_min AS prep_time_mins, image_url, is_available
    FROM menu_items WHERE cafeteria_id = ? ORDER BY item_id`, [req.params.id]);
  res.json(rows.map((r) => ({ ...r, is_available: !!r.is_available })));
}));

// ?prep=12 -> also returns the "cooking starts" time for that prep time
router.get('/:id/slots', wrap(async (req, res) => {
  await ensureTodaySlots(req.params.id);
  const prep = Number(req.query.prep) || 0;
  const [rows] = await pool.query(`
    SELECT slot_id,
      DATE_FORMAT(slot_start, '%l:%i %p') AS slot,
      DATE_FORMAT(slot_start, '%l:%i %p') AS ready,
      DATE_FORMAT(DATE_SUB(slot_start, INTERVAL ? MINUTE), '%l:%i %p') AS cook,
      (booked_count >= capacity) AS is_full
    FROM pickup_slots WHERE cafeteria_id = ? AND slot_start > NOW()
    ORDER BY slot_start`, [prep, req.params.id]);
  res.json(rows.map((r) => ({ ...r, is_full: !!r.is_full })));
}));

module.exports = router;