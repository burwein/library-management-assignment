-- library_management.sql
-- Library Management System schema (MySQL / InnoDB)
-- Save as library_management.sql and run in MySQL

-- 1) Create database and use it
CREATE DATABASE IF NOT EXISTS library_management
  CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_unicode_ci;
USE library_management;

-- 2) Authors (many-to-many with books)
CREATE TABLE authors (
  author_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  bio TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 3) Publishers
CREATE TABLE publishers (
  publisher_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL UNIQUE,
  address VARCHAR(512),
  website VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 4) Categories / Genres
CREATE TABLE categories (
  category_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description VARCHAR(512)
) ENGINE=InnoDB;

-- 5) Books (bibliographic info)
CREATE TABLE books (
  book_id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(512) NOT NULL,
  isbn VARCHAR(20) UNIQUE,              -- ISBN-10 or ISBN-13 (store as text)
  publisher_id INT,
  category_id INT,
  publication_year YEAR,
  language VARCHAR(50) DEFAULT 'English',
  summary TEXT,
  total_copies INT DEFAULT 0,           -- convenience field (can be updated/tracked)
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_books_publisher FOREIGN KEY (publisher_id)
    REFERENCES publishers (publisher_id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_books_category FOREIGN KEY (category_id)
    REFERENCES categories (category_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 6) Junction table for book authors (many-to-many)
CREATE TABLE book_authors (
  book_id INT NOT NULL,
  author_id INT NOT NULL,
  author_order SMALLINT DEFAULT 1, -- ordering of authors
  PRIMARY KEY (book_id, author_id),
  CONSTRAINT fk_ba_book FOREIGN KEY (book_id)
    REFERENCES books (book_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ba_author FOREIGN KEY (author_id)
    REFERENCES authors (author_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 7) Physical copies of books (track each copy separately)
CREATE TABLE copies (
  copy_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  accession_number VARCHAR(50) NOT NULL UNIQUE, -- library-specific id
  acquisition_date DATE,
  condition ENUM('New','Good','Fair','Poor','Damaged') DEFAULT 'Good',
  location VARCHAR(255), -- e.g., "Shelf A3"
  status ENUM('available','on_loan','reserved','lost','maintenance') DEFAULT 'available',
  CONSTRAINT fk_copies_book FOREIGN KEY (book_id)
    REFERENCES books (book_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 8) Members (library patrons)
CREATE TABLE members (
  member_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) UNIQUE,
  phone VARCHAR(30),
  address VARCHAR(512),
  joined_date DATE DEFAULT (CURRENT_DATE),
  status ENUM('active','inactive','suspended') DEFAULT 'active',
  UNIQUE KEY uq_member_contact (email, phone)
) ENGINE=InnoDB;

-- 9) Staff (librarians/admins)
CREATE TABLE staff (
  staff_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) UNIQUE,
  phone VARCHAR(30),
  role VARCHAR(100), -- e.g., Librarian, Admin
  hired_date DATE,
  status ENUM('active','inactive') DEFAULT 'active'
) ENGINE=InnoDB;

-- 10) Loans (tracks lending of a specific copy to a member)
CREATE TABLE loans (
  loan_id INT AUTO_INCREMENT PRIMARY KEY,
  copy_id INT NOT NULL,
  member_id INT NOT NULL,
  staff_issued_id INT,  -- staff who issued the loan
  loan_date DATETIME DEFAULT CURRENT_TIMESTAMP,
  due_date DATETIME NOT NULL,
  return_date DATETIME,
  staff_returned_id INT, -- staff who processed return
  fine_amount DECIMAL(8,2) DEFAULT 0.00,
  status ENUM('active','returned','overdue','lost') DEFAULT 'active',
  CONSTRAINT fk_loans_copy FOREIGN KEY (copy_id)
    REFERENCES copies (copy_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_loans_member FOREIGN KEY (member_id)
    REFERENCES members (member_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_loans_staff_issue FOREIGN KEY (staff_issued_id)
    REFERENCES staff (staff_id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_loans_staff_return FOREIGN KEY (staff_returned_id)
    REFERENCES staff (staff_id) ON DELETE SET NULL ON UPDATE CASCADE,
  INDEX idx_loans_member (member_id),
  INDEX idx_loans_copy (copy_id),
  INDEX idx_loans_status (status)
) ENGINE=InnoDB;

-- 11) Reservations (member reserves a book; not a specific copy usually)
CREATE TABLE reservations (
  reservation_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  member_id INT NOT NULL,
  reservation_date DATETIME DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME, -- optional
  status ENUM('active','fulfilled','cancelled','expired') DEFAULT 'active',
  CONSTRAINT fk_res_book FOREIGN KEY (book_id)
    REFERENCES books (book_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_res_member FOREIGN KEY (member_id)
    REFERENCES members (member_id) ON DELETE CASCADE ON UPDATE CASCADE,
  UNIQUE KEY uq_res_member_book (book_id, member_id)
) ENGINE=InnoDB;

-- 12) Logs / Activity (optional: actions for audit)
CREATE TABLE activity_logs (
  log_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  actor_type ENUM('member','staff','system') NOT NULL,
  actor_id INT,
  action VARCHAR(255) NOT NULL,
  action_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  details TEXT
) ENGINE=InnoDB;

-- 13) Optional: penalties/fines history
CREATE TABLE fines (
  fine_id INT AUTO_INCREMENT PRIMARY KEY,
  loan_id INT NOT NULL,
  amount DECIMAL(8,2) NOT NULL,
  issued_on DATE DEFAULT CURRENT_DATE,
  paid_on DATE,
  status ENUM('unpaid','paid','waived') DEFAULT 'unpaid',
  CONSTRAINT fk_fines_loan FOREIGN KEY (loan_id)
    REFERENCES loans (loan_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 14) Useful indexes (already some added above). Add a couple more:
CREATE INDEX idx_books_title ON books (title(100));
CREATE INDEX idx_books_isbn ON books (isbn);
CREATE INDEX idx_members_email ON members (email);

-- 15) Example constraints / triggers (optional / illustrative)
-- Note: triggers require delimiter change; commented out but here as example
/*
DELIMITER $$
CREATE TRIGGER trg_increment_total_copies_after_insert_copy
AFTER INSERT ON copies
FOR EACH ROW
BEGIN
  UPDATE books SET total_copies = total_copies + 1 WHERE book_id = NEW.book_id;
END$$
DELIMITER ;
*/

-- 16) Sample data (small set) — OPTIONAL (uncomment to insert)
-- INSERT INTO publishers (name) VALUES ('Acme Publishing'), ('Open Books Ltd');
-- INSERT INTO categories (name) VALUES ('Fiction'), ('Non-Fiction'), ('Education');
-- INSERT INTO authors (first_name, last_name) VALUES ('Chinua','Achebe'), ('Ngugi','wa Thiong''o');
-- INSERT INTO books (title, isbn, publisher_id, category_id, publication_year) VALUES
--   ('Things Fall Apart','9780140445926', 1, 1, 1958),
--   ('Decolonising the Mind','9780706902162', 2, 3, 1986);

-- INSERT INTO book_authors (book_id, author_id) VALUES (1,1), (2,2);

-- INSERT INTO copies (book_id, accession_number, acquisition_date, location) VALUES
--   (1,'AC-0001','2023-01-15','Shelf A1'), (1,'AC-0002','2023-03-22','Shelf A1'), (2,'AC-0003','2024-02-12','Shelf B2');

-- INSERT INTO members (first_name,last_name,email,phone,address) VALUES ('Jane','Doe','jane@example.com','+254700000001','Kawangware'), ('John','Kariuki','john@example.com','+254700000002','Kawangware');

-- INSERT INTO staff (first_name,last_name,email,role) VALUES ('Lina','Mwangi','lina@library.org','Librarian');

-- INSERT INTO loans (copy_id, member_id, staff_issued_id, loan_date, due_date) VALUES (1,1,1, NOW(), DATE_ADD(NOW(), INTERVAL 14 DAY));

-- End of schema
