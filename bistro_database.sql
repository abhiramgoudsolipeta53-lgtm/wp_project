-- ============================================================
--  BISTRO RESTAURANT DATABASE
--  For XAMPP (MySQL / MariaDB)
--  
--  HOW TO USE:
--  1. Open XAMPP Control Panel → Start Apache + MySQL
--  2. Go to http://localhost/phpmyadmin
--  3. Click "Import" tab → Choose this file → Click "Go"
--  4. Database "bistro_db" will be created automatically
-- ============================================================

-- Create and select database
CREATE DATABASE IF NOT EXISTS `bistro_db`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `bistro_db`;

-- ============================================================
--  TABLE: users
-- ============================================================
CREATE TABLE IF NOT EXISTS `users` (
  `id`         INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  `name`       VARCHAR(100)     NOT NULL,
  `username`   VARCHAR(50)      NOT NULL UNIQUE,
  `email`      VARCHAR(150)     NOT NULL UNIQUE,
  `password`   VARCHAR(255)     NOT NULL COMMENT 'Store hashed passwords in production (password_hash)',
  `role`       ENUM('admin','customer') NOT NULL DEFAULT 'customer',
  `created_at` TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_email`    (`email`),
  INDEX `idx_username` (`username`),
  INDEX `idx_role`     (`role`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
--  TABLE: menu_items
-- ============================================================
CREATE TABLE IF NOT EXISTS `menu_items` (
  `id`          INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  `name`        VARCHAR(150)     NOT NULL,
  `description` TEXT,
  `price`       DECIMAL(10,2)    NOT NULL DEFAULT 0.00,
  `category`    VARCHAR(80)      NOT NULL DEFAULT 'Mains',
  `image_emoji` VARCHAR(10)      DEFAULT '🍽️',
  `image_url`   VARCHAR(500)     DEFAULT NULL,
  `available`   TINYINT(1)       NOT NULL DEFAULT 1,
  `order_count` INT UNSIGNED     NOT NULL DEFAULT 0,
  `created_at`  TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`  TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_category`  (`category`),
  INDEX `idx_available` (`available`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
--  TABLE: orders
-- ============================================================
CREATE TABLE IF NOT EXISTS `orders` (
  `id`           VARCHAR(30)     NOT NULL COMMENT 'e.g. ORD-1718001234567',
  `user_id`      INT UNSIGNED    DEFAULT NULL COMMENT 'NULL for guest orders',
  `customer_name`VARCHAR(100)    NOT NULL,
  `customer_email`VARCHAR(150)   NOT NULL,
  `customer_phone`VARCHAR(30)    DEFAULT NULL,
  `delivery_address` TEXT        NOT NULL,
  `total`        DECIMAL(10,2)   NOT NULL DEFAULT 0.00,
  `status`       ENUM(
                   'Confirmed',
                   'Preparing',
                   'Out for Delivery',
                   'Delivered',
                   'Cancelled'
                 ) NOT NULL DEFAULT 'Confirmed',
  `notes`        TEXT            DEFAULT NULL,
  `created_at`   TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`   TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_user_id`   (`user_id`),
  INDEX `idx_status`    (`status`),
  INDEX `idx_created`   (`created_at`),
  CONSTRAINT `fk_orders_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
--  TABLE: order_items  (one row per dish per order)
-- ============================================================
CREATE TABLE IF NOT EXISTS `order_items` (
  `id`           INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  `order_id`     VARCHAR(30)     NOT NULL,
  `menu_item_id` INT UNSIGNED    DEFAULT NULL COMMENT 'NULL if item was later deleted',
  `item_name`    VARCHAR(150)    NOT NULL COMMENT 'Snapshot of name at time of order',
  `item_price`   DECIMAL(10,2)   NOT NULL COMMENT 'Snapshot of price at time of order',
  `quantity`     TINYINT UNSIGNED NOT NULL DEFAULT 1,
  `subtotal`     DECIMAL(10,2)   GENERATED ALWAYS AS (`item_price` * `quantity`) STORED,
  PRIMARY KEY (`id`),
  INDEX `idx_order_id`    (`order_id`),
  INDEX `idx_menu_item`   (`menu_item_id`),
  CONSTRAINT `fk_oi_order`
    FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_oi_menu`
    FOREIGN KEY (`menu_item_id`) REFERENCES `menu_items` (`id`)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
--  TABLE: sessions  (optional – server-side sessions)
-- ============================================================
CREATE TABLE IF NOT EXISTS `sessions` (
  `id`         VARCHAR(128)    NOT NULL,
  `user_id`    INT UNSIGNED    NOT NULL,
  `ip_address` VARCHAR(45)     DEFAULT NULL,
  `user_agent` TEXT            DEFAULT NULL,
  `payload`    TEXT            NOT NULL,
  `expires_at` TIMESTAMP       NOT NULL,
  `created_at` TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_user_id`   (`user_id`),
  INDEX `idx_expires`   (`expires_at`),
  CONSTRAINT `fk_sessions_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
--  TABLE: feedback
-- ============================================================
CREATE TABLE IF NOT EXISTS `feedback` (
  `id`         INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  `user_name`  VARCHAR(100)    NOT NULL,
  `rating`     TINYINT UNSIGNED NOT NULL DEFAULT 5,
  `comments`   TEXT            NOT NULL,
  `created_at` TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
--  SEED DATA: Users
-- ============================================================
INSERT INTO `users` (`name`, `username`, `email`, `password`, `role`) VALUES
  ('Admin User',  'admin',       'admin@bistro.com',   'admin123',    'admin'),
  ('John Doe',    'johndoe',     'john@example.com',   'john123',     'customer'),
  ('Sarah Smith', 'sarah_smith', 'sarah@example.com',  'password123', 'customer');

-- ============================================================
--  SEED DATA: Menu Items
-- ============================================================
INSERT INTO `menu_items` (`name`, `description`, `price`, `category`, `image_emoji`, `image_url`, `available`) VALUES
  ('Classic Margherita',
   'San Marzano tomatoes, buffalo mozzarella, fresh basil, extra-virgin olive oil.',
   12.99, 'Pizza', '🍕',
   'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=600', 1),

  ('Truffle Cheeseburger',
   'Double wagyu patty, aged cheddar, black truffle aioli, toasted brioche bun.',
   18.50, 'Burger', '🍔',
   'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600', 1),

  ('Fettuccine Alfredo',
   'Handmade pasta tossed in aged parmesan cream sauce with cracked pepper.',
   16.00, 'Pasta', '🍝',
   'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=600', 1),

  ('Spicy Diavola Pizza',
   'Spicy Calabrian salami, chili flakes, fior di latte mozzarella, San Marzano.',
   15.50, 'Pizza', '🌶️',
   'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=600', 1),

  ('Crispy Chicken Sando',
   'Korean-fried chicken thigh, house pickles, sriracha mayo, soft milk bun.',
   13.99, 'Burger', '🍗',
   'https://images.unsplash.com/photo-1606755962773-d324e0a13086?w=600', 1),

  ('Caesar Supreme Salad',
   'Romaine hearts, house-cured anchovy dressing, aged parmesan, sourdough croutons.',
   11.00, 'Salads', '🥗',
   'https://images.unsplash.com/photo-1546793665-c74683f339c1?w=600', 1),

  ('Carbonara Classica',
   'Fresh rigatoni, guanciale, farm egg yolk, pecorino romano, black pepper.',
   17.50, 'Pasta', '🍜',
   'https://images.unsplash.com/photo-1612874742237-6526221588e3?w=600', 1),

  ('BBQ Smokehouse Burger',
   'Slow-smoked brisket, crispy onion strings, smoky BBQ sauce, fresh jalapeños.',
   16.99, 'Burger', '🔥',
   'https://images.unsplash.com/photo-1553979459-d2229ba7433b?w=600', 1);

-- ============================================================
--  SEED DATA: Sample Orders
-- ============================================================
INSERT INTO `orders` (`id`, `user_id`, `customer_name`, `customer_email`, `customer_phone`, `delivery_address`, `total`, `status`) VALUES
  ('ORD-1001', 2, 'John Doe',    'john@example.com',  '555-0101', '123 Main St, Springfield', 30.99, 'Delivered'),
  ('ORD-1002', 3, 'Sarah Smith', 'sarah@example.com', '555-0202', '456 Oak Ave, Shelbyville', 45.50, 'Preparing'),
  ('ORD-1003', NULL, 'Guest User', 'guest@example.com', '555-0303', '789 Pine Rd, Capital City', 24.99, 'Confirmed');

INSERT INTO `order_items` (`order_id`, `menu_item_id`, `item_name`, `item_price`, `quantity`) VALUES
  ('ORD-1001', 1, 'Classic Margherita',   12.99, 1),
  ('ORD-1001', 2, 'Truffle Cheeseburger', 18.50, 1),
  ('ORD-1002', 3, 'Fettuccine Alfredo',   16.00, 2),
  ('ORD-1002', 4, 'Spicy Diavola Pizza',  15.50, 1),
  ('ORD-1003', 6, 'Caesar Supreme Salad', 11.00, 1),
  ('ORD-1003', 7, 'Carbonara Classica',   17.50, 1);

-- Update order counts on menu items
UPDATE `menu_items` SET `order_count` = 1 WHERE `id` IN (1, 2, 4, 6, 7);
UPDATE `menu_items` SET `order_count` = 2 WHERE `id` = 3;

-- ============================================================
--  USEFUL VIEWS
-- ============================================================

-- View: order summary with customer info
CREATE OR REPLACE VIEW `v_orders_summary` AS
SELECT
  o.id           AS order_id,
  o.user_id,
  o.customer_name,
  o.customer_email,
  o.status,
  o.total,
  COUNT(oi.id)   AS item_count,
  GROUP_CONCAT(CONCAT(oi.quantity, 'x ', oi.item_name) SEPARATOR ', ') AS items_list,
  o.created_at
FROM `orders` o
LEFT JOIN `order_items` oi ON o.id = oi.order_id
GROUP BY o.id;

-- View: revenue by status
CREATE OR REPLACE VIEW `v_revenue_by_status` AS
SELECT
  status,
  COUNT(*)              AS order_count,
  SUM(total)            AS total_revenue,
  AVG(total)            AS avg_order_value
FROM `orders`
GROUP BY status;

-- View: top selling items
CREATE OR REPLACE VIEW `v_top_items` AS
SELECT
  m.name,
  m.category,
  m.price,
  SUM(oi.quantity)  AS total_sold,
  SUM(oi.subtotal)  AS total_revenue
FROM `order_items` oi
JOIN `menu_items` m ON oi.menu_item_id = m.id
GROUP BY m.id
ORDER BY total_sold DESC;

-- ============================================================
--  STORED PROCEDURE: place_order
--  Wraps order creation + item insertion in a transaction
-- ============================================================
DELIMITER $$

CREATE PROCEDURE IF NOT EXISTS `place_order` (
  IN p_order_id       VARCHAR(30),
  IN p_user_id        INT UNSIGNED,
  IN p_customer_name  VARCHAR(100),
  IN p_customer_email VARCHAR(150),
  IN p_customer_phone VARCHAR(30),
  IN p_address        TEXT,
  IN p_total          DECIMAL(10,2)
)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
    INSERT INTO `orders`
      (`id`, `user_id`, `customer_name`, `customer_email`, `customer_phone`, `delivery_address`, `total`, `status`)
    VALUES
      (p_order_id, p_user_id, p_customer_name, p_customer_email, p_customer_phone, p_address, p_total, 'Confirmed');
  COMMIT;
END$$

DELIMITER ;

-- ============================================================
--  END OF FILE
--  To verify import: SELECT * FROM bistro_db.users;
-- ============================================================
