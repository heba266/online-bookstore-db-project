CREATE DATABASE online_bookstore;
 USE online_bookstore;

  CREATE TABLE account(
    account_id INT  AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(255) NOT NULL UNIQUE,
    `password` VARCHAR(255) NOT NULL,
    `type` ENUM('ADMIN', 'CUSTOMER') NOT null
 );

   CREATE TABLE publisher(
    publisher_id INT  AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(255) NOT NULL,
    `address` VARCHAR(255) NOT NULL,
    phone VARCHAR(255) NOT NULL
 );

  CREATE TABLE author(
    author_id INT  AUTO_INCREMENT PRIMARY KEY,
    author_name VARCHAR(255) NOT NULL
 );

 CREATE TABLE book(
    isbn VARCHAR(255) PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    selling_price FLOAT NOT NULL CHECK (selling_price >0),
    category ENUM('Science', 'Art', 'Religion', 'History', 'Geography') NOT NULL,
    stock_level INT NOT NULL CHECK(stock_level >= 0),
    threshold INT NOT NULL CHECK(threshold >= 0),
    publisher_id INT NOT NULL,
    publication_year SMALLINT,
    
    Foreign Key (publisher_id) REFERENCES publisher(publisher_id)
 );

 CREATE TABLE wrote_book(
    author_id INT,
    book_isbn VARCHAR(255),

    PRIMARY key (author_id, book_isbn),
    FOREIGN KEY author_id REFERENCES author(author_id),
    FOREIGN KEY book_isbn REFERENCES book(isbn)
 );

  CREATE TABLE customer(
    customer_id INT  AUTO_INCREMENT PRIMARY KEY,
    account_id INT NOT NULL,
    city VARCHAR(255) NOT NULL,
    signup_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    Foreign Key (account_id) REFERENCES account(account_id)
 );

 CREATE TABLE admin(
    admin_id INT  AUTO_INCREMENT PRIMARY KEY,
    account_id INT NOT NULL,

    Foreign Key (account_id) REFERENCES account(account_id)
 );

 CREATE TABLE shopping_cart(
    cart_id INT  AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL UNIQUE,  --customer cannot have multiple carts, a customer in unique to cart
    
    Foreign Key (customer_id) REFERENCES customer(customer_id)
 );

 CREATE TABLE orders(
    order_id INT  AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status ENUM('CREATED', 'PAID', 'CANCELLED') NOT NULL,
    total_price FLOAT NOT NULL CHECK(total_price >= 0),

    Foreign Key (customer_id) REFERENCES customer(customer_id)
 );


 CREATE TABLE order_item(
    order_id INT NOT NULL,
    book_isbn VARCHAR(255) NOT NULL,
    unit_price FLOAT NOT NULL,
    quantity INT NOT NULL check(quantity > 0),

    PRIMARY KEY (book_isbn,order_id),
    Foreign Key (order_id) REFERENCES orders(order_id),
    Foreign Key (book_isbn) REFERENCES book(isbn)
 );

  CREATE TABLE cart_item(
    cart_id INT NOT NULL,
    book_isbn VARCHAR(255) NOT NULL,
    quantity INT NOT NULL check(quantity > 0),
    unit_price FLOAT NOT NULL,

    PRIMARY KEY (book_isbn,cart_id),
    Foreign Key (cart_id) REFERENCES shopping_cart(cart_id),
    Foreign Key (book_isbn) REFERENCES book(isbn)
 );

  CREATE TABLE pub_orders(
    order_id INT  AUTO_INCREMENT PRIMARY KEY,
    book_isbn VARCHAR(255) NOT NULL,
    publisher_id INT NOT NULL,
    quantity INT NOT NULL check(quantity > 0),
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status ENUM('UNCONFIRMED', 'CONFIRMED') NOT NULL,

    Foreign Key (publisher_id) REFERENCES publisher(publisher_id),
    Foreign Key (book_isbn) REFERENCES book(isbn)
 );

 CREATE TABLE payment(
   payment_id INT  AUTO_INCREMENT PRIMARY KEY,
   order_id INT NOT NULL,
   payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
   spent_amount FLOAT NOT NULL check(spent_amount > 0),
   credit_num VARCHAR(255) NOT NULL,   --should make it secure
   `expiry_date` DATE NOT NULL,

   Foreign Key (order_id) REFERENCES orders(order_id)

 );
   


