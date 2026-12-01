-- =====================================================================
-- ReadyBy: dummy data. Requires the tables from schema.sql.
-- Run:  node server/setup-db.js seed     (or: mysql -u root -p < seed.sql)
-- Safe to re-run: it empties every table first, then reloads the data.
-- =====================================================================
USE readyby_db;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE transactions;
TRUNCATE TABLE order_items;
TRUNCATE TABLE orders;
TRUNCATE TABLE vouchers;
TRUNCATE TABLE pickup_slots;
TRUNCATE TABLE menu_items;
TRUNCATE TABLE users;
TRUNCATE TABLE cafeterias;
TRUNCATE TABLE university_students;
SET FOREIGN_KEY_CHECKS = 1;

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

INSERT INTO cafeterias (cafeteria_id, name, location, is_open, busy_level, opens_at, closes_at, default_slot_limit) VALUES
  (1, 'Tapal', 'Main Campus • Meals & Chai', 1, 'normal', '08:30:00', '18:30:00', 12),
  (2, 'Gritto', 'Central Courtyard • Grills & Wraps', 1, 'busy', '09:00:00', '17:00:00', 10),
  (3, 'Sky Dhaba', 'Rooftop Terrace • Desi & Paratha', 1, 'very_busy', '08:45:00', '13:00:00', 10),
  (4, 'Cafe 2 Go', 'Student Lounge • Coffee & Snacks', 1, 'normal', '10:00:00', '17:00:00', 8);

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
  (1, 'Chicken Biryani', 'Fragrant basmati rice with spiced chicken', 450, 12, 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=600&q=80', 1),
  (1, 'Daal Chawal', 'Yellow daal tadka with steamed rice', 300, 10, 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=600&q=80', 1),
  (1, 'Chicken Karahi Plate', 'Karahi with two tandoori rotis', 600, 15, 'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=600&q=80', 0),
  (1, 'Aloo Paratha', 'Stuffed paratha with achar and raita', 250, 8, 'https://images.unsplash.com/photo-1626074353765-517a681e40be?auto=format&fit=crop&w=600&q=80', 1),
  (1, 'Doodh Patti Chai', 'Classic Tapal doodh patti', 100, 4, 'https://images.unsplash.com/photo-1561336313-0bd5e0b27ec8?auto=format&fit=crop&w=600&q=80', 1),
  (2, 'Zinger Wrap', 'Crispy zinger strip, slaw and garlic mayo', 420, 10, 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?auto=format&fit=crop&w=600&q=80', 1),
  (2, 'Smash Beef Burger', 'Double smashed patty, cheddar, house sauce', 550, 12, 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=600&q=80', 1),
  (2, 'Chicken Tikka Wrap', 'Grilled tikka, onions and mint chutney', 450, 10, 'https://images.unsplash.com/photo-1529006557810-274b9b2fc783?auto=format&fit=crop&w=600&q=80', 1),
  (2, 'Masala Fries', 'Crispy fries with masala seasoning', 200, 6, 'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?auto=format&fit=crop&w=600&q=80', 1),
  (2, 'Fresh Lemonade', 'Chilled lemonade with mint', 150, 3, 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?auto=format&fit=crop&w=600&q=80', 1),
  (3, 'Halwa Puri', 'Puri with halwa, chana and aloo bhujia', 350, 10, 'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&w=600&q=80', 1),
  (3, 'Paratha Roll', 'Egg paratha roll with chutney', 300, 8, 'https://images.unsplash.com/photo-1606491956689-2ea866880c84?auto=format&fit=crop&w=600&q=80', 1),
  (3, 'Chicken Tikka Paratha', 'Layered paratha with tikka filling', 400, 10, 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?auto=format&fit=crop&w=600&q=80', 1),
  (3, 'Karak Chai', 'Strong dhaba-style karak chai', 120, 5, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?auto=format&fit=crop&w=600&q=80', 1),
  (3, 'Sweet Lassi', 'Thick chilled sweet lassi', 200, 3, 'https://images.unsplash.com/photo-1571091718767-18b5b1457add?auto=format&fit=crop&w=600&q=80', 1),
  (4, 'Cappuccino', 'Double-shot espresso with steamed milk', 350, 5, 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?auto=format&fit=crop&w=600&q=80', 1),
  (4, 'Iced Latte', 'Espresso over milk and ice', 380, 5, 'https://images.unsplash.com/photo-1517701604599-bb29b565090c?auto=format&fit=crop&w=600&q=80', 0),
  (4, 'Chicken Croissant', 'Buttery croissant with creamy chicken', 420, 7, 'https://images.unsplash.com/photo-1555507036-ab1f4038808a?auto=format&fit=crop&w=600&q=80', 1),
  (4, 'Chocolate Brownie', 'Fudgy brownie square', 250, 2, 'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?auto=format&fit=crop&w=600&q=80', 1),
  (4, 'Club Sandwich', 'Triple-decker club with fries', 450, 8, 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?auto=format&fit=crop&w=600&q=80', 1);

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
  (4, TIMESTAMP(CURDATE(), '13:30:00'), TIMESTAMP(CURDATE(), '14:00:00'), 8, 0),
  (4, TIMESTAMP(CURDATE(), '21:30:00'), TIMESTAMP(CURDATE(), '22:00:00'), 8, 0);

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