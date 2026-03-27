const express = require('express');
const session = require('express-session');
const flash = require('connect-flash');
const methodOverride = require('method-override');
const path = require('path');

const app = express();

// View engine
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));

// Middleware
app.use(express.urlencoded({ extended: true }));
app.use(express.json());
app.use(methodOverride('_method'));
app.use(express.static(path.join(__dirname, 'public')));

app.use(session({
  secret: process.env.SESSION_SECRET || 'ironforge-gym-secret-2024',
  resave: false,
  saveUninitialized: false,
  cookie: { maxAge: 3600000 } // 1 hour
}));

app.use(flash());

// Global vars middleware
app.use((req, res, next) => {
  res.locals.success = req.flash('success');
  res.locals.error = req.flash('error');
  res.locals.user = req.session.user || null;
  next();
});

// Auth middleware
function requireAuth(req, res, next) {
  if (req.session.user) return next();
  req.flash('error', 'Please login to access the dashboard.');
  res.redirect('/login');
}

// Routes
const authRoutes = require('./routes/auth');
const dashboardRoutes = require('./routes/dashboard');
const membersRoutes = require('./routes/members');
const trainersRoutes = require('./routes/trainers');
const plansRoutes = require('./routes/plans');
const equipmentRoutes = require('./routes/equipment');
const attendanceRoutes = require('./routes/attendance');
const paymentsRoutes = require('./routes/payments');
const reportsRoutes = require('./routes/reports');

app.use('/', authRoutes);
app.use('/dashboard', requireAuth, dashboardRoutes);
app.use('/members', requireAuth, membersRoutes);
app.use('/trainers', requireAuth, trainersRoutes);
app.use('/plans', requireAuth, plansRoutes);
app.use('/equipment', requireAuth, equipmentRoutes);
app.use('/attendance', requireAuth, attendanceRoutes);
app.use('/payments', requireAuth, paymentsRoutes);
app.use('/reports', requireAuth, reportsRoutes);

// Root redirect
app.get('/', (req, res) => {
  if (req.session.user) return res.redirect('/dashboard');
  res.redirect('/login');
});

// 404 handler
app.use((req, res) => {
  res.status(404).redirect('/dashboard');
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`\n🔥 IRONFORGE GYM MANAGEMENT SYSTEM`);
  console.log(`🌐 Server running at http://localhost:${PORT}\n`);
});
