const { success } = require('../utils/apiResponse');

class FinancialReportController {
    constructor(financialReportService) {
        this.financialReportService = financialReportService;
    }

    async generate(req, res, next) {
        try {
            const report = await this.financialReportService.generate();
            return success(res, report);
        } catch (error) {
            return next(error);
        }
    }
}

module.exports = { FinancialReportController };
