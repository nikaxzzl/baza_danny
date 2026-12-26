# Практика SQL Academy: Задание #109 «Страна города Зальцбург»

**Студент:** Кононова Ника  
**Группа:** РПО3  
**Дисциплина:** ОП.08 Основы проектирования баз данных  

Решение задачи на многотабличное соединение (`JOIN`) с интерактивного тренажера **SQL Academy** (раздел собеседований, задача компании ДомКлик).

---

## Условие задачи

Вывести название страны (в столбце `country_name`), в которой находится город `'Salzburg'`.

### Задействованные таблицы
* `Cities` (`id`, `name`, `regionid`, `population`) — справочник городов.
* `Regions` (`id`, `name`, `countryid`) — справочник регионов.
* `Countries` (`id`, `name`) — справочник стран.

---

## Решение (SQL-запрос)

```sql
SELECT Countries.name AS country_name
FROM Cities
JOIN Regions ON Cities.regionid = Regions.id
JOIN Countries ON Regions.countryid = Countries.id
WHERE Cities.name = 'Salzburg';
```

### Логика запроса
1. Из таблицы `Cities` берется запись о городе `'Salzburg'`.
2. Через внешний ключ `Cities.regionid = Regions.id` присоединяется таблица регионов `Regions`.
3. Через внешний ключ `Regions.countryid = Countries.id` присоединяется таблица стран `Countries`, откуда извлекается название страны (`Austria`) с псевдонимом `country_name`.