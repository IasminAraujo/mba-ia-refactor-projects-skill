class User {
    constructor({ id, name, email, passwordHash }) {
        this.id = id;
        this.name = name;
        this.email = email;
        this.passwordHash = passwordHash;
    }

    static fromRow(row) {
        return new User({
            id: row.id,
            name: row.name,
            email: row.email,
            passwordHash: row.pass
        });
    }
}

module.exports = { User };
