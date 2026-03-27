const express = require('express');
const router = express.Router();
const db = require('../config/db');

router.get('/', async (req, res) => {
  try {
    const category = req.query.category || '';
    let q = 'SELECT * FROM equipment WHERE 1=1';
    const p = [];
    if (category) { q += ' AND category=?'; p.push(category); }
    q += ' ORDER BY category, name';
    const [equipment] = await db.query(q, p);
    const [categories] = await db.query('SELECT DISTINCT category FROM equipment ORDER BY category');
    res.render('equipment/index', { equipment, categories, category });
  } catch (err) { console.error(err); res.redirect('/dashboard'); }
});

router.get('/add', (req, res) => res.render('equipment/add'));

router.post('/', async (req, res) => {
  const { name, category, brand, purchase_date, purchase_price, condition_status, last_maintenance_date, next_maintenance_date, notes } = req.body;
  try {
    await db.query(
      'INSERT INTO equipment (name,category,brand,purchase_date,purchase_price,condition_status,last_maintenance_date,next_maintenance_date,notes) VALUES (?,?,?,?,?,?,?,?,?)',
      [name, category, brand, purchase_date || null, purchase_price || null, condition_status, last_maintenance_date || null, next_maintenance_date || null, notes]
    );
    req.flash('success', 'Equipment added!');
    res.redirect('/equipment');
  } catch (err) { req.flash('error', err.message); res.redirect('/equipment/add'); }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM equipment WHERE equipment_id=?', [req.params.id]);
    if (!rows.length) return res.redirect('/equipment');
    res.render('equipment/edit', { item: rows[0] });
  } catch (err) { console.error(err); res.redirect('/equipment'); }
});

router.put('/:id', async (req, res) => {
  const { name, category, brand, purchase_date, purchase_price, condition_status, last_maintenance_date, next_maintenance_date, notes } = req.body;
  try {
    await db.query(
      'UPDATE equipment SET name=?,category=?,brand=?,purchase_date=?,purchase_price=?,condition_status=?,last_maintenance_date=?,next_maintenance_date=?,notes=? WHERE equipment_id=?',
      [name, category, brand, purchase_date || null, purchase_price || null, condition_status, last_maintenance_date || null, next_maintenance_date || null, notes, req.params.id]
    );
    req.flash('success', 'Equipment updated!');
    res.redirect('/equipment');
  } catch (err) { req.flash('error', err.message); res.redirect(`/equipment/${req.params.id}/edit`); }
});

router.delete('/:id', async (req, res) => {
  try {
    await db.query('DELETE FROM equipment WHERE equipment_id=?', [req.params.id]);
    req.flash('success', 'Equipment removed.');
  } catch (err) { req.flash('error', err.message); }
  res.redirect('/equipment');
});

module.exports = router;
