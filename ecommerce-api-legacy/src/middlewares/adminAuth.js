const crypto = require('crypto');
const { UnauthorizedError } = require('../errors');

function secureEquals(left, right) {
    const leftBuffer = Buffer.from(left);
    const rightBuffer = Buffer.from(right);
    if (leftBuffer.length !== rightBuffer.length) return false;
    return crypto.timingSafeEqual(leftBuffer, rightBuffer);
}

function createAdminAuth(adminApiKey) {
    return (req, _res, next) => {
        const authorization = req.headers.authorization || '';
        const [scheme, token] = authorization.split(' ');
        if (scheme !== 'Bearer' || !token || !secureEquals(token, adminApiKey)) {
            return next(new UnauthorizedError('Autenticação obrigatória'));
        }
        return next();
    };
}

module.exports = { createAdminAuth };
