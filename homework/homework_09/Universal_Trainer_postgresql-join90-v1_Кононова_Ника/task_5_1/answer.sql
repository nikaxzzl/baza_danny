SELECT s.id AS student_id, s.name AS student_name, e.course_id
FROM students AS s
LEFT JOIN enrollments AS e ON s.id = e.student_id AND e.status = 'active'
ORDER BY s.id, e.course_id NULLS LAST;