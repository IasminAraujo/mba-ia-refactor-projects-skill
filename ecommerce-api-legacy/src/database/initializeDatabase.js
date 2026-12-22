const { PAYMENT_STATUS } = require('../domain/constants');

const SEED_USER = Object.freeze({ name: 'Leonan', email: 'leonan@fullcycle.com.br' });

async function initializeDatabase(database, { passwordHasher, seedUserPassword }) {
    const seedPasswordHash = passwordHasher.hash(seedUserPassword);
    if (!passwordHasher.verify(seedUserPassword, seedPasswordHash)) {
        throw new Error('Falha ao validar hash da senha de seed');
    }

    await database.withConnection(async (session) => {
        await session.run('CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT, email TEXT, pass TEXT)');
        await session.run('CREATE TABLE courses (id INTEGER PRIMARY KEY, title TEXT, price REAL, active INTEGER)');
        await session.run('CREATE TABLE enrollments (id INTEGER PRIMARY KEY, user_id INTEGER, course_id INTEGER)');
        await session.run('CREATE TABLE payments (id INTEGER PRIMARY KEY, enrollment_id INTEGER, amount REAL, status TEXT)');
        await session.run('CREATE TABLE audit_logs (id INTEGER PRIMARY KEY, action TEXT, created_at DATETIME)');

        await session.run('INSERT INTO users (name, email, pass) VALUES (?, ?, ?)', [
            SEED_USER.name,
            SEED_USER.email,
            seedPasswordHash
        ]);
        await session.run('INSERT INTO courses (title, price, active) VALUES (?, ?, ?)', ['Clean Architecture', 997.0, 1]);
        await session.run('INSERT INTO courses (title, price, active) VALUES (?, ?, ?)', ['Docker', 497.0, 1]);
        await session.run('INSERT INTO enrollments (user_id, course_id) VALUES (?, ?)', [1, 1]);
        await session.run('INSERT INTO payments (enrollment_id, amount, status) VALUES (?, ?, ?)', [
            1,
            997.0,
            PAYMENT_STATUS.PAID
        ]);
    });
}

module.exports = { initializeDatabase };
