const { HTTP_STATUS } = require('../http/httpStatus');

const ERROR_CODES = Object.freeze({
    VALIDATION: 'VALIDACAO',
    NOT_FOUND: 'NAO_ENCONTRADO',
    PAYMENT_DENIED: 'PAGAMENTO_RECUSADO',
    UNAUTHORIZED: 'NAO_AUTORIZADO',
    INTERNAL_ERROR: 'ERRO_INTERNO'
});

class AppError extends Error {
    constructor(message, { statusCode, code }) {
        super(message);
        this.name = this.constructor.name;
        this.statusCode = statusCode;
        this.code = code;
    }
}

class ValidationError extends AppError {
    constructor(message) {
        super(message, { statusCode: HTTP_STATUS.BAD_REQUEST, code: ERROR_CODES.VALIDATION });
    }
}

class NotFoundError extends AppError {
    constructor(message) {
        super(message, { statusCode: HTTP_STATUS.NOT_FOUND, code: ERROR_CODES.NOT_FOUND });
    }
}

class PaymentDeniedError extends AppError {
    constructor(message) {
        super(message, { statusCode: HTTP_STATUS.BAD_REQUEST, code: ERROR_CODES.PAYMENT_DENIED });
    }
}

class UnauthorizedError extends AppError {
    constructor(message) {
        super(message, { statusCode: HTTP_STATUS.UNAUTHORIZED, code: ERROR_CODES.UNAUTHORIZED });
    }
}

module.exports = {
    ERROR_CODES,
    AppError,
    ValidationError,
    NotFoundError,
    PaymentDeniedError,
    UnauthorizedError
};
