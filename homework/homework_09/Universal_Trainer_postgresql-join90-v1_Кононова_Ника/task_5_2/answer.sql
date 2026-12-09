SELECT s.id AS student_id, s.name AS student_name,
       COUNT(e.id) AS active_count
FROM students AS s
LEFT JOIN enrollments AS e ON s.id = e.student_id AND e.status = 'active'
GROUP BY s.id, s.name
ORDER BY s.id;