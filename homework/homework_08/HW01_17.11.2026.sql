SET search_path TO hw06;
-- № 1
SELECT * FROM raw_deliveries ORDER BY delivery_id;

-- № 2
INSERT INTO delivery_lines_1nf (
    delivery_id,
    delivery_date,
    supplier_id,
    supplier_name,
    supplier_phone,
    product_id,
    product_title,
    quantity,
    unit_price
)
SELECT
    r.delivery_id,
    r.delivery_date,
    r.supplier_id,
    r.supplier_name,
    r.supplier_phone,
    split_part(p.item, '|', 1)::integer,
    split_part(p.item, '|', 2),
    split_part(p.item, '|', 3)::integer,
    split_part(p.item, '|', 4)::numeric(10, 2)
FROM raw_deliveries AS r
CROSS JOIN LATERAL string_to_table(r.items, ';') AS p(item);

-- № 3
SELECT
    delivery_id,
    product_id,
    product_title,
    quantity,
    unit_price
FROM delivery_lines_1nf
ORDER BY delivery_id, product_id;

-- № 4
SELECT
    delivery_id,
    product_id,
    product_title,
    quantity,
    unit_price
FROM delivery_lines_1nf
WHERE product_id = 201
ORDER BY delivery_id;

/*
№ 5 (Ответы на вопросы):
1. Одна  строка - это  один  товар из одной поставки
2. Первичный ключ состоит из двух полей: (delivery_id, product_id), потому что один товар может приходить в разных поставках, а в одной поставке бывает несколько товаров. Уникально строку определяет только их пара
3. Список товаров внутри поставки разбивается на отдельные строки благодаря функцией string_to_table(r.items, ';').
*/
