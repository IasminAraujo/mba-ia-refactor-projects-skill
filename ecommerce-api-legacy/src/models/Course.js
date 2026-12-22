class Course {
    constructor({ id, title, price, active }) {
        this.id = id;
        this.title = title;
        this.price = price;
        this.active = active;
    }

    static fromRow(row) {
        return new Course({
            id: row.id,
            title: row.title,
            price: row.price,
            active: Boolean(row.active)
        });
    }
}

module.exports = { Course };
