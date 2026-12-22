const { User } = require('../models/User');

class UserRepository {
    async findByEmail(session, email) {
        const row = await session.get(
            'SELECT id, name, email, pass FROM users WHERE email = ?',
            [email]
        );
        return row ? User.fromRow(row) : null;
    }

    async create(session, { name, email, passwordHash }) {
        const result = await session.run(
            'INSERT INTO users (name, email, pass) VALUES (?, ?, ?)',
            [name, email, passwordHash]
        );
        return new User({ id: result.lastID, name, email, passwordHash });
    }

    async deleteById(session, id) {
        const result = await session.run('DELETE FROM users WHERE id = ?', [id]);
        return result.changes;
    }
}

module.exports = { UserRepository };
