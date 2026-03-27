# 🔥 IRONFORGE — Gym Management System
## Complete Setup Guide for Beginners

---

## WHAT YOU'RE BUILDING

A full web-based Gym Management System with:
- MySQL database (DDL, DML, Views, Triggers, Constraints, Joins)
- Node.js + Express.js backend
- EJS templating for HTML pages
- Dark/Red themed professional UI

---

## STEP 1 — INSTALL THE TOOLS

You need 4 things installed. Do these one by one.

### 1A. Install Node.js
1. Go to: https://nodejs.org
2. Download the **LTS** version (the recommended one)
3. Run the installer — keep clicking Next, use default settings
4. When done, open Command Prompt (press Windows+R, type `cmd`, press Enter)
5. Type this and press Enter to confirm it worked:
   ```
   node --version
   ```
   You should see something like: `v20.11.0`

### 1B. Install MySQL
1. Go to: https://dev.mysql.com/downloads/installer/
2. Download **MySQL Installer for Windows** (the larger ~450MB one)
3. Run the installer
4. Choose **"Developer Default"** setup type → Next → Execute
5. During configuration:
   - Type & Networking: leave defaults, click Next
   - Authentication: choose **"Use Strong Password Encryption"** → Next
   - **Set a root password** — WRITE THIS DOWN! e.g. `Admin@1234`
   - Keep clicking Next → Execute → Finish
