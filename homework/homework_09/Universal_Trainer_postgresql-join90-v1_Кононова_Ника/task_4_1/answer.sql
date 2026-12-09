SELECT g.id AS group_id, g.title AS group_name,
       s.id AS student_id, s.name AS student_name
FROM study_groups AS g
FULL JOIN students AS s ON s.group_id = g.id
ORDER BY g.id NULLS LAST, s.id NULLS LAST;