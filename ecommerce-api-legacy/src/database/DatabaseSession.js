class DatabaseSession {
    constructor(connection) {
        this.connection = connection;
    }

    run(sql, params = []) {
        return new Promise((resolve, reject) => {
            this.connection.run(sql, params, function callback(error) {
                if (error) return reject(error);
                return resolve({ lastID: this.lastID, changes: this.changes });
            });
        });
    }

    get(sql, params = []) {
        return new Promise((resolve, reject) => {
            this.connection.get(sql, params, (error, row) => {
                if (error) return reject(error);
                return resolve(row);
            });
        });
    }

    all(sql, params = []) {
        return new Promise((resolve, reject) => {
            this.connection.all(sql, params, (error, rows) => {
                if (error) return reject(error);
                return resolve(rows);
            });
        });
    }
}

module.exports = { DatabaseSession };
