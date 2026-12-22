const { APPROVED_CARD_PREFIX, PAYMENT_STATUS } = require('../domain/constants');

class PaymentGateway {
    constructor({ apiKey }) {
        if (!apiKey) throw new Error('Chave do gateway de pagamento não configurada');
        this.apiKey = apiKey;
    }

    authorize(cardNumber) {
        if (!this.apiKey) throw new Error('Chave do gateway de pagamento não configurada');
        return cardNumber.startsWith(APPROVED_CARD_PREFIX)
            ? PAYMENT_STATUS.PAID
            : PAYMENT_STATUS.DENIED;
    }
}

module.exports = { PaymentGateway };
