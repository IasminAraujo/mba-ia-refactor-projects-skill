const { ValidationError } = require('../errors');

const MAX_NAME_LENGTH = 200;
const MAX_EMAIL_LENGTH = 254;
const MAX_PASSWORD_LENGTH = 128;
const CARD_PATTERN = /^\d{12,19}$/;
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function validateCheckoutInput(body) {
    if (!body || typeof body !== 'object' || Array.isArray(body)) {
        throw new ValidationError('Corpo da requisição inválido');
    }

    const errors = [];

    const name = typeof body.usr === 'string' ? body.usr.trim() : '';
    if (!name || name.length > MAX_NAME_LENGTH) {
        errors.push(`usr deve ser uma string não vazia com até ${MAX_NAME_LENGTH} caracteres`);
    }

    const email = typeof body.eml === 'string' ? body.eml.trim() : '';
    if (!email || email.length > MAX_EMAIL_LENGTH || !EMAIL_PATTERN.test(email)) {
        errors.push('eml deve ser um e-mail válido');
    }

    const password = typeof body.pwd === 'string' ? body.pwd : '';
    if (!password.trim() || password.length > MAX_PASSWORD_LENGTH) {
        errors.push(`pwd deve ser uma string não vazia com até ${MAX_PASSWORD_LENGTH} caracteres`);
    }

    const courseId = Number(body.c_id);
    if (!Number.isInteger(courseId) || courseId <= 0) {
        errors.push('c_id deve ser um inteiro positivo');
    }

    const card = typeof body.card === 'string' ? body.card.trim() : '';
    if (!CARD_PATTERN.test(card)) {
        errors.push('card deve conter de 12 a 19 dígitos');
    }

    if (errors.length > 0) throw new ValidationError(errors.join('; '));

    return { name, email, password, courseId, card };
}

module.exports = { validateCheckoutInput };
