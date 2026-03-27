const express = require('express');
const router = express.Router();
const db = require('../config/db');

router.get('/', async (req, res) => {
  try {
    const [[{ totalMembers }]] = await db.query("SELECT COUNT(*) AS totalMembers FROM members WHERE status='Active'");
    const [[{ totalTrainers }]] = await db.query("SELECT COUNT(*) AS totalTrainers FROM trainers WHERE is_active=1");
    const [[{ monthlyRevenue }]] = await db.query("SELECT COALESCE(SUM(amount),0) AS monthlyRevenue FROM payments WHERE status='Success' AND MONTH(payment_date)=MONTH(CURDATE()) AND YEAR(payment_date)=YEAR(CURDATE())");
    const [[{ todayVisits }]] = await db.query("SELECT COUNT(*) AS todayVisits FROM attendance WHERE DATE(check_in)=CURDATE()");
    const [[{ equipmentNeedingRepair }]] = await db.query("SELECT COUNT(*) AS equipmentNeedingRepair FROM equipment WHERE condition_status IN ('Needs Repair','Out of Service')");
    const [[{ expiringCount }]] = await db.query("SELECT COUNT(*) AS expiringCount FROM v_expiring_memberships");

    const [recentMembers] = await db.query("SELECT first_name, last_name, email, join_date, status FROM members ORDER BY created_at DESC LIMIT 5");
    const [recentPayments] = await db.query(`
      SELECT p.amount, p.payment_type, p.payment_method, p.payment_date,
             CONCAT(m.first_name,' ',m.last_name) AS member_name
      FROM payments p JOIN members m ON p.member_id=m.member_id
      ORDER BY p.payment_date DESC LIMIT 5`);
    const [upcomingSessions] = await db.query(`
      SELECT ws.session_date, ws.session_time, ws.session_type, ws.status,
             CONCAT(m.first_name,' ',m.last_name) AS member_name,
             CONCAT(t.first_name,' ',t.last_name) AS trainer_name
      FROM workout_sessions ws
      JOIN members m ON ws.member_id=m.member_id
      JOIN trainers t ON ws.trainer_id=t.trainer_id
      WHERE ws.session_date >= CURDATE()
      ORDER BY ws.session_date, ws.session_time LIMIT 5`);

    res.render('dashboard/index', {
      totalMembers, totalTrainers, monthlyRevenue, todayVisits,
      equipmentNeedingRepair, expiringCount,
      recentMembers, recentPayments, upcomingSessions
    });
  } catch (err) {
    console.error(err);
    res.render('dashboard/index', {
      totalMembers:0, totalTrainers:0, monthlyRevenue:0, todayVisits:0,
      equipmentNeedingRepair:0, expiringCount:0,
      recentMembers:[], recentPayments:[], upcomingSessions:[]
    });
  }
});

module.exports = router;
