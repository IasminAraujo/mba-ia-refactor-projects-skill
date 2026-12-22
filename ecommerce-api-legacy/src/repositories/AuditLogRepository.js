class AuditLogRepository {
    async create(session, { action }) {
        await session.run(
            "INSERT INTO audit_logs (action, created_at) VALUES (?, datetime('now'))",
            [action]
        );
    }
}

module.exports = { AuditLogRepository };
