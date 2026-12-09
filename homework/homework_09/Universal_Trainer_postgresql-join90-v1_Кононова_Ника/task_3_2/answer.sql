SELECT g.id AS group_id, g.title AS group_name
FROM study_groups AS g
LEFT JOIN students AS s ON g.id = s.group_id
WHERE s.id IS NULL
ORDER BY g.id;