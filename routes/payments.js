const express = require('express');
const router = express.Router();
const db = require('../config/db');

router.get('/', async (req, res) => {
  const [payments] = await db.query(`
    SELECT p.*, CONCAT(m.first_name,' ',m.last_name) AS member_name
    FROM payments p JOIN members m ON p.member_id=m.member_id
    ORDER BY p.payment_date DESC LIMIT 100`);
  const [members] = await db.query("SELECT member_id, CONCAT(first_name,' ',last_name) AS name FROM members WHERE status='Active' ORDER BY first_name");
  res.render('payments/index', { payments, members });
});

router.post('/', async (req, res) => {
  const { member_id, amount, payment_type, payment_method, reference_number, description } = req.body;
  try {
    await db.query(
      'INSERT INTO payments (member_id,amount,payment_date,payment_type,payment_method,reference_number,description) VALUES (?,?,NOW(),?,?,?,?)',
      [member_id,amount,payment_type,payment_method,reference_number,description]
    );
    req.flash('success',`Payment of ₹${amount} recorded!`); res.redirect('/payments');
  } catch (err) { req.flash('error',err.message); res.redirect('/payments'); }
});

module.exports = router;
