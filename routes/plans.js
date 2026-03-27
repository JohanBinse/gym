const express = require('express');
const router = express.Router();
const db = require('../config/db');

router.get('/', async (req, res) => {
  try {
    const [plans] = await db.query('SELECT p.*, COUNT(m.member_id) AS member_count FROM membership_plans p LEFT JOIN members m ON p.plan_id=m.plan_id GROUP BY p.plan_id ORDER BY p.price');
    res.render('plans/index', { plans });
  } catch (err) { console.error(err); res.redirect('/dashboard'); }
});

router.get('/add', (req, res) => res.render('plans/add'));

router.post('/', async (req, res) => {
  const { plan_name, duration_months, price, description } = req.body;
  try {
    await db.query('INSERT INTO membership_plans (plan_name,duration_months,price,description) VALUES (?,?,?,?)', [plan_name, duration_months, price, description]);
    req.flash('success', 'Plan added!');
    res.redirect('/plans');
  } catch (err) { req.flash('error', err.message); res.redirect('/plans/add'); }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM membership_plans WHERE plan_id=?', [req.params.id]);
    if (!rows.length) return res.redirect('/plans');
    res.render('plans/edit', { plan: rows[0] });
  } catch (err) { console.error(err); res.redirect('/plans'); }
});

router.put('/:id', async (req, res) => {
  const { plan_name, duration_months, price, description, is_active } = req.body;
  try {
    await db.query('UPDATE membership_plans SET plan_name=?,duration_months=?,price=?,description=?,is_active=? WHERE plan_id=?',
      [plan_name, duration_months, price, description, is_active ? 1 : 0, req.params.id]);
    req.flash('success', 'Plan updated!');
    res.redirect('/plans');
  } catch (err) { req.flash('error', err.message); res.redirect(`/plans/${req.params.id}/edit`); }
});

module.exports = router;
