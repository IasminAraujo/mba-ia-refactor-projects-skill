from flask import jsonify

STATUS_OK = 200
STATUS_CRIADO = 201


def resposta_sucesso(dados=None, mensagem=None, status=STATUS_OK):
    return jsonify({
        "dados": dados,
        "sucesso": True,
        "mensagem": mensagem,
        "erro": None,
    }), status


def resposta_erro(mensagem: str, status: int = 400):
    return jsonify({
        "dados": None,
        "sucesso": False,
        "mensagem": None,
        "erro": mensagem,
    }), status
