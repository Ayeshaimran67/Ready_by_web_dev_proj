CREATE DATABASE IF NOT EXISTS readyby_db;
USE readyby_db;

CREATE TABLE IF NOT EXISTS users (
  user_id INT AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(100) NOT NULL,
  student_id VARCHAR(20) UNIQUE NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('student', 'staff', 'admin') DEFAULT 'student',
  balance DECIMAL(10, 2) DEFAULT 0.00,
  cafeteria_id INT NULL,
  must_reset_password BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cafeterias (
  cafeteria_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  location VARCHAR(150) NOT NULL,
  is_open BOOLEAN DEFAULT TRUE,
  kitchen_status ENUM('normal', 'busy', 'very_busy') DEFAULT 'normal',
  max_orders_per_slot INT DEFAULT 10
);

CREATE TABLE IF NOT EXISTS menu_items (
  item_id INT AUTO_INCREMENT PRIMARY KEY,
  cafeteria_id INT NOT NULL,
  name VARCHAR(100) NOT NULL,
  category ENUM('Meals', 'Snacks', 'Beverages') DEFAULT 'Meals',
  description VARCHAR(255),
  price DECIMAL(10, 2) NOT NULL,
  prep_time_mins INT NOT NULL,
  is_available BOOLEAN DEFAULT TRUE,
  FOREIGN KEY (cafeteria_id) REFERENCES cafeterias(cafeteria_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS orders (
  order_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  cafeteria_id INT NOT NULL,
  pickup_time VARCHAR(30) NOT NULL,
  estimated_ready VARCHAR(30) NOT NULL,
  cooking_starts VARCHAR(30) NOT NULL,
  total_amount DECIMAL(10, 2) NOT NULL,
  status ENUM('placed', 'preparing', 'ready', 'collected', 'cancelled') DEFAULT 'placed',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id),
  FOREIGN KEY (cafeteria_id) REFERENCES cafeterias(cafeteria_id)
);

CREATE TABLE IF NOT EXISTS order_items (
  order_item_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  item_id INT NOT NULL,
  quantity INT NOT NULL,
  price_at_order DECIMAL(10, 2) NOT NULL,
  FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
  FOREIGN KEY (item_id) REFERENCES menu_items(item_id)
);

CREATE TABLE IF NOT EXISTS vouchers (
  voucher_id INT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(30) NOT NULL UNIQUE,
  amount DECIMAL(10, 2) NOT NULL,
  is_redeemed BOOLEAN DEFAULT FALSE,
  redeemed_by INT NULL,
  FOREIGN KEY (redeemed_by) REFERENCES users(user_id)
);

INSERT INTO cafeterias (name, location, is_open, max_orders_per_slot) VALUES
('Tapal Cafeteria', 'Main Campus • Meals & Chai', TRUE, 12),
('Gritto', 'Central Courtyard • Grills & Wraps', TRUE, 10),
('Sky Dhaba', 'Rooftop Terrace • Desi & Paratha', TRUE, 10),
('Cafe2Go', 'Student Lounge • Coffee & Snacks', FALSE, 8);