/*triggers*/

DELIMITER //

CREATE Trigger check_neg before UPDATE on book
FOR EACH ROW
BEGIN
   IF NEW.stock_level < 0 THEN
      SIGNAL SQLSTATE '45000'   --msg should be included inside signal body
      SET MESSAGE_TEXT = 'stock_level can not become negative';
   END IF;
END//

DELIMITER;

DELIMITER //
CREATE TRIGGER publisher_orders AFTER UPDATE on book
FOR EACH ROW
BEGIN
   IF OLD.stock_level >= OLD.threshold AND NEW.stock_level < NEW.threshold THEN
      INSERT INTO pub_orders(quantity, publisher_id, book_isbn, order_status) VALUES (15, NEW.publisher_id, NEW.isbn, 'UNCONFIRMED');
   END IF;
END//
DELIMITER;

DELIMITER //
CREATE TRIGGER add_pub_books AFTER UPDATE on pub_orders
FOR EACH ROW
BEGIN
   IF NEW.order_status = 'CONFIRMED' AND OLD.order_status = 'UNCONFIRMED' THEN  -- to make sure we only add books in that case , not on every update
      UPDATE  book SET stock_level = stock_level + NEW.quantity
         WHERE isbn = NEW.book_isbn ;
   END IF;
END//
DELIMITER;

DELIMITER //
CREATE TRIGGER deduct_stock AFTER UPDATE on orders
FOR EACH ROW
BEGIN
   IF NEW.order_status = 'PAID' and OLD.order_status <> 'PAID' THEN
      UPDATE book AS b JOIN order_item AS oi ON b.isbn = oi.book_isbn
      SET b.stock_level = b.stock_level - oi.quantity
      WHERE oi.order_id = NEW.order_id;
   END IF;
END//

DELIMITER;

/*data insertion*/
 

INSERT INTO account (username, password, type) VALUES
('admin1', 'admin123', 'ADMIN'),
('heba_user', 'pass123', 'CUSTOMER'),
('omar_user', 'pass456', 'CUSTOMER');
 

INSERT INTO publisher (`name`, `address`, phone) VALUES
('Pearson', 'London, UK', '111-222-333'),
('OReilly', 'California, USA', '444-555-666'),
('Oxford Press', 'Oxford, UK', '777-888-999');
 

INSERT INTO author (author_name) VALUES
('Isaac Newton'),
('Stephen Hawking'),
('Yuval Noah Harari'),
('Plato'),
('Ibn Khaldun');
 

INSERT INTO book 
(isbn, title, selling_price, category, stock_level, threshold, publisher_id, publication_year)
VALUES
('ISBN001', 'A Brief History of Time', 150.00, 'Science', 20, 5, 2, 1988),
('ISBN002', 'Sapiens', 200.00, 'History', 10, 3, 3, 2011),
('ISBN003', 'The Republic', 120.00, 'Art', 8, 4, 1, -380),
('ISBN004', 'Muqaddimah', 180.00, 'Religion', 6, 2, 3, 1377);
 

INSERT INTO wrote_book (author_id, book_isbn) VALUES
(2, 'ISBN001'),
(3, 'ISBN002'),
(4, 'ISBN003'),
(5, 'ISBN004');
 

INSERT INTO customer (account_id, city) VALUES
(2, 'Cairo'),
(3, 'Alexandria');


INSERT INTO admin (account_id) VALUES
(1);
 

INSERT INTO shopping_cart (customer_id) VALUES
(1),
(2);


INSERT INTO cart_item (cart_id, book_isbn, quantity, unit_price) VALUES
(1, 'ISBN001', 2, 150.00),
(1, 'ISBN002', 1, 200.00),
(2, 'ISBN003', 1, 120.00);
 

INSERT INTO orders (customer_id, order_status, total_price) VALUES
(1, 'CREATED', 500.00),
(2, 'CREATED', 120.00);
 

INSERT INTO order_item (order_id, book_isbn, unit_price, quantity) VALUES
(1, 'ISBN001', 150.00, 2),
(1, 'ISBN002', 200.00, 1),
(2, 'ISBN003', 120.00, 1);
 

INSERT INTO payment (order_id, spent_amount, credit_num, `expiry_date`) VALUES
(1, 500.00, '1111222233334444', '2027-06-01'),
(2, 120.00, '5555666677778888', '2026-12-01');
