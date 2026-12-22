const express = require('express');
const { loadConfig } = require('./config');
const { SqliteConnectionPool } = require('./database/SqliteConnectionPool');
const { initializeDatabase } = require('./database/initializeDatabase');
const { PasswordHasher } = require('./security/PasswordHasher');
const { CourseRepository } = require('./repositories/CourseRepository');
const { UserRepository } = require('./repositories/UserRepository');
const { EnrollmentRepository } = require('./repositories/EnrollmentRepository');
const { PaymentRepository } = require('./repositories/PaymentRepository');
const { AuditLogRepository } = require('./repositories/AuditLogRepository');
const { FinancialReportRepository } = require('./repositories/FinancialReportRepository');
const { PaymentGateway } = require('./services/PaymentGateway');
const { CheckoutService } = require('./services/CheckoutService');
const { FinancialReportService } = require('./services/FinancialReportService');
const { UserService } = require('./services/UserService');
const { CheckoutController } = require('./controllers/CheckoutController');
const { FinancialReportController } = require('./controllers/FinancialReportController');
const { UserController } = require('./controllers/UserController');
const { createAdminAuth } = require('./middlewares/adminAuth');
const { createErrorHandler } = require('./middlewares/errorHandler');
const { createRoutes } = require('./routes');

async function bootstrap() {
    const config = loadConfig();

    const database = new SqliteConnectionPool({
        uri: config.databaseUri,
        size: config.databasePoolSize
    });
    await database.init();

    const passwordHasher = new PasswordHasher({ cost: config.passwordHashCost });
    await initializeDatabase(database, {
        passwordHasher,
        seedUserPassword: config.seedUserPassword
    });

    const courseRepository = new CourseRepository();
    const userRepository = new UserRepository();
    const enrollmentRepository = new EnrollmentRepository();
    const paymentRepository = new PaymentRepository();
    const auditLogRepository = new AuditLogRepository();
    const financialReportRepository = new FinancialReportRepository();
    const paymentGateway = new PaymentGateway({ apiKey: config.paymentGatewayKey });

    const checkoutService = new CheckoutService({
        database,
        courseRepository,
        userRepository,
        enrollmentRepository,
        paymentRepository,
        auditLogRepository,
        paymentGateway,
        passwordHasher
    });
    const financialReportService = new FinancialReportService({
        database,
        financialReportRepository
    });
    const userService = new UserService({ database, userRepository });

    const checkoutController = new CheckoutController(checkoutService);
    const financialReportController = new FinancialReportController(financialReportService);
    const userController = new UserController(userService);
    const adminAuth = createAdminAuth(config.adminApiKey);

    const app = express();
    app.use(express.json());
    app.use(createRoutes({
        checkoutController,
        financialReportController,
        userController,
        adminAuth
    }));
    app.use(createErrorHandler());

    const server = app.listen(config.port, () => {
        console.log(`Frankenstein LMS rodando na porta ${config.port}...`);
    });

    const shutdown = () => {
        server.close(async () => {
            await database.close();
            process.exit(0);
        });
    };
    process.on('SIGINT', shutdown);
    process.on('SIGTERM', shutdown);

    return app;
}

bootstrap().catch((error) => {
    console.error('Falha ao iniciar a aplicação:', error.message);
    process.exit(1);
});

module.exports = { bootstrap };
