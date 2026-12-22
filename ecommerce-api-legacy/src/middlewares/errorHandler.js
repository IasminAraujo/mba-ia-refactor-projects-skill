const { AppError, ERROR_CODES } = require('../errors');
const { HTTP_STATUS } = require('../http/httpStatus');

function createErrorHandler() {
    return (error, _req, res, _next) => {
        if (error instanceof AppError) {
            return res.status(error.statusCode).json({
                dados: null,
                erro: { codigo: error.code, mensagem: error.message }
            });
        }

        if (error && error.type === 'entity.parse.failed') {
            return res.status(HTTP_STATUS.BAD_REQUEST).json({
                dados: null,
                erro: { codigo: ERROR_CODES.VALIDATION, mensagem: 'JSON inválido' }
            });
        }

        console.error('Erro não tratado:', error);
        return res.status(HTTP_STATUS.INTERNAL_SERVER_ERROR).json({
            dados: null,
            erro: { codigo: ERROR_CODES.INTERNAL_ERROR, mensagem: 'Erro interno' }
        });
    };
}

module.exports = { createErrorHandler };
