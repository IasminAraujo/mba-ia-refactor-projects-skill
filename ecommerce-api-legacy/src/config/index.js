const REQUIRED_ENV_VARS = [
    'DB_USER',
    'DB_PASS',
    'PAYMENT_GATEWAY_KEY',
    'SMTP_USER',
    'ADMIN_API_KEY',
    'SEED_USER_PASSWORD'
];

const DEFAULT_PORT = 3000;
const DEFAULT_DATABASE_URI = 'file:lms_memory_db?mode=memory&cache=shared';
const DEFAULT_DATABASE_POOL_SIZE = 5;
const DEFAULT_PASSWORD_HASH_COST = 16384;

function requireEnv(env, name) {
    const value = env[name];
    if (typeof value !== 'string' || value.trim().length === 0) {
        throw new Error(`Configuração obrigatória ausente: ${name}`);
    }
    return value;
}

function parsePositiveInteger(rawValue, name, fallback) {
    if (rawValue === undefined || rawValue === '') return fallback;
    const value = Number(rawValue);
    if (!Number.isInteger(value) || value <= 0) {
        throw new Error(`Configuração inválida para ${name}`);
    }
    return value;
}

function parsePasswordHashCost(rawValue) {
    if (rawValue === undefined || rawValue === '') return DEFAULT_PASSWORD_HASH_COST;
    const cost = Number(rawValue);
    const isPowerOfTwo = Number.isInteger(cost) && cost > 0 && (cost & (cost - 1)) === 0;
    if (!isPowerOfTwo || cost < 1024) {
        throw new Error('Configuração inválida para PASSWORD_HASH_COST');
    }
    return cost;
}

function loadConfig(env = process.env) {
    const missing = REQUIRED_ENV_VARS.filter((name) => {
        const value = env[name];
        return typeof value !== 'string' || value.trim().length === 0;
    });

    if (missing.length > 0) {
        throw new Error(`Configuração obrigatória ausente: ${missing.join(', ')}`);
    }

    return Object.freeze({
        port: parsePositiveInteger(env.PORT, 'PORT', DEFAULT_PORT),
        databaseUri: typeof env.DATABASE_URI === 'string' && env.DATABASE_URI.trim().length > 0
            ? env.DATABASE_URI
            : DEFAULT_DATABASE_URI,
        databasePoolSize: parsePositiveInteger(env.DB_POOL_SIZE, 'DB_POOL_SIZE', DEFAULT_DATABASE_POOL_SIZE),
        dbUser: requireEnv(env, 'DB_USER'),
        dbPass: requireEnv(env, 'DB_PASS'),
        paymentGatewayKey: requireEnv(env, 'PAYMENT_GATEWAY_KEY'),
        smtpUser: requireEnv(env, 'SMTP_USER'),
        adminApiKey: requireEnv(env, 'ADMIN_API_KEY'),
        seedUserPassword: requireEnv(env, 'SEED_USER_PASSWORD'),
        passwordHashCost: parsePasswordHashCost(env.PASSWORD_HASH_COST)
    });
}

module.exports = { loadConfig };
