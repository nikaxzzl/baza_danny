-- schema.sql
-- база данных онлайн-записи в частную клинику.
-- основа: сущности и атрибуты из этапов 1 и 2.
-- запускать в новой пустой базе postgresql целиком, от первой до последней строки.

-- открываем транзакцию для атомарного создания всей структуры базы данных.
begin;

-- таблица пациентов с проверкой наличия хотя бы одного контакта и корректности данных полиса.
create table patient (
    patient_id integer generated always as identity primary key,
    full_name varchar(150) not null,
    birth_date date not null,
    phone varchar(20) unique,
    email varchar(255) unique,
    insurance_number varchar(50) unique,
    insurance_type varchar(10),
    registration_date date not null default current_date,

    constraint chk_patient_contact
        check (phone is not null or email is not null),
    constraint chk_patient_birth_date
        -- Исправление преподавателя (О.А. Миллер): дата рождения не может быть в будущем.
        check (birth_date <= current_date)
);

-- Исправление преподавателя (О.А. Миллер): восстановлены две сущности
-- из отчёта этапа 2, необходимые для внешних ключей и загрузки data.sql.
-- врачи клиники: поля соответствуют модели и тестовым данным.
create table doctor (
    doctor_id integer generated always as identity primary key,
    full_name varchar(150) not null,
    specialty varchar(100) not null,
    cabinet varchar(20) not null,
    rating numeric(3,2) not null,
    constraint chk_doctor_rating check (rating between 0 and 5)
);

-- каталог услуг: длительность задаётся в минутах, стоимость — в денежных единицах.
create table service (
    service_id integer generated always as identity primary key,
    name varchar(150) not null,
    duration integer not null,
    price numeric(12,2) not null,
    specialty varchar(100) not null,
    constraint chk_service_duration check (duration > 0),
    constraint chk_service_price check (price >= 0)
);

-- расписание врачей: временные слоты в рамках рабочих часов клиники.
create table slot (
    slot_id integer generated always as identity primary key,
    doctor_id integer not null references doctor(doctor_id), -- ID врача (обязательно), внешний ключ, ссылается на таблицу «doctor» 
    slot_date date not null,
    status varchar(20) not null default 'свободен',
    start_time time not null,
    end_time time not null,
    cabinet varchar(20) not null,

    -- составной ключ нужен, чтобы прием ссылался на слот именно своего врача
    constraint uq_slot_doctor_slot unique (doctor_id, slot_id), --связь врача +слот
    constraint uq_slot_doctor_date_start unique (doctor_id, slot_date, start_time), -- засчитат от дублей
    constraint chk_slot_status
        check (status in ('свободен', 'занят', 'зарезервирован', 'заблокирован')),  --разрешает записывать в статус только одно из четырех перечисленных слов
    --время окончания приема должно быть строго больше времени начала
    constraint chk_slot_time
        check (end_time > start_time),
    -- слоты можно создавать только в рабочее время клиники
    constraint chk_slot_clinic_hours
        check (start_time >= time '08:00' and end_time <= time '22:00'),
    -- дата слота не может быть в прошлом
    constraint chk_slot_not_past
        check (slot_date >= current_date)
);

-- таблица записей на прием с контролем целостности связей врач-слот и времени отмены.
create table appointment (
    
    appointment_id integer generated always as identity primary key,
    patient_id integer not null references patient(patient_id),
    doctor_id integer not null,
    slot_id integer not null,
    service_id integer not null references service(service_id),
    payment_type varchar(30) not null,
    status varchar(30) not null default 'запланирован', 
    created_at timestamp not null default current_timestamp, ---- дата и время создания записи, обязательно, по умолчанию ставится текущее время с точностью до секун
    cancelled_at timestamp, -- дата и время отмены записи

    -- составной внешний ключ: гарантирует, что выбранный слот действительно принадлежит указанному врачу
    constraint fk_appointment_doctor_slot
        foreign key (doctor_id, slot_id)
        references slot(doctor_id, slot_id),
    -- уникальный ключ по  «запись + пациент» для проверки в таблице уведомлений
    constraint uq_appointment_patient unique (appointment_id, patient_id),

    constraint chk_appointment_payment -- разрешает только три конкретных варианта оплаты
        check (payment_type in ('омс', 'дмс', 'платные услуги')),

    constraint chk_appointment_status -- разрешает только пять конкретных статусов записи
        check (status in ('запланирован', 'пришел', 'не пришел', 'завершен', 'отменен')),
    constraint chk_appointment_cancelled_at --если статус 'отменен', время отмены обязано быть заполнено, для остальных статусов — обязано быть пустым
        check (
            (status = 'отменен' and cancelled_at is not null)
            or
            (status <> 'отменен' and cancelled_at is null)
        )
);

-- б3: у одного слота может быть не более одной активной записи.
-- отмененная запись не мешает повторно использовать слот.
create unique index uq_appointment_active_slot
    on appointment(slot_id)
    where status <> 'отменен';

-- журнал согласий пациентов на обработку персональных данных.
create table consent (
    consent_id integer generated always as identity primary key,
    patient_id integer not null references patient(patient_id),
    document_version varchar(50) not null,
    consent_date date not null,
    confirmation_channel varchar(30) not null,
    status varchar(30) not null,

    -- дата подписания согласия, обязательно
    constraint uq_consent_patient_version
        unique (patient_id, document_version),
    -- согласие бывает только 'активно' или 'отозвано'
    constraint chk_consent_status
        check (status in ('активно', 'отозвано'))
);

-- очередь и история отправки уведомлений пациентам по их записям.
create table notification (
    notification_id integer generated always as identity primary key,
    patient_id integer not null references patient(patient_id),
    appointment_id integer not null,
    type varchar(20) not null,
    message_text text not null,
    status varchar(30) not null,
    notification_date timestamp not null default current_timestamp,  -- время отправки (ставится текущее время)

    constraint fk_notification_appointment_patient
        foreign key (appointment_id, patient_id)
        references appointment(appointment_id, patient_id),
    -- разрешаем только 'sms' или 'email'
    constraint chk_notification_type
        check (type in ('sms', 'email')),
        -- разрешаем только 3 статуса доставки
    constraint chk_notification_status
        check (status in ('в очереди', 'отправлено', 'ошибка'))
);

-- журнал аудита всех значимых действий в системе.
create table audit_log (
    audit_id integer generated always as identity primary key,

    patient_id integer references patient(patient_id),-- какого пациента коснулось действие (необязательно)
    appointment_id integer references appointment(appointment_id), -- какой записи коснулось действие (необязательно)
    doctor_id integer references doctor(doctor_id), -- какого врача коснулось действие (необязательно)
    user_name varchar(150) not null,
    action varchar(100) not null,
    action_date timestamp not null default current_timestamp,-- дата и время действия

    -- в записи аудита должен быть указан хотя бы кто-то (пациент, запись или врач)
    constraint chk_audit_object
        check (
            patient_id is not null
            or appointment_id is not null
            or doctor_id is not null
        )
);

-- индексы для ускорения часто используемых связей и фильтров.
create index idx_slot_date_status on slot(slot_date, status);-- ускоряем поиск всех записей конкретного пациента
create index idx_appointment_patient on appointment(patient_id); -- ускоряем поиск всех записей конкретного пациента
create index idx_appointment_doctor on appointment(doctor_id);-- ускоряем поиск всех записей конкретного врача
create index idx_consent_patient on consent(patient_id); -- ускоряем поиск всех согласий пациента
create index idx_notification_patient on notification(patient_id); -- ускоряем поиск всех уведомлений пациента

-- сохраняем все созданные таблицы в базе
commit;
