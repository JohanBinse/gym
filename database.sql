-- ============================================================
--  GYM MANAGEMENT SYSTEM - Full Database Setup
--  Run this file in MySQL Workbench or terminal
-- ============================================================

CREATE DATABASE IF NOT EXISTS gym_management;
USE gym_management;

-- ============================================================
-- DDL: TABLE CREATION
-- ============================================================

CREATE TABLE IF NOT EXISTS admin_users (
  admin_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(100) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS membership_plans (
  plan_id INT AUTO_INCREMENT PRIMARY KEY,
  plan_name VARCHAR(100) NOT NULL UNIQUE,
  duration_months INT NOT NULL CHECK (duration_months > 0),
  price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
  description TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS trainers (
  trainer_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(50) NOT NULL,
  last_name VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  phone VARCHAR(15) NOT NULL,
  specialization VARCHAR(100),
  experience_years INT CHECK (experience_years >= 0),
  salary DECIMAL(10,2) CHECK (salary >= 0),
  hire_date DATE NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS members (
  member_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(50) NOT NULL,
  last_name VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  phone VARCHAR(15) NOT NULL,
  date_of_birth DATE NOT NULL,
  gender ENUM('Male','Female','Other') NOT NULL,
  address TEXT,
  join_date DATE NOT NULL DEFAULT (CURDATE()),
  status ENUM('Active','Inactive','Suspended') DEFAULT 'Active',
  plan_id INT,
  assigned_trainer INT,
  emergency_contact VARCHAR(100),
  emergency_phone VARCHAR(15),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_member_plan FOREIGN KEY (plan_id) REFERENCES membership_plans(plan_id) ON DELETE SET NULL,
  CONSTRAINT fk_member_trainer FOREIGN KEY (assigned_trainer) REFERENCES trainers(trainer_id) ON DELETE SET NULL,
  CONSTRAINT chk_dob CHECK (date_of_birth < CURDATE())
);

CREATE TABLE IF NOT EXISTS memberships (
  membership_id INT AUTO_INCREMENT PRIMARY KEY,
  member_id INT NOT NULL,
  plan_id INT NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  amount_paid DECIMAL(10,2) NOT NULL CHECK (amount_paid >= 0),
  payment_method ENUM('Cash','Card','UPI','Bank Transfer') DEFAULT 'Cash',
  payment_status ENUM('Paid','Pending','Refunded') DEFAULT 'Paid',
  notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_memship_member FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE,
  CONSTRAINT fk_memship_plan FOREIGN KEY (plan_id) REFERENCES membership_plans(plan_id),
  CONSTRAINT chk_dates CHECK (end_date > start_date)
);

CREATE TABLE IF NOT EXISTS equipment (
  equipment_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  category VARCHAR(50) NOT NULL,
  brand VARCHAR(50),
  purchase_date DATE,
  purchase_price DECIMAL(10,2) CHECK (purchase_price >= 0),
  condition_status ENUM('Excellent','Good','Fair','Needs Repair','Out of Service') DEFAULT 'Good',
  last_maintenance_date DATE,
  next_maintenance_date DATE,
  notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS attendance (
  attendance_id INT AUTO_INCREMENT PRIMARY KEY,
  member_id INT NOT NULL,
  check_in DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  check_out DATETIME,
  duration_minutes INT,
  notes VARCHAR(255),
  CONSTRAINT fk_att_member FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE,
  CONSTRAINT chk_checkout CHECK (check_out IS NULL OR check_out > check_in)
);

CREATE TABLE IF NOT EXISTS workout_sessions (
  session_id INT AUTO_INCREMENT PRIMARY KEY,
  trainer_id INT NOT NULL,
  member_id INT NOT NULL,
  session_date DATE NOT NULL,
  session_time TIME NOT NULL,
  duration_minutes INT NOT NULL CHECK (duration_minutes > 0),
  session_type VARCHAR(100) NOT NULL,
  notes TEXT,
  status ENUM('Scheduled','Completed','Cancelled','No-show') DEFAULT 'Scheduled',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sess_trainer FOREIGN KEY (trainer_id) REFERENCES trainers(trainer_id),
  CONSTRAINT fk_sess_member FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  member_id INT NOT NULL,
  amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
  payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  payment_type ENUM('Membership','Personal Training','Locker','Supplement','Other') NOT NULL,
  payment_method ENUM('Cash','Card','UPI','Bank Transfer') DEFAULT 'Cash',
  reference_number VARCHAR(100),
  status ENUM('Success','Failed','Refunded','Pending') DEFAULT 'Success',
  description TEXT,
  CONSTRAINT fk_pay_member FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS member_audit_log (
  log_id INT AUTO_INCREMENT PRIMARY KEY,
  member_id INT,
  action VARCHAR(50) NOT NULL,
  action_detail TEXT,
  action_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- VIEWS
-- ============================================================

CREATE OR REPLACE VIEW v_active_members AS
SELECT 
  m.member_id, m.first_name, m.last_name, m.email, m.phone,
  m.gender, m.status, m.join_date,
  CONCAT(t.first_name,' ',t.last_name) AS trainer_name,
  p.plan_name, p.price AS plan_price,
  TIMESTAMPDIFF(YEAR, m.date_of_birth, CURDATE()) AS age
FROM members m
LEFT JOIN trainers t ON m.assigned_trainer = t.trainer_id
LEFT JOIN membership_plans p ON m.plan_id = p.plan_id
WHERE m.status = 'Active';

CREATE OR REPLACE VIEW v_member_attendance_summary AS
SELECT 
  m.member_id,
  CONCAT(m.first_name,' ',m.last_name) AS member_name,
  COUNT(a.attendance_id) AS total_visits,
  AVG(a.duration_minutes) AS avg_duration_minutes,
  MAX(a.check_in) AS last_visit
FROM members m
LEFT JOIN attendance a ON m.member_id = a.member_id
GROUP BY m.member_id, m.first_name, m.last_name;

CREATE OR REPLACE VIEW v_revenue_summary AS
SELECT 
  DATE_FORMAT(payment_date, '%Y-%m') AS month,
  payment_type,
  COUNT(*) AS transaction_count,
  SUM(amount) AS total_revenue,
  AVG(amount) AS avg_amount
FROM payments
WHERE status = 'Success'
GROUP BY DATE_FORMAT(payment_date, '%Y-%m'), payment_type;

CREATE OR REPLACE VIEW v_trainer_workload AS
SELECT 
  t.trainer_id,
  CONCAT(t.first_name,' ',t.last_name) AS trainer_name,
  t.specialization,
  COUNT(DISTINCT m.member_id) AS assigned_members,
  COUNT(ws.session_id) AS total_sessions,
  SUM(CASE WHEN ws.status='Completed' THEN 1 ELSE 0 END) AS completed_sessions
FROM trainers t
LEFT JOIN members m ON t.trainer_id = m.assigned_trainer
LEFT JOIN workout_sessions ws ON t.trainer_id = ws.trainer_id
WHERE t.is_active = TRUE
GROUP BY t.trainer_id, t.first_name, t.last_name, t.specialization;

CREATE OR REPLACE VIEW v_expiring_memberships AS
SELECT 
  ms.membership_id,
  CONCAT(m.first_name,' ',m.last_name) AS member_name,
  m.email, m.phone,
  p.plan_name,
  ms.start_date, ms.end_date,
  DATEDIFF(ms.end_date, CURDATE()) AS days_remaining
FROM memberships ms
JOIN members m ON ms.member_id = m.member_id
JOIN membership_plans p ON ms.plan_id = p.plan_id
WHERE ms.end_date BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 30 DAY)
ORDER BY ms.end_date;

-- ============================================================
-- TRIGGERS
-- ============================================================

DELIMITER $$

-- Trigger 1: Log member status changes
CREATE TRIGGER trg_member_status_change
AFTER UPDATE ON members
FOR EACH ROW
BEGIN
  IF OLD.status != NEW.status THEN
    INSERT INTO member_audit_log(member_id, action, action_detail)
    VALUES(NEW.member_id, 'STATUS_CHANGE',
      CONCAT('Status changed from ', OLD.status, ' to ', NEW.status));
  END IF;
END$$

-- Trigger 2: Log new member registration
CREATE TRIGGER trg_member_insert_log
AFTER INSERT ON members
FOR EACH ROW
BEGIN
  INSERT INTO member_audit_log(member_id, action, action_detail)
  VALUES(NEW.member_id, 'MEMBER_ADDED',
    CONCAT('New member registered: ', NEW.first_name, ' ', NEW.last_name));
END$$

-- Trigger 3: Auto-calculate attendance duration on check-out
CREATE TRIGGER trg_calc_duration
BEFORE UPDATE ON attendance
FOR EACH ROW
BEGIN
  IF NEW.check_out IS NOT NULL AND OLD.check_out IS NULL THEN
    SET NEW.duration_minutes = TIMESTAMPDIFF(MINUTE, OLD.check_in, NEW.check_out);
  END IF;
END$$

-- Trigger 4: Prevent deleting active members
CREATE TRIGGER trg_prevent_active_member_delete
BEFORE DELETE ON members
FOR EACH ROW
BEGIN
  IF OLD.status = 'Active' THEN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Cannot delete an Active member. Change status first.';
  END IF;
END$$

-- Trigger 5: Log payment insertions
CREATE TRIGGER trg_payment_log
AFTER INSERT ON payments
FOR EACH ROW
BEGIN
  INSERT INTO member_audit_log(member_id, action, action_detail)
  VALUES(NEW.member_id, 'PAYMENT_RECEIVED',
    CONCAT('Payment of ₹', NEW.amount, ' received via ', NEW.payment_method, ' for ', NEW.payment_type));
END$$

DELIMITER ;

-- ============================================================
-- SEED DATA: membership_plans
-- ============================================================
INSERT INTO membership_plans (plan_name, duration_months, price, description) VALUES
('Basic Monthly', 1, 799.00, 'Access to gym floor and basic equipment'),
('Standard Quarterly', 3, 2099.00, 'Full gym access for 3 months'),
('Premium Half-Year', 6, 3799.00, 'Full access + 2 personal training sessions/month'),
('Elite Annual', 12, 6999.00, 'Unlimited access + 4 PT sessions/month + locker'),
('Student Monthly', 1, 499.00, 'Discounted plan for students'),
('Couple Plan', 3, 3499.00, 'For two members on a shared plan'),
('Senior Citizen', 1, 599.00, 'Specialized plan for 60+ members'),
('Day Pass', 1, 199.00, 'Single day access');

-- ============================================================
-- SEED DATA: trainers
-- ============================================================
INSERT INTO trainers (first_name, last_name, email, phone, specialization, experience_years, salary, hire_date) VALUES
('Arjun', 'Nair', 'arjun.nair@ironforge.com', '9876543210', 'Strength & Conditioning', 8, 45000.00, '2018-03-15'),
('Priya', 'Menon', 'priya.menon@ironforge.com', '9876543211', 'Yoga & Flexibility', 5, 38000.00, '2020-06-01'),
('Rahul', 'Sharma', 'rahul.sharma@ironforge.com', '9876543212', 'Cardio & Weight Loss', 6, 40000.00, '2019-08-20'),
('Sneha', 'Pillai', 'sneha.pillai@ironforge.com', '9876543213', 'Zumba & Dance Fitness', 4, 35000.00, '2021-01-10'),
('Vikram', 'Iyer', 'vikram.iyer@ironforge.com', '9876543214', 'Powerlifting & Bodybuilding', 10, 55000.00, '2016-11-05'),
('Kavya', 'Krishnan', 'kavya.krishnan@ironforge.com', '9876543215', 'Crossfit & HIIT', 3, 33000.00, '2022-03-22'),
('Deepak', 'Thomas', 'deepak.thomas@ironforge.com', '9876543216', 'Martial Arts & Boxing', 7, 42000.00, '2019-05-14'),
('Asha', 'Varma', 'asha.varma@ironforge.com', '9876543217', 'Nutrition & Wellness', 5, 37000.00, '2020-09-30');

-- ============================================================
-- SEED DATA: members (50+)
-- ============================================================
INSERT INTO members (first_name, last_name, email, phone, date_of_birth, gender, address, join_date, status, plan_id, assigned_trainer, emergency_contact, emergency_phone) VALUES
('Anil','Kumar','anil.kumar@email.com','9000000001','1990-05-12','Male','12 MG Road, Kochi',CURDATE()-INTERVAL 300 DAY,'Active',1,1,'Sunita Kumar','9000000101'),
('Meera','Nair','meera.nair@email.com','9000000002','1995-08-23','Female','45 Palarivattom, Kochi',CURDATE()-INTERVAL 250 DAY,'Active',2,2,'Rajan Nair','9000000102'),
('Suresh','Babu','suresh.babu@email.com','9000000003','1988-01-15','Male','7 Vyttila, Kochi',CURDATE()-INTERVAL 200 DAY,'Active',4,5,'Leela Babu','9000000103'),
('Lekha','Menon','lekha.menon@email.com','9000000004','1992-11-30','Female','89 Edappally, Kochi',CURDATE()-INTERVAL 180 DAY,'Active',3,2,'Krishnan Menon','9000000104'),
('Jithin','Raj','jithin.raj@email.com','9000000005','1998-04-07','Male','23 Kaloor, Kochi',CURDATE()-INTERVAL 150 DAY,'Active',1,3,'Reena Raj','9000000105'),
('Divya','Pillai','divya.pillai@email.com','9000000006','1993-07-19','Female','56 Thevara, Kochi',CURDATE()-INTERVAL 120 DAY,'Active',2,4,'Saju Pillai','9000000106'),
('Ranjith','Mohan','ranjith.mohan@email.com','9000000007','1985-09-25','Male','34 Tripunithura, Kochi',CURDATE()-INTERVAL 90 DAY,'Active',4,1,'Geetha Mohan','9000000107'),
('Anjali','Das','anjali.das@email.com','9000000008','1996-03-14','Female','78 Kakkanad, Kochi',CURDATE()-INTERVAL 60 DAY,'Active',1,6,'Binu Das','9000000108'),
('Praveen','George','praveen.george@email.com','9000000009','1991-12-08','Male','15 Aluva, Ernakulam',CURDATE()-INTERVAL 45 DAY,'Active',3,7,'Mary George','9000000109'),
('Nisha','Thomas','nisha.thomas@email.com','9000000010','1994-06-22','Female','67 Perumbavoor, Ernakulam',CURDATE()-INTERVAL 30 DAY,'Active',2,8,'Jose Thomas','9000000110'),
('Vishnu','Prasad','vishnu.prasad@email.com','9000000011','1997-02-11','Male','31 Angamaly, Ernakulam',CURDATE()-INTERVAL 350 DAY,'Active',4,5,'Shobha Prasad','9000000111'),
('Rekha','Sivan','rekha.sivan@email.com','9000000012','1989-10-03','Female','90 Muvattupuzha, Ernakulam',CURDATE()-INTERVAL 300 DAY,'Active',1,3,'Sivan PR','9000000112'),
('Manoj','Pillai','manoj.pillai@email.com','9000000013','1986-05-28','Male','44 Thodupuzha, Idukki',CURDATE()-INTERVAL 280 DAY,'Inactive',2,NULL,'Suma Pillai','9000000113'),
('Sreeja','Krishnan','sreeja.krishnan@email.com','9000000014','1999-08-17','Female','22 Kothamangalam, Ernakulam',CURDATE()-INTERVAL 90 DAY,'Active',5,6,'Mohan Krishnan','9000000114'),
('Ajith','Varma','ajith.varma@email.com','9000000015','1993-01-09','Male','11 Irinjalakuda, Thrissur',CURDATE()-INTERVAL 60 DAY,'Active',3,1,'Santha Varma','9000000115'),
('Bindhu','Rajan','bindhu.rajan@email.com','9000000016','1987-04-16','Female','55 Chalakudy, Thrissur',CURDATE()-INTERVAL 120 DAY,'Active',2,4,'Rajan EK','9000000116'),
('Santhosh','Nambiar','santhosh.nambiar@email.com','9000000017','1990-11-21','Male','77 Thrissur City',CURDATE()-INTERVAL 200 DAY,'Active',4,5,'Lakshmi Nambiar','9000000117'),
('Gayathri','Pillai','gayathri.pillai@email.com','9000000018','1995-07-04','Female','19 Kunnamkulam, Thrissur',CURDATE()-INTERVAL 175 DAY,'Active',1,2,'Suresh Pillai','9000000118'),
('Arun','Sukumaran','arun.sukumaran@email.com','9000000019','1988-03-30','Male','38 Guruvayur, Thrissur',CURDATE()-INTERVAL 230 DAY,'Active',3,7,'Usha Sukumaran','9000000119'),
('Sunitha','Menon','sunitha.menon@email.com','9000000020','1992-09-13','Female','62 Palakkad City',CURDATE()-INTERVAL 190 DAY,'Active',2,8,'Rajesh Menon','9000000120'),
('Bibin','Jose','bibin.jose@email.com','9000000021','1996-06-27','Male','29 Kollam City',CURDATE()-INTERVAL 160 DAY,'Active',1,3,'Maria Jose','9000000121'),
('Deepa','Suresh','deepa.suresh@email.com','9000000022','1991-12-05','Female','83 Karunagappally, Kollam',CURDATE()-INTERVAL 140 DAY,'Active',3,6,'Suresh KP','9000000122'),
('Sajeev','Kumar','sajeev.kumar@email.com','9000000023','1984-08-18','Male','14 Pathanamthitta City',CURDATE()-INTERVAL 400 DAY,'Active',4,1,'Sajitha Kumar','9000000123'),
('Asha','George','asha.george@email.com','9000000024','1998-02-24','Female','48 Adoor, Pathanamthitta',CURDATE()-INTERVAL 75 DAY,'Active',5,2,'Alex George','9000000124'),
('Nithin','Mohan','nithin.mohan@email.com','9000000025','1999-11-11','Male','72 Kottayam City',CURDATE()-INTERVAL 50 DAY,'Active',1,3,'Smitha Mohan','9000000125'),
('Parvathy','Nair','parvathy.nair@email.com','9000000026','1993-04-02','Female','36 Pala, Kottayam',CURDATE()-INTERVAL 310 DAY,'Active',2,4,'Babu Nair','9000000126'),
('Sunil','Thomas','sunil.thomas@email.com','9000000027','1987-07-08','Male','58 Changanassery, Kottayam',CURDATE()-INTERVAL 270 DAY,'Active',4,5,'Lissy Thomas','9000000127'),
('Reshma','Raj','reshma.raj@email.com','9000000028','1994-01-25','Female','21 Ernakulam North',CURDATE()-INTERVAL 220 DAY,'Active',1,6,'Rajesh R','9000000128'),
('Anoop','Nair','anoop.nair@email.com','9000000029','1990-10-14','Male','65 Thrippunithura',CURDATE()-INTERVAL 195 DAY,'Active',3,7,'Leela Nair','9000000129'),
('Kavitha','Sivan','kavitha.sivan@email.com','9000000030','1986-05-31','Female','43 Vaikom, Kottayam',CURDATE()-INTERVAL 365 DAY,'Active',4,8,'Sivan KG','9000000130'),
('Rahul','Menon','rahul.menon@email.com','9000000031','1997-08-19','Male','17 Manjeri, Malappuram',CURDATE()-INTERVAL 80 DAY,'Active',1,1,'Suma Menon','9000000131'),
('Tara','Pillai','tara.pillai@email.com','9000000032','1992-03-06','Female','91 Tirur, Malappuram',CURDATE()-INTERVAL 55 DAY,'Active',2,2,'Ravi Pillai','9000000132'),
('Christy','Varghese','christy.varghese@email.com','9000000033','1989-11-28','Male','27 Kozhikode City',CURDATE()-INTERVAL 420 DAY,'Active',4,3,'Mariamma Varghese','9000000133'),
('Fathima','Beevi','fathima.beevi@email.com','9000000034','1995-06-15','Female','53 Badagara, Kozhikode',CURDATE()-INTERVAL 110 DAY,'Active',5,4,'Ibrahim Beevi','9000000134'),
('Aswin','Pillai','aswin.pillai@email.com','9000000035','1998-09-09','Male','39 Kannur City',CURDATE()-INTERVAL 40 DAY,'Active',1,5,'Sarika Pillai','9000000135'),
('Sreelatha','Thomas','sreelatha.thomas@email.com','9000000036','1991-02-22','Female','66 Thalassery, Kannur',CURDATE()-INTERVAL 250 DAY,'Active',2,6,'Thomas PT','9000000136'),
('Dileep','Kumar','dileep.kumar@email.com','9000000037','1985-07-17','Male','82 Kasaragod City',CURDATE()-INTERVAL 330 DAY,'Active',4,7,'Sindhu Kumar','9000000137'),
('Ambika','Nair','ambika.nair@email.com','9000000038','1994-04-11','Female','26 Kanhangad, Kasaragod',CURDATE()-INTERVAL 145 DAY,'Active',3,8,'Vijayan Nair','9000000138'),
('Shyam','Sunder','shyam.sunder@email.com','9000000039','1990-12-29','Male','74 Attingal, Thiruvananthapuram',CURDATE()-INTERVAL 215 DAY,'Active',1,1,'Rekha Sunder','9000000139'),
('Preethi','Menon','preethi.menon@email.com','9000000040','1993-08-04','Female','50 Neyyattinkara, Thiruvananthapuram',CURDATE()-INTERVAL 185 DAY,'Active',2,2,'Suresh Menon','9000000140'),
('Jobish','George','jobish.george@email.com','9000000041','1988-05-20','Male','16 Trivandrum City',CURDATE()-INTERVAL 260 DAY,'Active',4,3,'Sherly George','9000000141'),
('Neethu','Krishnan','neethu.krishnan@email.com','9000000042','1996-11-07','Female','88 Varkala, Thiruvananthapuram',CURDATE()-INTERVAL 95 DAY,'Active',1,4,'Gopakumar K','9000000142'),
('Midhun','Raj','midhun.raj@email.com','9000000043','1999-03-16','Male','32 Kottarakkara, Kollam',CURDATE()-INTERVAL 65 DAY,'Active',5,5,'Sindhu Raj','9000000143'),
('Saritha','Pillai','saritha.pillai@email.com','9000000044','1987-10-23','Female','57 Punalur, Kollam',CURDATE()-INTERVAL 375 DAY,'Active',4,6,'Rajan P','9000000144'),
('Eldho','Mathew','eldho.mathew@email.com','9000000045','1993-06-12','Male','41 Peerumade, Idukki',CURDATE()-INTERVAL 135 DAY,'Active',2,7,'Rosamma Mathew','9000000145'),
('Girija','Nair','girija.nair@email.com','9000000046','1989-01-07','Female','76 Thodupuzha',CURDATE()-INTERVAL 290 DAY,'Active',3,8,'Gopinathan Nair','9000000146'),
('Nithin','Suresh','nithin.suresh@email.com','9000000047','1997-07-30','Male','20 Kochi South',CURDATE()-INTERVAL 70 DAY,'Active',1,1,'Sindhu Suresh','9000000147'),
('Beena','Raj','beena.raj@email.com','9000000048','1992-04-18','Female','94 Alappuzha City',CURDATE()-INTERVAL 240 DAY,'Active',2,2,'Jayaraj R','9000000148'),
('Abhijith','Nair','abhijith.nair@email.com','9000000049','1996-09-25','Male','33 Cherthala, Alappuzha',CURDATE()-INTERVAL 170 DAY,'Active',3,3,'Radha Nair','9000000149'),
('Sona','Mathew','sona.mathew@email.com','9000000050','1991-05-05','Female','61 Mavelikkara, Alappuzha',CURDATE()-INTERVAL 320 DAY,'Active',4,4,'Mathew SJ','9000000150'),
('Arjun','Pillai','arjun.pillai@email.com','9000000051','1998-08-14','Male','18 North Paravur, Ernakulam',CURDATE()-INTERVAL 25 DAY,'Active',1,5,'Geetha Pillai','9000000151'),
('Renjini','Thomas','renjini.thomas@email.com','9000000052','1994-12-01','Female','85 Kothamangalam',CURDATE()-INTERVAL 105 DAY,'Active',5,6,'John Thomas','9000000152'),
('Sarath','Kumar','sarath.kumar@email.com','9000000053','1986-02-28','Male','49 Mattancherry, Kochi',CURDATE()-INTERVAL 450 DAY,'Inactive',2,NULL,'Saritha Kumar','9000000153'),
('Haritha','Nair','haritha.nair@email.com','9000000054','1993-09-19','Female','73 Fort Kochi',CURDATE()-INTERVAL 130 DAY,'Active',3,7,'Nair VK','9000000154'),
('Boban','George','boban.george@email.com','9000000055','1988-06-06','Male','37 Maradu, Kochi',CURDATE()-INTERVAL 155 DAY,'Active',4,8,'Suja George','9000000155');

-- ============================================================
-- SEED DATA: memberships
-- ============================================================
INSERT INTO memberships (member_id, plan_id, start_date, end_date, amount_paid, payment_method, payment_status) VALUES
(1,1,CURDATE()-INTERVAL 30 DAY,CURDATE()+INTERVAL 1 DAY,799.00,'Cash','Paid'),
(2,2,CURDATE()-INTERVAL 90 DAY,CURDATE()+INTERVAL 1 DAY,2099.00,'UPI','Paid'),
(3,4,CURDATE()-INTERVAL 365 DAY,CURDATE()+INTERVAL 1 DAY,6999.00,'Card','Paid'),
(4,3,CURDATE()-INTERVAL 180 DAY,CURDATE()+INTERVAL 1 DAY,3799.00,'Bank Transfer','Paid'),
(5,1,CURDATE()-INTERVAL 30 DAY,CURDATE()+INTERVAL 1 DAY,799.00,'UPI','Paid'),
(6,2,CURDATE()-INTERVAL 85 DAY,CURDATE()+INTERVAL 6 DAY,2099.00,'Cash','Paid'),
(7,4,CURDATE()-INTERVAL 360 DAY,CURDATE()+INTERVAL 6 DAY,6999.00,'Card','Paid'),
(8,1,CURDATE()-INTERVAL 28 DAY,CURDATE()+INTERVAL 3 DAY,799.00,'UPI','Paid'),
(9,3,CURDATE()-INTERVAL 175 DAY,CURDATE()+INTERVAL 6 DAY,3799.00,'Cash','Paid'),
(10,2,CURDATE()-INTERVAL 88 DAY,CURDATE()+INTERVAL 3 DAY,2099.00,'Card','Paid');

-- ============================================================
-- SEED DATA: equipment (50+)
-- ============================================================
INSERT INTO equipment (name, category, brand, purchase_date, purchase_price, condition_status, last_maintenance_date, next_maintenance_date) VALUES
('Treadmill 1','Cardio','Life Fitness','2020-01-15',85000.00,'Good','2024-11-01','2025-02-01'),
('Treadmill 2','Cardio','Precor','2020-01-15',92000.00,'Excellent','2024-11-01','2025-02-01'),
('Treadmill 3','Cardio','NordicTrack','2021-06-10',78000.00,'Good','2024-10-15','2025-01-15'),
('Elliptical Cross Trainer 1','Cardio','Life Fitness','2020-03-20',65000.00,'Good','2024-11-10','2025-02-10'),
('Elliptical Cross Trainer 2','Cardio','Precor','2021-07-05',70000.00,'Excellent','2024-11-10','2025-02-10'),
('Stationary Bike 1','Cardio','Schwinn','2020-05-12',45000.00,'Fair','2024-09-20','2024-12-20'),
('Stationary Bike 2','Cardio','Schwinn','2020-05-12',45000.00,'Good','2024-09-20','2024-12-20'),
('Rowing Machine 1','Cardio','Concept2','2021-01-18',55000.00,'Excellent','2024-10-05','2025-01-05'),
('Rowing Machine 2','Cardio','WaterRower','2022-03-14',62000.00,'Excellent','2024-10-05','2025-01-05'),
('Stair Climber','Cardio','StairMaster','2020-08-25',75000.00,'Good','2024-11-15','2025-02-15'),
('Barbell Set 20kg','Free Weights','Domyos','2019-06-01',12000.00,'Good','2024-08-01','2025-02-01'),
('Barbell Set 40kg','Free Weights','Domyos','2019-06-01',18000.00,'Good','2024-08-01','2025-02-01'),
('Dumbbell Set 5-50kg','Free Weights','Ironmaster','2020-09-10',45000.00,'Excellent','2024-09-10','2025-03-10'),
('EZ Curl Bar','Free Weights','CAP','2021-02-22',4500.00,'Good','2024-07-01','2025-01-01'),
('Kettlebell Set 4-40kg','Free Weights','Reebok','2021-04-15',35000.00,'Good','2024-10-01','2025-04-01'),
('Olympic Weight Plates Set','Free Weights','Rogue','2020-01-10',38000.00,'Good','2024-08-15','2025-02-15'),
('Cable Crossover Machine','Strength','Life Fitness','2020-06-15',125000.00,'Good','2024-11-01','2025-02-01'),
('Lat Pulldown Machine','Strength','Technogym','2020-07-20',85000.00,'Excellent','2024-11-01','2025-02-01'),
('Leg Press Machine','Strength','Cybex','2021-01-08',95000.00,'Good','2024-10-20','2025-01-20'),
('Smith Machine','Strength','Body Solid','2020-03-12',110000.00,'Good','2024-09-15','2025-03-15'),
('Pec Deck Machine','Strength','Precor','2021-05-18',72000.00,'Good','2024-10-10','2025-01-10'),
('Shoulder Press Machine','Strength','Hammer Strength','2020-11-25',88000.00,'Excellent','2024-11-05','2025-02-05'),
('Seated Row Machine','Strength','Technogym','2021-08-14',82000.00,'Good','2024-10-25','2025-01-25'),
('Leg Extension Machine','Strength','Life Fitness','2020-04-30',95000.00,'Good','2024-09-30','2025-03-30'),
('Leg Curl Machine','Strength','Cybex','2021-09-19',90000.00,'Good','2024-10-15','2025-01-15'),
('Hack Squat Machine','Strength','Precor','2022-01-10',115000.00,'Excellent','2024-11-10','2025-02-10'),
('Pull-Up / Dip Station','Functional','Body Solid','2020-12-05',28000.00,'Good','2024-08-20','2025-02-20'),
('Battle Ropes','Functional','Reebok','2021-06-22',8500.00,'Good','2024-09-01','2025-03-01'),
('TRX Suspension System','Functional','TRX','2021-03-18',15000.00,'Excellent','2024-10-01','2025-04-01'),
('Plyometric Boxes Set','Functional','Rogue','2021-07-30',12000.00,'Good','2024-09-15','2025-03-15'),
('Medicine Balls Set','Functional','Dynamax','2020-10-14',18000.00,'Good','2024-08-10','2025-02-10'),
('Resistance Bands Set','Functional','TheraBand','2022-02-08',5500.00,'Good','2024-10-20','2025-04-20'),
('Foam Rollers Set','Recovery','RumbleRoller','2021-11-11',6000.00,'Good','2024-07-01','2025-01-01'),
('Yoga Mats x20','Yoga','Manduka','2021-01-25',24000.00,'Good','2024-09-01','2025-03-01'),
('Yoga Blocks Set','Yoga','Manduka','2021-01-25',4500.00,'Excellent','2024-09-01','2025-03-01'),
('Yoga Straps Set','Yoga','Gaiam','2021-02-10',2500.00,'Good','2024-09-01','2025-03-01'),
('Boxing Gloves x10 pairs','Boxing','Everlast','2022-04-18',22000.00,'Good','2024-10-15','2025-04-15'),
('Punching Bag - Heavy','Boxing','Century','2022-05-20',18000.00,'Good','2024-10-15','2025-04-15'),
('Speed Bag','Boxing','Everlast','2022-05-20',6500.00,'Excellent','2024-10-15','2025-04-15'),
('Agility Ladders','Functional','Sklz','2021-08-28',3500.00,'Good','2024-09-20','2025-03-20'),
('Squat Rack','Strength','Rogue','2020-02-14',95000.00,'Excellent','2024-11-01','2025-05-01'),
('Power Rack','Strength','Rogue','2020-02-14',125000.00,'Excellent','2024-11-01','2025-05-01'),
('Bench Press Bench x3','Strength','Body Solid','2020-03-08',36000.00,'Good','2024-10-01','2025-04-01'),
('Adjustable Dumbbells Pair','Free Weights','Bowflex','2022-06-15',35000.00,'Excellent','2024-10-01','2025-04-01'),
('Jump Ropes x15','Cardio','Rogue','2021-09-10',7500.00,'Good','2024-08-01','2025-02-01'),
('Stretching Area Mats x10','Recovery','Dollamur','2021-10-05',30000.00,'Good','2024-09-10','2025-03-10'),
('Inversion Table','Recovery','Teeter','2022-07-19',32000.00,'Good','2024-10-20','2025-04-20'),
('Vibration Plate','Recovery','Power Plate','2022-08-25',75000.00,'Excellent','2024-11-01','2025-05-01'),
('Climbing Rope','Functional','Rogue','2022-03-11',8000.00,'Good','2024-09-20','2025-03-20'),
('Sandbags Set','Functional','Rogue','2021-12-17',14000.00,'Good','2024-09-01','2025-03-01'),
('Mirror Wall Panels','Infrastructure','Custom','2020-01-05',55000.00,'Good','2024-07-01','2025-07-01'),
('Air Conditioning Units x4','Infrastructure','Daikin','2020-01-05',180000.00,'Good','2024-10-01','2025-04-01'),
('Water Purifier','Infrastructure','Kent','2020-01-10',25000.00,'Good','2024-11-01','2025-05-01');

-- ============================================================
-- SEED DATA: attendance (sample, more added via triggers)
-- ============================================================
INSERT INTO attendance (member_id, check_in, check_out, duration_minutes) VALUES
(1,NOW()-INTERVAL 1 DAY,NOW()-INTERVAL 1 DAY+INTERVAL 75 MINUTE,75),
(2,NOW()-INTERVAL 1 DAY,NOW()-INTERVAL 1 DAY+INTERVAL 60 MINUTE,60),
(3,NOW()-INTERVAL 2 DAY,NOW()-INTERVAL 2 DAY+INTERVAL 90 MINUTE,90),
(4,NOW()-INTERVAL 2 DAY,NOW()-INTERVAL 2 DAY+INTERVAL 45 MINUTE,45),
(5,NOW()-INTERVAL 3 DAY,NOW()-INTERVAL 3 DAY+INTERVAL 80 MINUTE,80),
(6,NOW()-INTERVAL 3 DAY,NOW()-INTERVAL 3 DAY+INTERVAL 55 MINUTE,55),
(7,NOW()-INTERVAL 4 DAY,NOW()-INTERVAL 4 DAY+INTERVAL 100 MINUTE,100),
(8,NOW()-INTERVAL 4 DAY,NOW()-INTERVAL 4 DAY+INTERVAL 65 MINUTE,65),
(9,NOW()-INTERVAL 5 DAY,NOW()-INTERVAL 5 DAY+INTERVAL 70 MINUTE,70),
(10,NOW()-INTERVAL 5 DAY,NOW()-INTERVAL 5 DAY+INTERVAL 50 MINUTE,50),
(11,NOW()-INTERVAL 1 DAY,NOW()-INTERVAL 1 DAY+INTERVAL 85 MINUTE,85),
(12,NOW()-INTERVAL 2 DAY,NOW()-INTERVAL 2 DAY+INTERVAL 95 MINUTE,95),
(13,NOW()-INTERVAL 6 DAY,NOW()-INTERVAL 6 DAY+INTERVAL 60 MINUTE,60),
(14,NOW()-INTERVAL 1 DAY,NOW()-INTERVAL 1 DAY+INTERVAL 45 MINUTE,45),
(15,NOW()-INTERVAL 3 DAY,NOW()-INTERVAL 3 DAY+INTERVAL 75 MINUTE,75);

-- ============================================================
-- SEED DATA: workout_sessions
-- ============================================================
INSERT INTO workout_sessions (trainer_id, member_id, session_date, session_time, duration_minutes, session_type, status) VALUES
(1,1,CURDATE()-INTERVAL 2 DAY,'08:00:00',60,'Strength Training','Completed'),
(2,2,CURDATE()-INTERVAL 2 DAY,'09:00:00',45,'Yoga','Completed'),
(3,3,CURDATE()-INTERVAL 1 DAY,'07:00:00',60,'Cardio','Completed'),
(5,4,CURDATE()-INTERVAL 1 DAY,'10:00:00',90,'Bodybuilding','Completed'),
(4,5,CURDATE(),'11:00:00',60,'Zumba','Scheduled'),
(6,6,CURDATE(),'07:30:00',45,'HIIT','Scheduled'),
(7,7,CURDATE()+INTERVAL 1 DAY,'08:00:00',60,'Boxing','Scheduled'),
(8,8,CURDATE()+INTERVAL 1 DAY,'09:30:00',45,'Nutrition Guidance','Scheduled'),
(1,9,CURDATE()-INTERVAL 3 DAY,'07:00:00',60,'Strength Training','Completed'),
(2,10,CURDATE()-INTERVAL 3 DAY,'10:00:00',45,'Flexibility','Completed');

-- ============================================================
-- SEED DATA: payments
-- ============================================================
INSERT INTO payments (member_id, amount, payment_date, payment_type, payment_method, status, description) VALUES
(1,799.00,NOW()-INTERVAL 30 DAY,'Membership','UPI','Success','Monthly plan renewal'),
(2,2099.00,NOW()-INTERVAL 90 DAY,'Membership','Card','Success','Quarterly plan'),
(3,6999.00,NOW()-INTERVAL 365 DAY,'Membership','Bank Transfer','Success','Annual elite plan'),
(4,3799.00,NOW()-INTERVAL 180 DAY,'Membership','Cash','Success','Half year plan'),
(5,799.00,NOW()-INTERVAL 30 DAY,'Membership','UPI','Success','Monthly plan'),
(6,2099.00,NOW()-INTERVAL 85 DAY,'Membership','Cash','Success','Quarterly plan'),
(7,6999.00,NOW()-INTERVAL 360 DAY,'Membership','Card','Success','Annual plan'),
(8,799.00,NOW()-INTERVAL 28 DAY,'Membership','UPI','Success','Monthly plan'),
(9,3799.00,NOW()-INTERVAL 175 DAY,'Membership','Cash','Success','Half year premium'),
(10,2099.00,NOW()-INTERVAL 88 DAY,'Membership','Card','Success','Quarterly plan'),
(1,1500.00,NOW()-INTERVAL 15 DAY,'Personal Training','UPI','Success','5 PT sessions'),
(3,2000.00,NOW()-INTERVAL 20 DAY,'Personal Training','Card','Success','Monthly PT package'),
(5,500.00,NOW()-INTERVAL 10 DAY,'Locker','Cash','Success','Monthly locker rent'),
(7,3000.00,NOW()-INTERVAL 5 DAY,'Personal Training','UPI','Success','10 session pack'),
(2,800.00,NOW()-INTERVAL 12 DAY,'Supplement','Cash','Success','Protein powder'),
(4,1200.00,NOW()-INTERVAL 8 DAY,'Supplement','Card','Success','Pre-workout and BCAA'),
(11,6999.00,NOW()-INTERVAL 350 DAY,'Membership','UPI','Success','Annual plan'),
(12,799.00,NOW()-INTERVAL 30 DAY,'Membership','Cash','Success','Monthly plan'),
(13,2099.00,NOW()-INTERVAL 280 DAY,'Membership','Card','Success','Quarterly plan'),
(14,499.00,NOW()-INTERVAL 25 DAY,'Membership','UPI','Success','Student monthly plan');

-- ============================================================
-- ADMIN USER (password: Admin@1234)
-- ============================================================
INSERT INTO admin_users (username, password_hash, full_name) VALUES
('admin', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lM5.', 'Gym Administrator');
