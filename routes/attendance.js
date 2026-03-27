const express = require('express');
const router = express.Router();
const db = require('../config/db');

router.get('/', async (req, res) => {
  const date = req.query.date || new Date().toISOString().split('T')[0];
  const [records] = await db.query(`
    SELECT a.*, CONCAT(m.first_name,' ',m.last_name) AS member_name, m.email
    FROM attendance a JOIN members m ON a.member_id=m.member_id
    WHERE DATE(a.check_in)=? ORDER BY a.check_in DESC`, [date]);
  const [members] = await db.query("SELECT member_id, CONCAT(first_name,' ',last_name) AS name FROM members WHERE status='Active' ORDER BY first_name");
  res.render('attendance/index', { records, members, date });
});

router.post('/checkin', async (req, res) => {
  const { member_id } = req.body;
  try {
    // Check if already checked in today without checkout
    const [open] = await db.query("SELECT * FROM attendance WHERE member_id=? AND DATE(check_in)=CURDATE() AND check_out IS NULL", [member_id]);
    if (open.length) { req.flash('error','Member already checked in. Please check out first.'); return res.redirect('/attendance'); }
    await db.query('INSERT INTO attendance (member_id, check_in) VALUES (?,NOW())', [member_id]);
    req.flash('success','Check-in recorded!'); res.redirect('/attendance');
  } catch (err) { req.flash('error',err.message); res.redirect('/attendance'); }
});

router.post('/checkout/:id', async (req, res) => {
  try {
    await db.query('UPDATE attendance SET check_out=NOW() WHERE attendance_id=?', [req.params.id]);
    req.flash('success','Check-out recorded!'); res.redirect('/attendance');
  } catch (err) { req.flash('error',err.message); res.redirect('/attendance'); }
});

module.exports = router;
