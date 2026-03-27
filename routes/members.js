const express = require('express');
const router = express.Router();
const db = require('../config/db');

// GET all members
router.get('/', async (req, res) => {
  try {
    const search = req.query.search || '';
    const status = req.query.status || '';
    let query = `
      SELECT m.*, CONCAT(t.first_name,' ',t.last_name) AS trainer_name, p.plan_name,
             TIMESTAMPDIFF(YEAR, m.date_of_birth, CURDATE()) AS age
      FROM members m
      LEFT JOIN trainers t ON m.assigned_trainer=t.trainer_id
      LEFT JOIN membership_plans p ON m.plan_id=p.plan_id
      WHERE 1=1`;
    const params = [];
    if (search) { query += ` AND (m.first_name LIKE ? OR m.last_name LIKE ? OR m.email LIKE ?)`; params.push(`%${search}%`,`%${search}%`,`%${search}%`); }
    if (status) { query += ` AND m.status=?`; params.push(status); }
    query += ' ORDER BY m.created_at DESC';
    const [members] = await db.query(query, params);
    const [trainers] = await db.query("SELECT trainer_id, CONCAT(first_name,' ',last_name) AS name FROM trainers WHERE is_active=1");
    const [plans] = await db.query("SELECT * FROM membership_plans WHERE is_active=1");
    res.render('members/index', { members, trainers, plans, search, status });
  } catch (err) { console.error(err); res.redirect('/dashboard'); }
});

// GET add form
router.get('/add', async (req, res) => {
  try {
    const [trainers] = await db.query("SELECT trainer_id, CONCAT(first_name,' ',last_name) AS name FROM trainers WHERE is_active=1");
    const [plans] = await db.query("SELECT * FROM membership_plans WHERE is_active=1");
    res.render('members/add', { trainers, plans });
  } catch (err) { console.error(err); res.redirect('/members'); }
});

// POST add member
router.post('/', async (req, res) => {
  const { first_name, last_name, email, phone, date_of_birth, gender, address, plan_id, assigned_trainer, emergency_contact, emergency_phone } = req.body;
  try {
    await db.query(
      `INSERT INTO members (first_name,last_name,email,phone,date_of_birth,gender,address,join_date,plan_id,assigned_trainer,emergency_contact,emergency_phone)
       VALUES (?,?,?,?,?,?,?,CURDATE(),?,?,?,?)`,
      [first_name,last_name,email,phone,date_of_birth,gender,address,plan_id||null,assigned_trainer||null,emergency_contact,emergency_phone]
    );
    req.flash('success', `Member ${first_name} ${last_name} added successfully!`);
    res.redirect('/members');
  } catch (err) {
    console.error(err);
    req.flash('error', 'Error adding member: ' + err.message);
    res.redirect('/members/add');
  }
});

// GET edit form
router.get('/:id/edit', async (req, res) => {
  const [rows] = await db.query('SELECT * FROM members WHERE member_id=?', [req.params.id]);
  if (!rows.length) return res.redirect('/members');
  const [trainers] = await db.query("SELECT trainer_id, CONCAT(first_name,' ',last_name) AS name FROM trainers WHERE is_active=1");
  const [plans] = await db.query("SELECT * FROM membership_plans WHERE is_active=1");
  res.render('members/edit', { member: rows[0], trainers, plans });
});

// PUT update member
router.put('/:id', async (req, res) => {
  const { first_name, last_name, email, phone, date_of_birth, gender, address, status, plan_id, assigned_trainer, emergency_contact, emergency_phone } = req.body;
  try {
    await db.query(
      `UPDATE members SET first_name=?,last_name=?,email=?,phone=?,date_of_birth=?,gender=?,address=?,status=?,plan_id=?,assigned_trainer=?,emergency_contact=?,emergency_phone=? WHERE member_id=?`,
      [first_name,last_name,email,phone,date_of_birth,gender,address,status,plan_id||null,assigned_trainer||null,emergency_contact,emergency_phone,req.params.id]
    );
    req.flash('success', 'Member updated successfully!');
    res.redirect('/members');
  } catch (err) {
    console.error(err);
    req.flash('error', 'Error updating: ' + err.message);
    res.redirect(`/members/${req.params.id}/edit`);
  }
});

// DELETE member
router.delete('/:id', async (req, res) => {
  try {
    await db.query("UPDATE members SET status='Inactive' WHERE member_id=?", [req.params.id]);
    req.flash('success', 'Member deactivated.');
    res.redirect('/members');
  } catch (err) {
    req.flash('error', 'Error: ' + err.message);
    res.redirect('/members');
  }
});

module.exports = router;
