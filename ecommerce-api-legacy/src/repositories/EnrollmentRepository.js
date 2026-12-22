class EnrollmentRepository {
    async create(session, { userId, courseId }) {
        const result = await session.run(
            'INSERT INTO enrollments (user_id, course_id) VALUES (?, ?)',
            [userId, courseId]
        );
        return result.lastID;
    }
}

module.exports = { EnrollmentRepository };
