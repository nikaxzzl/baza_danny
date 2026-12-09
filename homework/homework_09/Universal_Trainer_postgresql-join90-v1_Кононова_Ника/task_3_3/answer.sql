SELECT g.id AS group_id, g.title AS group_name, s.name AS student_name
FROM students AS s
RIGHT JOIN study_groups AS g ON s.group_id = g.id
ORDER BY g.id, s.id NULLS LAST;