6. MySQL Workbench will also be installed (you'll use it later)

### 1C. Install VS Code
1. Go to: https://code.visualstudio.com
2. Download and install it

### 1D. Install Git (optional but recommended)
1. Go to: https://git-scm.com
2. Download and install with default settings

---

## STEP 2 — SET UP THE PROJECT

### 2A. Copy the project folder
1. Copy the `gym-management` folder to a location like `C:\Projects\gym-management`
2. Open VS Code
3. Click **File → Open Folder** → select the `gym-management` folder

### 2B. Open the Terminal in VS Code
- Press **Ctrl + `** (backtick key, top-left of keyboard)
- A terminal panel opens at the bottom

### 2C. Install project dependencies
In the terminal, type:
```
npm install
```
Wait for it to finish. This downloads all required packages.

---

## STEP 3 — SET UP THE DATABASE

### 3A. Open MySQL Workbench
1. Search for "MySQL Workbench" in the Start menu and open it
2. Click on the **Local instance MySQL** connection (or set up a new one)
3. Enter your root password when prompted

### 3B. Run the database script
1. In MySQL Workbench, click **File → Open SQL Script**
2. Navigate to your project folder and select `database.sql`
3. Click the **⚡ Execute** button (or press Ctrl+Shift+Enter)
4. Wait for it to complete — you'll see green checkmarks in the output panel
5. On the left sidebar, you should now see `gym_management` under Schemas

### 3C. Verify the data
In MySQL Workbench, run this to check:
```sql
USE gym_management;
SELECT COUNT(*) FROM members;   -- Should show 55
SELECT COUNT(*) FROM equipment; -- Should show 52
```

---

## STEP 4 — CONFIGURE THE APP

### 4A. Update database password
1. In VS Code, open `config/db.js`
2. Find this line:
   ```javascript
   password: 'your_mysql_password',
   ```
3. Replace `your_mysql_password` with the password you set in Step 1B
4. Save the file (Ctrl+S)

---

## STEP 5 — RUN THE APP

In the VS Code terminal, type:
```
npm start
```

You should see:
```
🔥 IRONFORGE GYM MANAGEMENT SYSTEM
🌐 Server running at http://localhost:3000
```

### Open the website
1. Open any browser (Chrome, Edge, Firefox)
2. Go to: **http://localhost:3000**
3. You'll see the login page!

### Login credentials
- **Username:** `admin`
- **Password:** `Admin@1234`

---

## STEP 6 — USING THE SYSTEM

| Page | URL | What it does |
|------|-----|--------------|
| Dashboard | /dashboard | Overview stats, recent activity |
| Members | /members | Add/Edit/View all gym members |
| Trainers | /trainers | Manage coaching staff |
| Plans | /plans | Membership packages |
| Equipment | /equipment | Gym assets & maintenance |
| Attendance | /attendance | Daily check-in/check-out |
| Payments | /payments | Record financial transactions |
| Reports | /reports | Analytics, views, audit log |

---

## DATABASE CONCEPTS USED (for your report)

### DDL (Data Definition Language)
- `CREATE TABLE` for all 8 tables (members, trainers, equipment, etc.)
- `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, `CHECK` constraints

### DML (Data Manipulation Language)
- `INSERT` — Adding members, payments, attendance records via web forms
- `UPDATE` — Editing member profiles, equipment status
- `DELETE` — Removing equipment, deactivating members

### Multi-Table Relationships
- members ↔ membership_plans (many-to-one)
- members ↔ trainers (many-to-one)
- workout_sessions ↔ members + trainers (many-to-many via session table)
- payments ↔ members (many-to-one)
- attendance ↔ members (many-to-one)

### JOIN Operations (used in dashboard and reports)
```sql
SELECT m.first_name, p.plan_name, t.first_name AS trainer
FROM members m
LEFT JOIN membership_plans p ON m.plan_id = p.plan_id
LEFT JOIN trainers t ON m.assigned_trainer = t.trainer_id;
```

### Aggregate Functions (used in Reports page)
- `COUNT()` — Total members, sessions
- `SUM()` — Total revenue
- `AVG()` — Average attendance duration
- `MAX()` — Last visit date
- `GROUP BY` — Revenue by month, members by plan

### Views (5 views created)
- `v_active_members` — Active member details with joins
- `v_member_attendance_summary` — Visit counts and averages
- `v_revenue_summary` — Monthly revenue breakdown
- `v_trainer_workload` — Trainer session statistics
- `v_expiring_memberships` — Memberships expiring in 30 days

### Triggers (5 triggers created)
- `trg_member_status_change` — Logs status changes automatically
- `trg_member_insert_log` — Logs new member registrations
- `trg_calc_duration` — Auto-calculates checkout duration
- `trg_prevent_active_member_delete` — Prevents accidental deletion
- `trg_payment_log` — Logs all payment events

### Integrity Constraints
- `CHECK (duration_months > 0)` — Plans must have positive duration
- `CHECK (price >= 0)` — No negative prices
- `CHECK (end_date > start_date)` — Valid membership dates
- `CHECK (check_out > check_in)` — Valid attendance times
- `CHECK (date_of_birth < CURDATE())` — Valid age
- `FOREIGN KEY ... ON DELETE CASCADE` — Referential integrity
- `UNIQUE` on emails — No duplicate accounts

---

## TROUBLESHOOTING

**"Cannot connect to database"**
→ Make sure MySQL service is running. Press Win+R, type `services.msc`, find MySQL80 and start it.

**"npm: command not found"**
→ Node.js isn't installed properly. Reinstall from nodejs.org and restart your computer.

**"Port 3000 already in use"**
→ Something else is on port 3000. In server.js, change `3000` to `3001`.

**Login doesn't work**
→ Make sure you ran the full `database.sql` script in MySQL Workbench. The admin user is created at the bottom of the file.

**"Access denied for user root"**
→ Check the password in `config/db.js` matches what you set during MySQL installation.

---

## PROJECT FILE STRUCTURE

```
gym-management/
├── server.js              ← Main server file (entry point)
├── package.json           ← Project config & dependencies
├── database.sql           ← Full MySQL database setup
├── config/
│   └── db.js              ← Database connection config
├── routes/
│   ├── auth.js            ← Login/logout
│   ├── dashboard.js       ← Dashboard stats
│   ├── members.js         ← Member CRUD
│   ├── trainers.js        ← Trainer CRUD
│   ├── plans.js           ← Plans CRUD
│   ├── equipment.js       ← Equipment CRUD
│   ├── attendance.js      ← Check-in/out
│   ├── payments.js        ← Payment recording
│   └── reports.js         ← Reports & analytics
├── views/
│   ├── auth/login.ejs     ← Login page
│   ├── dashboard/index.ejs
│   ├── members/           ← index, add, edit
│   ├── trainers/          ← index, add, edit
│   ├── plans/             ← index, add, edit
│   ├── equipment/         ← index, add, edit
│   ├── attendance/index.ejs
│   ├── payments/index.ejs
│   ├── reports/index.ejs
│   └── partials/          ← header.ejs, footer.ejs
└── public/
    ├── css/style.css      ← All styles
    └── js/main.js         ← Client JS
```
