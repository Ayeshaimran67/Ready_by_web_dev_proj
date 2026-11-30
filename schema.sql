-- =====================================================================
-- ReadyBy: MySQL schema (tables only; matches the ERD / data dictionary)
-- Run:  node server/setup-db.js schema     (or: mysql -u root -p < schema.sql)
-- Then load the dummy data from seed.sql.
-- WARNING: drops and recreates readyby_db, so re-running erases all data.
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