const sqlite3 = require('sqlite3');
const { DatabaseSession } = require('./DatabaseSession');

class SqliteConnectionPool {
    constructor({ uri, size }) {
        this.uri = uri;
        this.size = size;
        this.connections = [];
        this.available = [];
        this.waiters = [];
        this.closed = false;
    }

    async init() {
        for (let index = 0; index < this.size; index += 1) {
            const connection = await this.openConnection();
            this.connections.push(connection);
            this.available.push(connection);
        }
    }

    openConnection() {
        return new Promise((resolve, reject) => {
            const connection = new sqlite3.Database(
                this.uri,
                sqlite3.OPEN_URI | sqlite3.OPEN_READWRITE | sqlite3.OPEN_CREATE,
                (error) => {
                    if (error) return reject(error);
                    connection.configure('busyTimeout', 5000);
                    return resolve(connection);
                }
            );
        });
    }

    acquire() {
        if (this.closed) return Promise.reject(new Error('Pool de conexões encerrado'));
        if (this.available.length > 0) return Promise.resolve(this.available.pop());
        return new Promise((resolve) => this.waiters.push(resolve));
    }

    release(connection) {
        if (this.closed) {
            connection.close();
            return;
        }
        const waiter = this.waiters.shift();
        if (waiter) {
            waiter(connection);
            return;
        }
        this.available.push(connection);
    }

    async withConnection(callback) {
        const connection = await this.acquire();
        const session = new DatabaseSession(connection);
        try {
            return await callback(session);
        } finally {
            this.release(connection);
        }
    }

    async withTransaction(callback) {
        const connection = await this.acquire();
        const session = new DatabaseSession(connection);
        try {
            await session.run('BEGIN IMMEDIATE');
            const result = await callback(session);
            await session.run('COMMIT');
            return result;
        } catch (error) {
            try {
                await session.run('ROLLBACK');
            } catch (rollbackError) {
                console.error('Falha ao executar rollback:', rollbackError);
            }
            throw error;
        } finally {
            this.release(connection);
        }
    }

    async close() {
        this.closed = true;
        await Promise.all(this.connections.map((connection) => new Promise((resolve, reject) => {
            connection.close((error) => (error ? reject(error) : resolve()));
        })));
        this.connections = [];
        this.available = [];
    }
}

module.exports = { SqliteConnectionPool };
