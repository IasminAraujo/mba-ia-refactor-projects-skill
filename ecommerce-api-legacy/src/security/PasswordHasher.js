const crypto = require('crypto');

const SALT_BYTES = 16;
const KEY_LENGTH = 64;
const SCRYPT_R = 8;
const SCRYPT_P = 1;
const HASH_PREFIX = 'scrypt';
const MAX_MEMORY_MULTIPLIER = 3;
const MIN_COST = 1024;

class PasswordHasher {
    constructor({ cost }) {
        if (!Number.isInteger(cost) || cost < MIN_COST || (cost & (cost - 1)) !== 0) {
            throw new Error('Custo de hash de senha inválido');
        }
        this.cost = cost;
    }

    hash(password) {
        const salt = crypto.randomBytes(SALT_BYTES).toString('hex');
        const derivedKey = this.deriveWithCost(password, salt, this.cost);
        return `${HASH_PREFIX}$${this.cost}$${salt}$${derivedKey}`;
    }

    verify(password, storedHash) {
        const parts = typeof storedHash === 'string' ? storedHash.split('$') : [];
        if (parts.length !== 4 || parts[0] !== HASH_PREFIX) return false;

        const cost = Number(parts[1]);
        const isPowerOfTwo = Number.isInteger(cost) && cost >= MIN_COST && (cost & (cost - 1)) === 0;
        if (!isPowerOfTwo) return false;

        const salt = parts[2];
        const expected = Buffer.from(parts[3], 'hex');
        const actual = Buffer.from(this.deriveWithCost(password, salt, cost), 'hex');
        if (expected.length !== actual.length) return false;
        return crypto.timingSafeEqual(expected, actual);
    }

    deriveWithCost(password, salt, cost) {
        return crypto.scryptSync(password, salt, KEY_LENGTH, {
            N: cost,
            r: SCRYPT_R,
            p: SCRYPT_P,
            maxmem: 128 * cost * SCRYPT_R * MAX_MEMORY_MULTIPLIER
        }).toString('hex');
    }
}

module.exports = { PasswordHasher };
