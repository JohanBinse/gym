const express = require('express');
const router = express.Router();
const db = require('../config/db');

router.get('/', async (req, res) => {
  try {
    // Revenue by month (last 6 months)
    const [revenueByMonth] = await db.query(`
      SELECT DATE_FORMAT(payment_date,'%b %Y') AS month,
             SUM(amount) AS total, COUNT(*) AS txn_count
      FROM payments WHERE status='Success' AND payment_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
      GROUP BY DATE_FORMAT(payment_date,'%Y-%m') ORDER BY DATE_FORMAT(payment_date,'%Y-%m')`);

    // Members by plan
    const [membersByPlan] = await db.query(`
      SELECT p.plan_name, COUNT(m.member_id) AS count, p.price
      FROM membership_plans p LEFT JOIN members m ON p.plan_id=m.plan_id AND m.status='Active'
      GROUP BY p.plan_id ORDER BY count DESC`);

    // Attendance summary from view
    const [attendanceSummary] = await db.query(`
      SELECT * FROM v_member_attendance_summary ORDER BY total_visits DESC LIMIT 10`);

    // Trainer workload from view
    const [trainerWorkload] = await db.query('SELECT * FROM v_trainer_workload ORDER BY assigned_members DESC');

    // Expiring memberships from view
    const [expiringMemberships] = await db.query('SELECT * FROM v_expiring_memberships');

    // Revenue by type
    const [revenueByType] = await db.query(`
      SELECT payment_type, SUM(amount) AS total, COUNT(*) AS count
      FROM payments WHERE status='Success' GROUP BY payment_type ORDER BY total DESC`);

    // Gender distribution
    const [genderDist] = await db.query(`
      SELECT gender, COUNT(*) AS count FROM members WHERE status='Active' GROUP BY gender`);

    // Audit log
    const [auditLog] = await db.query(`
      SELECT l.*, CONCAT(m.first_name,' ',m.last_name) AS member_name
      FROM member_audit_log l LEFT JOIN members m ON l.member_id=m.member_id
      ORDER BY l.action_time DESC LIMIT 20`);

    res.render('reports/index', {
      revenueByMonth, membersByPlan, attendanceSummary,
      trainerWorkload, expiringMemberships, revenueByType, genderDist, auditLog
    });
  } catch (err) {
    console.error(err);
    res.redirect('/dashboard');
  }
});

module.exports = router;
