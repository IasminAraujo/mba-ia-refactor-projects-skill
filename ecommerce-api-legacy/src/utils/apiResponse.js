const { HTTP_STATUS } = require('../http/httpStatus');

function success(res, data, statusCode = HTTP_STATUS.OK) {
    return res.status(statusCode).json({ dados: data, erro: null });
}

module.exports = { success };
