begin;

insert into patient
    (full_name, birth_date, phone, email, insurance_number, insurance_type)
values
    ('Иванов Иван Иванович', '2002-05-10', '+79990000001', 'ivanov@example.com', 'OMS001', 'омс'),
    ('Сидорова Анна Сергеевна', '1999-11-20', '+79990000002', 'sidorova@example.com', 'DMS002', 'дмс'),
    ('Сидоренко Алексей Павлович', '2000-02-08', '+79990000003', null, 'OMS003', 'омс');

insert into doctor (full_name, specialty, cabinet, rating)
values
    ('Смирнова Елена Викторовна', 'терапевт', '101', 4.80),
    ('Кузнецов Евгений Юрьевич', 'кардиолог', '205', 4.90),
    ('Булаева Ева Игоревна', 'невролог', '302', 5.00);

insert into service (name, duration, price, specialty)
values
    ('Первичная консультация терапевта', 30, 2000.00, 'терапевт'),
    ('Консультация кардиолога', 45, 3000.00, 'кардиолог'),
    ('Консультация невролога', 60, 3500.00, 'невролог'),
    ('Повторная консультация терапевта', 30, 1500.00, 'терапевт');

-- вставляем данные не вручную, а сразу из результата запроса SELECT
insert into slot (doctor_id, slot_date, status, start_time, end_time, cabinet)
select d.doctor_id, current_date + 7, 'свободен', v.start_time, v.end_time, d.cabinet
from doctor as d
-- создаем виртуальную таблицу на лету из списка времени и склеиваем её с реальными врачами по специальности
join (
    values
        ('терапевт', time '09:00', time '09:30'),
        ('терапевт', time '10:00', time '10:30'),
        ('кардиолог', time '11:00', time '11:45'),
        ('кардиолог', time '12:00', time '12:45'),
        ('невролог', time '14:00', time '15:00'),
        ('невролог', time '15:30', time '16:30')
) as v(specialty, start_time, end_time)
    -- lower() переводит текст в нижний регистр, чтобы совпадение сработало независимо от заглавных букв
    on lower(d.specialty) = lower(v.specialty);

-- берем всех пациентов из таблицы patient и автоматически создаем для каждого строчку в таблице согласий
insert into consent
    (patient_id, document_version, consent_date, confirmation_channel, status)
select patient_id, '1.0', current_date, 'сайт', 'активно'
from patient;

-- создаем записи на прием: вместо ручного подбора ID находим их по именам, специальностям и времени через JOIN
insert into appointment
    (patient_id, doctor_id, slot_id, service_id, payment_type, status)
select p.patient_id, d.doctor_id, sl.slot_id, srv.service_id,
       v.payment_type, 'запланирован'
from (
    values
        ('Иванов Иван Иванович', 'терапевт', 'Первичная консультация терапевта', time '09:00', 'омс'),
        ('Сидорова Анна Сергеевна', 'кардиолог', 'Консультация кардиолога', time '11:00', 'дмс'),
        ('Сидоренко Алексей Павлович', 'невролог', 'Консультация невролога', time '14:00', 'платные услуги')
) as v(patient_name, specialty, service_name, start_time, payment_type)
join patient as p on p.full_name = v.patient_name
join doctor as d on d.specialty = v.specialty
join service as srv
    on srv.name = v.service_name
   and srv.specialty = d.specialty
join slot as sl
    on sl.doctor_id = d.doctor_id
   and sl.slot_date = current_date + 7
   and sl.start_time = v.start_time;

-- массово меняем статус слотов на 'занят' для всех окошек, на которые только что создались активные записи
update slot as sl
set status = 'занят'
from appointment as a
where a.slot_id = sl.slot_id
  and a.status = 'запланирован';

-- для каждой созданной записи автоматически формируем SMS в очереди на отправку
insert into notification
    (patient_id, appointment_id, type, message_text, status, notification_date)
select a.patient_id, a.appointment_id, 'sms',
       'Ваша запись на прием успешно создана.', 'в очереди', current_timestamp
from appointment as a;

-- для каждой созданной записи автоматически пишем событие в журнал аудита
insert into audit_log
    (patient_id, appointment_id, doctor_id, user_name, action, action_date)
select a.patient_id, a.appointment_id, a.doctor_id,
       'Администратор', 'Создание записи на прием', current_timestamp
from appointment as a;

commit;
