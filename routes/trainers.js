// TRAINERS
const express = require('express');
const router = express.Router();
const db = require('../config/db');

router.get('/', async (req, res) => {
  try {
    const [trainers] = await db.query('SELECT * FROM v_trainer_workload ORDER BY trainer_name');
    res.render('trainers/index', { trainers });
  } catch (err) { console.error(err); res.redirect('/dashboard'); }
});

router.get('/add', (req, res) => res.render('trainers/add'));

router.post('/', async (req, res) => {
  const { first_name, last_name, email, phone, specialization, experience_years, salary, hire_date } = req.body;
  try {
    await db.query(
      'INSERT INTO trainers (first_name,last_name,email,phone,specialization,experience_years,salary,hire_date) VALUES (?,?,?,?,?,?,?,?)',
      [first_name, last_name, email, phone, specialization, experience_years || null, salary || null, hire_date]
    );
    req.flash('success', 'Trainer added!');
    res.redirect('/trainers');
  } catch (err) { req.flash('error', err.message); res.redirect('/trainers/add'); }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM trainers WHERE trainer_id=?', [req.params.id]);
    if (!rows.length) return res.redirect('/trainers');
    res.render('trainers/edit', { trainer: rows[0] });
  } catch (err) { console.error(err); res.redirect('/trainers'); }
});

router.put('/:id', async (req, res) => {
  const { first_name, last_name, email, phone, specialization, experience_years, salary, hire_date, is_active } = req.body;
  try {
    await db.query(
      'UPDATE trainers SET first_name=?,last_name=?,email=?,phone=?,specialization=?,experience_years=?,salary=?,hire_date=?,is_active=? WHERE trainer_id=?',
      [first_name, last_name, email, phone, specialization, experience_years || null, salary || null, hire_date, is_active ? 1 : 0, req.params.id]
    );
    req.flash('success', 'Trainer updated!');
    res.redirect('/trainers');
  } catch (err) { req.flash('error', err.message); res.redirect(`/trainers/${req.params.id}/edit`); }
});

module.exports = router;
