# Пара 3. Комплексная практика: DQL, агрегаты и DCL

## Блок 1. DQL — 35 баллов
### 1.1. Фильтрация товаров (7 б.)
``` sql
select product_id, title, list_price
from p18_practice.products
where category = 'Аксессуары'
	and list_price >= 1000
	and list_price <= 3000
order by list_price, product_id
```
![](screen/1.png)

### 1.2. Поиск по имени и городу (7 б.)
``` sql
SELECT customer_id, name, city
from p18_practice.customers
where city in ('Москва', 'Санкт-Петербург')
	and name ILIKE '%а%'
order by customer_id asc
``` 
![](screen/2.png)

### 1.3. Отсутствующие контакты (7 б.)
``` sql
SELECT customer_id, name, 
coalesce(email, 'Не указан') as email_display
from p18_practice.customers
where email is null
order by customer_id asc
``` 
![](screen/3.png)
### 1.4. Классификация цены (7 б.)

``` sql
SELECT product_id, title,
	case 
		when list_price >= 15000 then 'Дорогой'
		when list_price >= 3000 then 'Средний'
		else 'Бюджетный'
	end as price_group
from p18_practice.products
order by product_id asc
```
![](screen/4.png)

### 1.5. Вторая страница каталога (7 б.)
``` sql
SELECT product_id, title, list_price
from p18_practice.products
order by list_price desc, product_id asc
offset 2
limit 2
```
![](screen/5.png)

---

## Блок 2. Агрегаты — 40 баллов

### 2.1. Общая статистика заказов (8 б.)
``` sql
SELECT count(*) as order_count,
	count(distinct customer_id) as customer_count,
	min(order_date) as first_order,
	max(order_date) as last_order
from p18_practice.orders
```
![](screen/6.png)

### 2.2. Выручка по оплаченным заказам (10 б.)
``` sql
SELECT o.order_id,
	sum(quantity * sale_price) as revenue
from p18_practice.orders o
join p18_practice.order_items oi on o.order_id = oi.order_id
where status = 'paid'
group by o.order_id
order by o.order_id asc;

```
![](screen/7.png)

### 2.3. Активные покупатели (10 б.)
```sql
SELECT c.customer_id, name, count(order_id) as paid_count
from p18_practice.customers c
join p18_practice.orders o on c.customer_id = o.customer_id
where status = 'paid'
group by c.customer_id, name
having count(order_id) >=2
order by c.customer_id asc;
```
![](screen/8.png)

### 2.4. Товары, включая непроданные (12 б.)
```sql
SELECT p.product_id, title,
	coalesce(sum(case when status = 'paid' then quantity else 0 end), 0) as units_sold,
	coalesce(sum(case when status = 'paid' then quantity * sale_price else 0 end), 0) as revenue
from p18_practice.products p
left join p18_practice.order_items oi on p.product_id = oi.product_id
left join p18_practice.orders o on oi.order_id = o.order_id
group by p.product_id, title
order by p.product_id asc
```
![](screen/9.png)

---
## Блок 3. DCL — 25 баллов
### 3.1. Роли и минимальные привилегии (10 б.)
```sql
create role p18_analyst nologin;
create role p18_manager nologin;

revoke all on schema p18_practice from public;
revoke all on all tables in schema p18_practice from public;

grant usage on schema p18_practice to p18_analyst, p18_manager;

grant select on all tables in schema p18_practice to p18_analyst; 

grant select on all tables in schema p18_practice to p18_manager; 
grant insert, update on p18_practice.orders, p18_practice.order_items to p18_manager;
```
![](screen/10.png)

### 3.2. Проверка прав доступа (8 б.)
```sql
begin;
set local role p18_analyst;
select * from p18_practice.orders;
rollback;

begin;
set local role p18_analyst;
update p18_practice.orders set status = 'paid' where order_id = 1001;
rollback;

begin;
set local role p18_manager;
update p18_practice.orders set status = 'paid' where order_id = 1001;
rollback;

begin; 
set local role p18_manager; 
update p18_practice.products set list_price = 50000 where product_id = 101; 
rollback;
```
![](screen/11.png)
![](screen/12.png)

### 3.3. Отзыв права (7 б.)
```sql
revoke update on p18_practice.orders from p18_manager;
select
	has_table_privilege('p18_manager', 'p18_practice.orders', 'SELECT') AS can_read,
	has_table_privilege('p18_manager', 'p18_practice.orders', 'INSERT') AS can_insert, 
    has_table_privilege('p18_manager', 'p18_practice.orders', 'UPDATE') AS can_update, 
    has_table_privilege('p18_manager', 'p18_practice.orders', 'DELETE') AS can_delete; 
```
![](screen/13.png)

---
|Роль и объект | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
|Аналитик / orders|да|нет|нет|нет|
|Менеджер / orders (до REVOKE)|да|да|да|нет|
|Менеджер / products|да|нет|нет|нет|
|Менеджер / orders (после REVOKE)|да|да|нет|нет|

1. почему COUNT(*) и COUNT(столбец) могут давать разные результаты?
 Потому что count(*) считает все строки в выборке, даже там где есть NULL. COUNT(столбец) считает только строки 
2. Почему сумма выручки считается по sale_price?
 Цена товара в катологе может менятся, например, из-за скидок или переоценки и тд.. А sale_price в order_items хранит фактическую цену, по которой товар ушел в конкретном заказе
3. Как USAGE на схему связано с SELECT на таблицу?
 SELECT открывает доступ к чтению данных таблицы, но СУБД допустит к объектам схемы только тех у кого есть роль, а у роли права на эту схему. Без USAGE запрос завершится ошибкой доступа к схеме, даже если SELECT на таблицу выдан