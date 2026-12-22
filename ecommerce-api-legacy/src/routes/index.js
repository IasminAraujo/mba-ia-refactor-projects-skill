const { Router } = require('express');
const { NotFoundError } = require('../errors');

function createRoutes({ checkoutController, financialReportController, userController, adminAuth }) {
    const router = Router();

    router.post('/api/checkout', (req, res, next) => checkoutController.checkout(req, res, next));
    router.get('/api/admin/financial-report', adminAuth, (req, res, next) => financialReportController.generate(req, res, next));
    router.delete('/api/users/:id', adminAuth, (req, res, next) => userController.deleteUser(req, res, next));
    router.use((_req, _res, next) => next(new NotFoundError('Rota não encontrada')));

    return router;
}

module.exports = { createRoutes };
