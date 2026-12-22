const { PAYMENT_STATUS } = require('../domain/constants');

class Payment {
    constructor({ enrollmentId, amount, status }) {
        this.enrollmentId = enrollmentId;
        this.amount = amount;
        this.status = status;
    }

    isPaid() {
        return this.status === PAYMENT_STATUS.PAID;
    }
}

module.exports = { Payment };
