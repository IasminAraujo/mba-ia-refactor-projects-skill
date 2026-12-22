const { ValidationError } = require('../errors');

function validateUserId(rawId) {
    const id = Number(rawId);
    if (!Number.isInteger(id) || id <= 0) {
        throw new ValidationError('id deve ser um inteiro positivo');
    }
    return id;
}

module.exports = { validateUserId };
