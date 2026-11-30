-- =====================================================================
-- ReadyBy: MySQL schema + dummy data  (matches the ERD / data dictionary)
-- Run:  mysql -u root -p < schema.sql
-- WARNING: drops and recreates readyby_db, so re-running resets all data.
-- =====================================================================
DROP DATABASE IF EXISTS readyby_db;
CREATE DATABASE readyby_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE readyby_db;

-- ---------------------------------------------------------------------
-- University's list of enrolled students (registration is checked here)
-- ---------------------------------------------------------------------
CREATE TABLE university_students (
  id          VARCHAR(20)  PRIMARY KEY,            -- university-issued student ID
  name        VARCHAR(100) NOT NULL,
  is_enrolled BOOLEAN      NOT NULL DEFAULT TRUE,
  dob         DATE         NOT NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Cafeterias (no image column)
-- ---------------------------------------------------------------------
CREATE TABLE cafeterias (
  cafeteria_id       INT AUTO_INCREMENT PRIMARY KEY,
  name               VARCHAR(100) NOT NULL UNIQUE,
  location           VARCHAR(150) NOT NULL,
  is_open            BOOLEAN      NOT NULL DEFAULT TRUE,          -- manual staff switch
  busy_level         ENUM('normal','busy','very_busy') NOT NULL DEFAULT 'normal',
  opens_at           TIME         NOT NULL,
  closes_at          TIME         NOT NULL,
  default_slot_limit INT          NOT NULL DEFAULT 10
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Users: students, cafeteria staff, admins
-- ---------------------------------------------------------------------
CREATE TABLE users (
  user_id              INT AUTO_INCREMENT PRIMARY KEY,
  name                 VARCHAR(100) NOT NULL,
  email                VARCHAR(150) NOT NULL UNIQUE,
  student_id           VARCHAR(20)  NULL UNIQUE,                  -- students only
  password_hash        VARCHAR(255) NOT NULL,
  role                 ENUM('student','staff','admin') NOT NULL DEFAULT 'student',
  cafeteria_id         INT          NULL,                         -- staff only
  credit_balance       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  is_active            BOOLEAN      NOT NULL DEFAULT TRUE,
  must_change_password BOOLEAN      NOT NULL DEFAULT FALSE,
  created_at           TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_balance CHECK (credit_balance >= 0 AND credit_balance <= 5000),
  CONSTRAINT fk_users_student   FOREIGN KEY (student_id)   REFERENCES university_students(id),
  CONSTRAINT fk_users_cafeteria FOREIGN KEY (cafeteria_id) REFERENCES cafeterias(cafeteria_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Pickup slots (order cap per time window)
-- ---------------------------------------------------------------------
CREATE TABLE pickup_slots (
  slot_id       INT AUTO_INCREMENT PRIMARY KEY,
  cafeteria_id  INT      NOT NULL,
  slot_start    DATETIME NOT NULL,
  slot_end      DATETIME NOT NULL,
  capacity      INT      NOT NULL,
  booked_count  INT      NOT NULL DEFAULT 0,
  UNIQUE KEY uq_slot (cafeteria_id, slot_start),
  CONSTRAINT chk_slot_booked CHECK (booked_count >= 0 AND booked_count <= capacity),
  CONSTRAINT fk_slots_cafeteria FOREIGN KEY (cafeteria_id) REFERENCES cafeterias(cafeteria_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Menu items
-- ---------------------------------------------------------------------
CREATE TABLE menu_items (
  item_id        INT AUTO_INCREMENT PRIMARY KEY,
  cafeteria_id   INT           NOT NULL,
  name           VARCHAR(100)  NOT NULL,
  description    VARCHAR(255)  NULL,
  price          DECIMAL(10,2) NOT NULL,
  prep_time_min  INT           NOT NULL,
  image_url      VARCHAR(255)  NULL,
  is_available   BOOLEAN       NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_items_cafeteria FOREIGN KEY (cafeteria_id) REFERENCES cafeterias(cafeteria_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Vouchers (created by admins, redeemed by students)
-- ---------------------------------------------------------------------
CREATE TABLE vouchers (
  voucher_id   INT AUTO_INCREMENT PRIMARY KEY,
  code         VARCHAR(30)   NOT NULL UNIQUE,
  amount       DECIMAL(10,2) NOT NULL,
  status       ENUM('unused','redeemed') NOT NULL DEFAULT 'unused',
  created_by   INT       NOT NULL,
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  redeemed_by  INT       NULL,
  redeemed_at  DATETIME  NULL,
  CONSTRAINT fk_vouchers_admin   FOREIGN KEY (created_by)  REFERENCES users(user_id),
  CONSTRAINT fk_vouchers_student FOREIGN KEY (redeemed_by) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Orders
-- ---------------------------------------------------------------------
CREATE TABLE orders (
  order_id             INT AUTO_INCREMENT PRIMARY KEY,
  order_number         INT           NOT NULL,                    -- short number for collection
  student_id           INT           NOT NULL,                    -- references users.user_id
  cafeteria_id         INT           NOT NULL,
  slot_id              INT           NOT NULL,
  estimated_ready_time DATETIME      NOT NULL,
  start_cooking_at     DATETIME      NOT NULL,
  ready_at             DATETIME      NULL,
  collected_at         DATETIME      NULL,
  cancelled_at         DATETIME      NULL,
  status               ENUM('placed','preparing','ready','collected','cancelled') NOT NULL DEFAULT 'placed',
  total                DECIMAL(10,2) NOT NULL,
  created_at           TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at           TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_order_number (cafeteria_id, order_number),
  CONSTRAINT fk_orders_student   FOREIGN KEY (student_id)   REFERENCES users(user_id),
  CONSTRAINT fk_orders_cafeteria FOREIGN KEY (cafeteria_id) REFERENCES cafeterias(cafeteria_id),
  CONSTRAINT fk_orders_slot      FOREIGN KEY (slot_id)      REFERENCES pickup_slots(slot_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Order items (price and prep time snapshot at order time)
-- ---------------------------------------------------------------------
CREATE TABLE order_items (
  order_id       INT           NOT NULL,
  menu_item_id   INT           NOT NULL,
  quantity       INT           NOT NULL,
  unit_price     DECIMAL(10,2) NOT NULL,
  prep_time_min  INT           NOT NULL,
  PRIMARY KEY (order_id, menu_item_id),
  CONSTRAINT chk_qty CHECK (quantity > 0),
  CONSTRAINT fk_oi_order FOREIGN KEY (order_id)     REFERENCES orders(order_id) ON DELETE CASCADE,
  CONSTRAINT fk_oi_item  FOREIGN KEY (menu_item_id) REFERENCES menu_items(item_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Transactions: ledger of every credit change
-- ---------------------------------------------------------------------
CREATE TABLE transactions (
  transaction_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id        INT           NOT NULL,
  type           ENUM('voucher','purchase','refund','cashout') NOT NULL,
  amount         DECIMAL(10,2) NOT NULL,
  balance_after  DECIMAL(10,2) NOT NULL,
  order_id       INT NULL,
  voucher_id     INT NULL,
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_tx_user    FOREIGN KEY (user_id)    REFERENCES users(user_id),
  CONSTRAINT fk_tx_order   FOREIGN KEY (order_id)   REFERENCES orders(order_id),
  CONSTRAINT fk_tx_voucher FOREIGN KEY (voucher_id) REFERENCES vouchers(voucher_id)
) ENGINE=InnoDB;

CREATE INDEX idx_orders_cafe_status ON orders (cafeteria_id, status);
CREATE INDEX idx_orders_student     ON orders (student_id, created_at);
CREATE INDEX idx_tx_user            ON transactions (user_id, created_at);


-- =====================  DUMMY DATA  =====================

INSERT INTO university_students (id, name, is_enrolled, dob) VALUES
  ('24K-0101', 'Ayesha Khan', 1, '2004-03-14'),
  ('24K-0102', 'Hamza Ali', 1, '2003-11-02'),
  ('24K-0103', 'Sara Ahmed', 1, '2004-07-21'),
  ('24K-0104', 'Zainab Raza', 1, '2004-01-09'),
  ('24K-0105', 'Omar Siddiqui', 1, '2003-09-30'),
  ('24K-0106', 'Fatima Noor', 1, '2004-05-17'),
  ('24K-0107', 'Bilal Hussain', 1, '2004-12-25'),
  ('24K-0108', 'Mariam Shah', 1, '2003-08-08'),
  ('22K-0201', 'Usman Tariq', 0, '2001-06-12'),
  ('22K-0202', 'Hira Malik', 0, '2001-10-03'),
  ('25K-0301', 'Danish Iqbal', 1, '2005-02-19'),
  ('25K-0302', 'Nimra Farooq', 1, '2005-04-27');

INSERT INTO cafeterias (name, location, is_open, busy_level, opens_at, closes_at, default_slot_limit) VALUES
  ('Tapal', 'Main Campus • Meals & Chai', 1, 'normal', '08:00:00', '18:00:00', 12),
  ('Gritto', 'Central Courtyard • Grills & Wraps', 1, 'busy', '09:00:00', '19:00:00', 10),
  ('Sky Dhaba', 'Rooftop Terrace • Desi & Paratha', 1, 'very_busy', '08:00:00', '17:00:00', 10),
  ('Cafe 2 Go', 'Student Lounge • Coffee & Snacks', 0, 'normal', '10:00:00', '16:00:00', 8);

INSERT INTO users (name, email, student_id, password_hash, role, cafeteria_id, credit_balance, is_active, must_change_password) VALUES
  ('Admin Office', 'admin@readyby.edu.pk', NULL, '$2b$10$7mNJBeVyo6I867UxrnfpOug5F3yjzukLIcePxlLwv2GLINJPDDzcW', 'admin', NULL, 0, 1, 0),
  ('Tahir Mehmood', 'tapal.staff@readyby.edu.pk', NULL, '$2b$10$nPKc1oYgbj1sRtyIyjNpqeLptqA7VqkZx9M9p4twRL/8LodqfiCZa', 'staff', 1, 0, 1, 1),
  ('Rabia Anwar', 'gritto.staff@readyby.edu.pk', NULL, '$2b$10$nPKc1oYgbj1sRtyIyjNpqeLptqA7VqkZx9M9p4twRL/8LodqfiCZa', 'staff', 2, 0, 1, 1),
  ('Imran Baig', 'skydhaba.staff@readyby.edu.pk', NULL, '$2b$10$nPKc1oYgbj1sRtyIyjNpqeLptqA7VqkZx9M9p4twRL/8LodqfiCZa', 'staff', 3, 0, 1, 1),
  ('Nadia Pervez', 'cafe2go.staff@readyby.edu.pk', NULL, '$2b$10$nPKc1oYgbj1sRtyIyjNpqeLptqA7VqkZx9M9p4twRL/8LodqfiCZa', 'staff', 4, 0, 1, 1),
  ('Ayesha Khan', 'ayesha.khan@student.edu.pk', '24K-0101', '$2b$10$7mNJBeVyo6I867UxrnfpOug5F3yjzukLIcePxlLwv2GLINJPDDzcW', 'student', NULL, 730, 1, 0),
  ('Hamza Ali', 'hamza.ali@student.edu.pk', '24K-0102', '$2b$10$7mNJBeVyo6I867UxrnfpOug5F3yjzukLIcePxlLwv2GLINJPDDzcW', 'student', NULL, 660, 1, 0),
  ('Sara Ahmed', 'sara.ahmed@student.edu.pk', '24K-0103', '$2b$10$7mNJBeVyo6I867UxrnfpOug5F3yjzukLIcePxlLwv2GLINJPDDzcW', 'student', NULL, 550, 1, 0),
  ('Zainab Raza', 'zainab.raza@student.edu.pk', '24K-0104', '$2b$10$7mNJBeVyo6I867UxrnfpOug5F3yjzukLIcePxlLwv2GLINJPDDzcW', 'student', NULL, 500, 1, 0),
  ('Omar Siddiqui', 'omar.siddiqui@student.edu.pk', '24K-0105', '$2b$10$7mNJBeVyo6I867UxrnfpOug5F3yjzukLIcePxlLwv2GLINJPDDzcW', 'student', NULL, 0, 1, 0);

INSERT INTO menu_items (cafeteria_id, name, description, price, prep_time_min, image_url, is_available) VALUES
  (1, 'Chicken Biryani', 'Fragrant basmati rice with spiced chicken', 450, 12, NULL, 1),
  (1, 'Daal Chawal', 'Yellow daal tadka with steamed rice', 300, 10, NULL, 1),
  (1, 'Chicken Karahi Plate', 'Karahi with two tandoori rotis', 600, 15, NULL, 0),
  (1, 'Aloo Paratha', 'Stuffed paratha with achar and raita', 250, 8, NULL, 1),
  (1, 'Doodh Patti Chai', 'Classic Tapal doodh patti', 100, 4, NULL, 1),
  (2, 'Zinger Wrap', 'Crispy zinger strip, slaw and garlic mayo', 420, 10, NULL, 1),
  (2, 'Smash Beef Burger', 'Double smashed patty, cheddar, house sauce', 550, 12, NULL, 1),
  (2, 'Chicken Tikka Wrap', 'Grilled tikka, onions and mint chutney', 450, 10, NULL, 1),
  (2, 'Masala Fries', 'Crispy fries with masala seasoning', 200, 6, NULL, 1),
  (2, 'Fresh Lemonade', 'Chilled lemonade with mint', 150, 3, NULL, 1),
  (3, 'Halwa Puri', 'Puri with halwa, chana and aloo bhujia', 350, 10, NULL, 1),
  (3, 'Paratha Roll', 'Egg paratha roll with chutney', 300, 8, NULL, 1),
  (3, 'Chicken Tikka Paratha', 'Layered paratha with tikka filling', 400, 10, NULL, 1),
  (3, 'Karak Chai', 'Strong dhaba-style karak chai', 120, 5, NULL, 1),
  (3, 'Sweet Lassi', 'Thick chilled sweet lassi', 200, 3, NULL, 1),
  (4, 'Cappuccino', 'Double-shot espresso with steamed milk', 350, 5, NULL, 1),
  (4, 'Iced Latte', 'Espresso over milk and ice', 380, 5, NULL, 0),
  (4, 'Chicken Croissant', 'Buttery croissant with creamy chicken', 420, 7, NULL, 1),
  (4, 'Chocolate Brownie', 'Fudgy brownie square', 250, 2, NULL, 1),
  (4, 'Club Sandwich', 'Triple-decker club with fries', 450, 8, NULL, 1);

INSERT INTO pickup_slots (cafeteria_id, slot_start, slot_end, capacity, booked_count) VALUES
  (1, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:30:00'), 12, 1),
  (1, TIMESTAMP(CURDATE(), '12:30:00'), TIMESTAMP(CURDATE(), '13:00:00'), 12, 1),
  (1, TIMESTAMP(CURDATE(), '13:00:00'), TIMESTAMP(CURDATE(), '13:30:00'), 12, 0),
  (1, TIMESTAMP(CURDATE(), '13:30:00'), TIMESTAMP(CURDATE(), '14:00:00'), 12, 0),
  (2, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:30:00'), 10, 0),
  (2, TIMESTAMP(CURDATE(), '12:30:00'), TIMESTAMP(CURDATE(), '13:00:00'), 10, 1),
  (2, TIMESTAMP(CURDATE(), '13:00:00'), TIMESTAMP(CURDATE(), '13:30:00'), 10, 0),
  (2, TIMESTAMP(CURDATE(), '13:30:00'), TIMESTAMP(CURDATE(), '14:00:00'), 10, 0),
  (3, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:30:00'), 10, 1),
  (3, TIMESTAMP(CURDATE(), '12:30:00'), TIMESTAMP(CURDATE(), '13:00:00'), 10, 0),
  (3, TIMESTAMP(CURDATE(), '13:00:00'), TIMESTAMP(CURDATE(), '13:30:00'), 10, 0),
  (3, TIMESTAMP(CURDATE(), '13:30:00'), TIMESTAMP(CURDATE(), '14:00:00'), 10, 0),
  (4, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:30:00'), 8, 1),
  (4, TIMESTAMP(CURDATE(), '12:30:00'), TIMESTAMP(CURDATE(), '13:00:00'), 8, 0),
  (4, TIMESTAMP(CURDATE(), '13:00:00'), TIMESTAMP(CURDATE(), '13:30:00'), 8, 0),
  (4, TIMESTAMP(CURDATE(), '13:30:00'), TIMESTAMP(CURDATE(), '14:00:00'), 8, 0);

INSERT INTO vouchers (code, amount, status, created_by, created_at, redeemed_by, redeemed_at) VALUES
  ('RB-2K9X-A7QP', 2000, 'redeemed', 1, NOW() - INTERVAL 2 DAY, 6, NOW() - INTERVAL 600 MINUTE),
  ('RB-5M3T-H8WD', 2000, 'redeemed', 1, NOW() - INTERVAL 2 DAY, 7, NOW() - INTERVAL 590 MINUTE),
  ('RB-9C4N-L2ZR', 1000, 'redeemed', 1, NOW() - INTERVAL 2 DAY, 8, NOW() - INTERVAL 580 MINUTE),
  ('RB-3F8V-B6YE', 500, 'redeemed', 1, NOW() - INTERVAL 2 DAY, 8, NOW() - INTERVAL 400 MINUTE),
  ('RB-6J1S-K4MA', 500, 'redeemed', 1, NOW() - INTERVAL 2 DAY, 9, NOW() - INTERVAL 500 MINUTE),
  ('RB-8D2G-P5XU', 500, 'redeemed', 1, NOW() - INTERVAL 2 DAY, 10, NOW() - INTERVAL 480 MINUTE),
  ('RB-7K4M-9QX2', 1000, 'unused', 1, NOW() - INTERVAL 2 DAY, NULL, NULL),
  ('RB-1A5R-C9TN', 500, 'unused', 1, NOW() - INTERVAL 2 DAY, NULL, NULL),
  ('RB-4H7W-E3LB', 500, 'unused', 1, NOW() - INTERVAL 2 DAY, NULL, NULL),
  ('RB-2Z6Q-D8FJ', 1000, 'unused', 1, NOW() - INTERVAL 2 DAY, NULL, NULL),
  ('RB-9P3Y-M1VK', 2000, 'unused', 1, NOW() - INTERVAL 2 DAY, NULL, NULL),
  ('RB-5X8B-S7GC', 2000, 'unused', 1, NOW() - INTERVAL 2 DAY, NULL, NULL);

INSERT INTO orders (order_number, student_id, cafeteria_id, slot_id, estimated_ready_time, start_cooking_at, ready_at, collected_at, cancelled_at, status, total, created_at, updated_at) VALUES
  (101, 6, 1, 1, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:00:00') - INTERVAL 12 MINUTE, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:00:00') + INTERVAL 5 MINUTE, NULL, 'collected', 650, NOW() - INTERVAL 300 MINUTE, NOW()),
  (101, 6, 2, 6, TIMESTAMP(CURDATE(), '12:30:00'), TIMESTAMP(CURDATE(), '12:30:00') - INTERVAL 10 MINUTE, NULL, NULL, NULL, 'placed', 620, NOW() - INTERVAL 60 MINUTE, NOW()),
  (101, 7, 3, 9, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:00:00') - INTERVAL 10 MINUTE, TIMESTAMP(CURDATE(), '12:00:00'), NULL, NULL, 'ready', 940, NOW() - INTERVAL 150 MINUTE, NOW()),
  (102, 7, 1, 2, TIMESTAMP(CURDATE(), '12:30:00'), TIMESTAMP(CURDATE(), '12:30:00') - INTERVAL 10 MINUTE, NULL, NULL, NULL, 'preparing', 400, NOW() - INTERVAL 45 MINUTE, NOW()),
  (102, 7, 2, 7, TIMESTAMP(CURDATE(), '13:00:00'), TIMESTAMP(CURDATE(), '13:00:00') - INTERVAL 12 MINUTE, NULL, NULL, NOW() - INTERVAL 110 MINUTE, 'cancelled', 550, NOW() - INTERVAL 120 MINUTE, NOW()),
  (101, 8, 4, 13, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:00:00') - INTERVAL 5 MINUTE, TIMESTAMP(CURDATE(), '12:00:00'), TIMESTAMP(CURDATE(), '12:00:00') + INTERVAL 5 MINUTE, NULL, 'collected', 950, NOW() - INTERVAL 280 MINUTE, NOW());

INSERT INTO order_items (order_id, menu_item_id, quantity, unit_price, prep_time_min) VALUES
  (1, 1, 1, 450, 12),
  (1, 5, 2, 100, 4),
  (2, 6, 1, 420, 10),
  (2, 9, 1, 200, 6),
  (3, 11, 2, 350, 10),
  (3, 14, 2, 120, 5),
  (4, 2, 1, 300, 10),
  (4, 5, 1, 100, 4),
  (5, 7, 1, 550, 12),
  (6, 16, 2, 350, 5),
  (6, 19, 1, 250, 2);

INSERT INTO transactions (user_id, type, amount, balance_after, order_id, voucher_id, created_at) VALUES
  (6, 'voucher', 2000, 2000, NULL, 1, NOW() - INTERVAL 600 MINUTE),
  (7, 'voucher', 2000, 2000, NULL, 2, NOW() - INTERVAL 590 MINUTE),
  (8, 'voucher', 1000, 1000, NULL, 3, NOW() - INTERVAL 580 MINUTE),
  (9, 'voucher', 500, 500, NULL, 5, NOW() - INTERVAL 500 MINUTE),
  (10, 'voucher', 500, 500, NULL, 6, NOW() - INTERVAL 480 MINUTE),
  (8, 'voucher', 500, 1500, NULL, 4, NOW() - INTERVAL 400 MINUTE),
  (6, 'purchase', 650, 1350, 1, NULL, NOW() - INTERVAL 300 MINUTE),
  (8, 'purchase', 950, 550, 6, NULL, NOW() - INTERVAL 280 MINUTE),
  (10, 'cashout', 500, 0, NULL, NULL, NOW() - INTERVAL 200 MINUTE),
  (7, 'purchase', 940, 1060, 3, NULL, NOW() - INTERVAL 150 MINUTE),
  (7, 'purchase', 550, 510, 5, NULL, NOW() - INTERVAL 120 MINUTE),
  (7, 'refund', 550, 1060, 5, NULL, NOW() - INTERVAL 110 MINUTE),
  (6, 'purchase', 620, 730, 2, NULL, NOW() - INTERVAL 60 MINUTE),
  (7, 'purchase', 400, 660, 4, NULL, NOW() - INTERVAL 45 MINUTE);