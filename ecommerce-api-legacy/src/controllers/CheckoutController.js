const { validateCheckoutInput } = require('../validators/checkoutValidator');
const { success } = require('../utils/apiResponse');
const { HTTP_STATUS } = require('../http/httpStatus');

class CheckoutController {
    constructor(checkoutService) {
        this.checkoutService = checkoutService;
    }

    async checkout(req, res, next) {
        try {
            const input = validateCheckoutInput(req.body);
            const result = await this.checkoutService.checkout(input);
            return success(res, result, HTTP_STATUS.CREATED);
        } catch (error) {
            return next(error);
        }
    }
}

module.exports = { CheckoutController };
