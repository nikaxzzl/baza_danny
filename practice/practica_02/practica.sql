-- 1
SELECT ticket_id
from p14_dql.tickets
where status = 'open' and estimate is null;

-- 2
SELECT status
FROM p14_dql.tickets
GROUP BY status
ORDER BY status;

-- 3
select ticket_id
from p14_dql.tickets
where contact is not null and priority =3;

-- 4
select * from p14_dql.tickets
where estimate is not null
order by estimate asc, ticket_id asc
limit 2;

-- 5
select ticket_id,
	case priority
		when 3 then 'высокий'
		when 2 then 'средний'
		when 1 then 'низкий'
	end as priority_name
from p14_dql.tickets