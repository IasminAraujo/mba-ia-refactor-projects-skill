const { validateUserId } = require('../validators/userIdValidator');
const { success } = require('../utils/apiResponse');

class UserController {
    constructor(userService) {
        this.userService = userService;
    }

    async deleteUser(req, res, next) {
        try {
            const id = validateUserId(req.params.id);
            const result = await this.userService.deleteUser(id);
            return success(res, result);
        } catch (error) {
            return next(error);
        }
    }
}

module.exports = { UserController };
