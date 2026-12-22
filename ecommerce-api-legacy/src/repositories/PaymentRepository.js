class PaymentRepository {
    async create(session, payment) {
        await session.run(
            'INSERT INTO payments (enrollment_id, amount, status) VALUES (?, ?, ?)',
            [payment.enrollmentId, payment.amount, payment.status]
        );
    }
}

module.exports = { PaymentRepository };
