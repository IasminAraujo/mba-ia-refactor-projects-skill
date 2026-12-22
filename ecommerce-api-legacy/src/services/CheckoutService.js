const { Payment } = require('../models/Payment');
const { PAYMENT_STATUS } = require('../domain/constants');
const { NotFoundError, PaymentDeniedError } = require('../errors');

class CheckoutService {
    constructor({
        database,
        courseRepository,
        userRepository,
        enrollmentRepository,
        paymentRepository,
        auditLogRepository,
        paymentGateway,
        passwordHasher
    }) {
        this.database = database;
        this.courseRepository = courseRepository;
        this.userRepository = userRepository;
        this.enrollmentRepository = enrollmentRepository;
        this.paymentRepository = paymentRepository;
        this.auditLogRepository = auditLogRepository;
        this.paymentGateway = paymentGateway;
        this.passwordHasher = passwordHasher;
    }

    async checkout(input) {
        return this.database.withTransaction(async (session) => {
            const course = await this.courseRepository.findActiveById(session, input.courseId);
            if (!course) throw new NotFoundError('Curso não encontrado');

            let user = await this.userRepository.findByEmail(session, input.email);
            if (!user) {
                const passwordHash = this.passwordHasher.hash(input.password);
                user = await this.userRepository.create(session, {
                    name: input.name,
                    email: input.email,
                    passwordHash
                });
            }

            const paymentStatus = this.paymentGateway.authorize(input.card);
            if (paymentStatus === PAYMENT_STATUS.DENIED) {
                throw new PaymentDeniedError('Pagamento recusado');
            }

            const enrollmentId = await this.enrollmentRepository.create(session, {
                userId: user.id,
                courseId: course.id
            });
            const payment = new Payment({
                enrollmentId,
                amount: course.price,
                status: paymentStatus
            });
            await this.paymentRepository.create(session, payment);
            await this.auditLogRepository.create(session, {
                action: `Checkout curso ${course.id} por ${user.id}`
            });

            return { msg: 'Sucesso', enrollment_id: enrollmentId };
        });
    }
}

module.exports = { CheckoutService };
