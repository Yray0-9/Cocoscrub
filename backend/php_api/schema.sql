-- Database: agrilink_db
CREATE DATABASE IF NOT EXISTS agrilink_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE agrilink_db;

-- Users table for customers (admin to be added later)
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(160) NOT NULL UNIQUE,
  phone VARCHAR(40) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  address TEXT,
  profile_image LONGTEXT NULL,
  user_type ENUM('customer','admin') NOT NULL DEFAULT 'customer',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
