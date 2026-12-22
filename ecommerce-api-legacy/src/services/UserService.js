const { NotFoundError } = require('../errors');

class UserService {
    constructor({ database, userRepository }) {
        this.database = database;
        this.userRepository = userRepository;
    }

    async deleteUser(id) {
        return this.database.withTransaction(async (session) => {
            const changes = await this.userRepository.deleteById(session, id);
            if (changes === 0) throw new NotFoundError('Usuário não encontrado');
            return { mensagem: 'Usuário deletado, mas as matrículas e pagamentos ficaram sujos no banco.' };
        });
    }
}

module.exports = { UserService };
