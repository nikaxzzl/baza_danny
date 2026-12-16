CREATE SCHEMA p18_practice;
CREATE TABLE p18_practice.customers (
    customer_id integer PRIMARY KEY,
    name text NOT NULL,
    city text NOT NULL,
    email text
);
CREATE TABLE p18_practice.products (
    product_id integer PRIMARY KEY,
    title text NOT NULL,
    category text NOT NULL,
    list_price numeric(10,2) NOT NULL CHECK (list_price >= 0)
);
CREATE TABLE p18_practice.orders (
    order_id integer PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES
        p18_practice.customers(customer_id),
    order_date date NOT NULL,
    status text NOT NULL CHECK (status IN ('paid', 'new', 'cancelled'))
);
CREATE TABLE p18_practice.order_items (
    order_id integer REFERENCES p18_practice.orders(order_id),
    product_id integer REFERENCES p18_practice.products(product_id),
    quantity integer NOT NULL CHECK (quantity > 0),
    sale_price numeric(10,2) NOT NULL CHECK (sale_price >= 0),
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO p18_practice.customers VALUES
(1, 'Ирина', 'Санкт-Петербург', 'irina@example.test'),
(2, 'Павел', 'Москва', NULL),
(3, 'Ольга', 'Санкт-Петербург', 'olga@example.test'),
(4, 'Антон', 'Казань', NULL),
(5, 'Мария', 'Москва', 'maria@example.test');
INSERT INTO p18_practice.products VALUES
(101, 'Ноутбук', 'Компьютеры', 50000),
(102, 'Мышь', 'Аксессуары', 1500),
(103, 'Клавиатура', 'Аксессуары', 3000),
(104, 'Монитор', 'Компьютеры', 15000),
(105, 'Кабель', 'Аксессуары', 500);
INSERT INTO p18_practice.orders VALUES
(1001, 1, '2026-12-01', 'paid'),
(1002, 2, '2026-12-02', 'paid'),
(1003, 1, '2026-12-03', 'paid'),
(1004, 3, '2026-12-04', 'new'),
(1005, 4, '2026-12-05', 'cancelled'),
(1006, 2, '2026-12-06', 'paid');
INSERT INTO p18_practice.order_items VALUES
(1001, 101, 1, 48000), (1001, 102, 2, 1400),
(1002, 103, 1, 2900), (1003, 102, 1, 1500),
(1003, 104, 1, 14500), (1004, 103, 2, 3000),
(1005, 101, 1, 50000), (1006, 102, 3, 1300),
(1006, 103, 1, 2800);
