-- 1. Свободные слоты на дату через 7 дней.
select sl.slot_id, d.full_name as doctor_name, d.specialty,
       sl.slot_date, sl.start_time, sl.end_time, sl.cabinet
from slot as sl
join doctor as d on d.doctor_id = sl.doctor_id
where sl.status = 'свободен'
  -- current_date + 7 прибавляет ровно 7 календарных дней к сегодняшней дате
  and sl.slot_date = current_date + 7
order by d.specialty, sl.start_time;

-- 2. Приемы с пациентами, врачами, услугами и временем.
select a.appointment_id, p.full_name as patient_name,
       d.full_name as doctor_name, d.specialty,
       s.name as service_name, sl.slot_date, sl.start_time, sl.end_time,
       a.payment_type, a.status
from appointment as a
-- склеиваем 5 таблиц по очереди, чтобы заменить числовые ID на понятные названия и имена
join patient as p on p.patient_id = a.patient_id
join doctor as d on d.doctor_id = a.doctor_id
join service as s on s.service_id = a.service_id
join slot as sl on sl.slot_id = a.slot_id
order by sl.slot_date, sl.start_time;

-- 3. Количество приемов по специальностям.
select d.specialty, count(a.appointment_id) as appointment_count
from doctor as d
-- left join сохраняет специальности, по которым еще 0 записей (обычный join их бы скрыл)
left join appointment as a on a.doctor_id = d.doctor_id
group by d.specialty
order by appointment_count desc;

-- 4. История приемов пациента с id = 1.
select p.full_name as patient_name, d.full_name as doctor_name,
       d.specialty, s.name as service_name, sl.slot_date,
       sl.start_time, a.status
from appointment as a
join patient as p on p.patient_id = a.patient_id
join doctor as d on d.doctor_id = a.doctor_id
join service as s on s.service_id = a.service_id
join slot as sl on sl.slot_id = a.slot_id
where p.patient_id = 1
-- desc разворачивает сортировку от новых дат к старым
order by sl.slot_date desc, sl.start_time desc;

-- 5. Каталог услуг: специальность, длительность и стоимость.
select service_id, name as service_name, specialty, duration, price
from service
order by specialty, price;

-- 6. Количество пациентов, записанных к каждому врачу.
select d.full_name as doctor_name, d.specialty,
       -- distinct убирает дубли, чтобы постоянный пациент считался как 1 человек, а не как 5 визитов
       count(distinct a.patient_id) as patient_count
from doctor as d
left join appointment as a on a.doctor_id = d.doctor_id
-- в SQL все поля из select (кроме счетчиков) обязаны быть перечислены в group by
group by d.doctor_id, d.full_name, d.specialty
order by patient_count desc;

-- 7. Количество запланированных приемов и стоимость услуг по типу оплаты.
select a.payment_type, count(*) as appointment_count,
       -- coalesce заменяет пустоту (NULL) на 0, если складывать нечего
       coalesce(sum(s.price), 0) as total_service_cost
from appointment as a
join service as s on s.service_id = a.service_id
where a.status = 'запланирован'
group by a.payment_type
order by total_service_cost desc;

-- 8. Уведомления пациентов.
select n.notification_id, p.full_name as patient_name,
       n.type as notification_type, n.message_text,
       n.status, n.notification_date
from notification as n
join patient as p on p.patient_id = n.patient_id
order by n.notification_date desc;

-- 9. Журнал аудита с пациентом и связанным приемом.
select al.audit_id, al.user_name, al.action, al.action_date,
       p.full_name as patient_name, al.appointment_id, al.doctor_id
from audit_log as al
-- left join нужен потому, что в логах бывают действия без пациента (например, изменение расписания врача)
left join patient as p on p.patient_id = al.patient_id
order by al.action_date desc;

-- 10. Количество слотов по каждому статусу.
select status as slot_status, count(*) as slot_count
from slot
group by status
order by slot_status;

-- 11. Согласия пациентов на обработку персональных данных.
select c.consent_id, p.full_name as patient_name,
       c.document_version, c.consent_date,
       c.confirmation_channel, c.status
from consent as c
join patient as p on p.patient_id = c.patient_id
order by c.consent_date desc;

-- 12. Количество и стоимость услуг по специальностям.
select specialty, count(*) as service_count,
       -- встроенные функции сразу считают среднюю, минимальную и максимальную цену в каждой группе
       avg(price) as average_price,
       min(price) as minimum_price,
       max(price) as maximum_price
from service
group by specialty
order by specialty;

-- 13. Расписание врачей на дату через 7 дней, включая свободные и занятые слоты.
select d.full_name as doctor_name, d.specialty,
       sl.slot_date, sl.start_time, sl.end_time,
       sl.status, sl.cabinet
from slot as sl
join doctor as d on d.doctor_id = sl.doctor_id
where sl.slot_date = current_date + 7
order by d.full_name, sl.start_time;

-- 14. Количество приемов по статусам.
select status as appointment_status, count(*) as appointment_count
from appointment
group by status
order by appointment_count desc;

-- 15. Контактные данные пациентов и сведения о страховом полисе.
select patient_id, full_name, phone, email, insurance_number, insurance_type
from patient
order by full_name;

-- 16. Количество неотмененных приемов и стоимость услуг по каждому врачу.
select d.full_name as doctor_name, d.specialty,
       count(a.appointment_id) as appointment_count,
       coalesce(sum(s.price), 0) as total_service_cost
from doctor as d
left join appointment as a
    on a.doctor_id = d.doctor_id
   -- фильтр стоит внутри ON, а не в WHERE: так врач останется в списке с нулем, даже если все его приемы отменили
   and a.status <> 'отменен'
left join service as s on s.service_id = a.service_id
group by d.doctor_id, d.full_name, d.specialty
order by total_service_cost desc;
