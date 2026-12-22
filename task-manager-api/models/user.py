from flask import current_app
from werkzeug.security import check_password_hash, generate_password_hash

from constants import DEFAULT_PASSWORD_HASH_METHOD, DEFAULT_USER_ROLE
from database import db
from utils.dates import utcnow


class User(db.Model):
    __tablename__ = 'users'

    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(100), nullable=False)
    email = db.Column(db.String(150), unique=True, nullable=False)
    password = db.Column(db.String(255), nullable=False)
    role = db.Column(db.String(50), default=DEFAULT_USER_ROLE)
    active = db.Column(db.Boolean, default=True)
    created_at = db.Column(db.DateTime, default=utcnow)

    def set_password(self, password):
        method = current_app.config.get('PASSWORD_HASH_METHOD', DEFAULT_PASSWORD_HASH_METHOD)
        self.password = generate_password_hash(password, method=method)

    def check_password(self, password):
        try:
            return check_password_hash(self.password, password)
        except ValueError:
            return False
