-- #2
set search_path to exam17, pg_catalog;
create table payments (
    payment_id integer PRIMARY KEY,
    enrollment_id integer NOT NULL REFERENCES enrollments(enrollment_id),
    amount numeric(10,2) NOT NULL CHECK (amount > 0),
    method text NOT NULL DEFAULT 'card' CHECK (method IN ('card', 'cash'))
);

alter table courses
add column seats integer not null default 20 check (seats > 0);

select course_id, title, price, is_active, seats
from courses
order by course_id;

/*
begin;
insert into payments (payment_id, enrollment_id, amount, method)
values (999, 101, -100.00, 'card');
rollback;
*/

-- #3
insert into payments (payment_id, enrollment_id, amount, method)
VALUES
    (1001, 101, 1000, 'card'),
    (1002, 105, 2000, 'cash'),
    (1003, 106, 500, 'card')
RETURNING payment_id, amount;
select * from payments where payment_id = 1001;

update payments
set amount = amount+500
where payment_id = 1001;

insert into payments (payment_id, enrollment_id, amount, method)
values (1002, 105, 2300, 'cash')
on conflict (payment_id) do update
set amount = excluded.amount;
select * from payments where payment_id = 1003;
delete from payments
where payment_id = 1003;
select * from payments order by payment_id;

-- #4
select course_id, title, price,
	case
		when price >= 3000 then 'high'
        else 'standard'
    end as price_band
from courses
where is_active = true
  and price between 2000 and 4000
order by price desc, course_id asc;
select
    student_id,
    full_name,
    coalesce(email, 'нет') as contact
from students
where email is null
   or full_name like 'В%'
order by student_id;

-- #5
select 
	s.student_id,
    s.full_name,
    e.enrollment_id,
    c.title as course_title,
    e.status
from students s
left join enrollments e on s.student_id = e.student_id
left join courses c on e.course_id = c.course_id
order by s.student_id, e.enrollment_id nulls last;

-- #6
select
    c.course_id,
    c.title,
    count(e.enrollment_id) as active_count,
    coalesce(sum(e.fee), 0) as active_total
from courses c
left join enrollments e
    on c.course_id = e.course_id
   and e.status = 'active'
group by c.course_id, c.title
order by c.course_id;

select
	c.course_id,
	c.title,
	count(e.enrollment_id) as active_count
from courses c
join enrollments e on c.course_id = e.course_id
where e.status = 'active'
group by c.course_id, c.title
having count(e.enrollment_id) >= 2
order by c.course_id;

-- #7
create view student_active_totals as
with active_sums as (
    select student_id, sum(fee) as total_fee
    from enrollments
    where status = 'active'
    group by student_id
)
select s.student_id, s.full_name, a.total_fee
from students s
inner join active_sums a on s.student_id = a.student_id;

select * from student_active_totals order by student_id;

select student_id, full_name, total_fee
from student_active_totals
where total_fee > (select avg(total_fee) from student_active_totals)
order by total_fee desc, student_id asc;

-- #8
begin;
select enrollment_id, fee from enrollments where enrollment_id = 101;
update enrollments set fee = 1.00 where enrollment_id = 101;
select enrollment_id, fee from enrollments where enrollment_id = 101;

rollback;
select enrollment_id, fee from enrollments where enrollment_id = 101;

-- #9
begin;
create role exam17_reader nologin;
grant usage on schema exam17 to exam17_reader;
grant select on table exam17.courses to exam17_reader;

select
    has_schema_privilege('exam17_reader', 'exam17', 'usage'),
    has_table_privilege('exam17_reader', 'exam17.courses', 'select'),
    has_table_privilege('exam17_reader', 'exam17.courses', 'update');

revoke select on table exam17.courses from exam17_reader;

select
    has_table_privilege('exam17_reader', 'exam17.courses', 'select');

rollback;
