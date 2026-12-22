const { Course } = require('../models/Course');

class CourseRepository {
    async findActiveById(session, id) {
        const row = await session.get(
            'SELECT id, title, price, active FROM courses WHERE id = ? AND active = 1',
            [id]
        );
        return row ? Course.fromRow(row) : null;
    }
}

module.exports = { CourseRepository };
