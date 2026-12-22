"""Small web application used for the DevOps deployment exercise."""
import os
from flask import Flask, jsonify

def create_app(test_config=None):
    app = Flask(__name__)
    app.config.from_mapping(SECRET_KEY=os.environ.get("APP_SECRET_KEY", "development-only"))
    if test_config:
        app.config.update(test_config)

    @app.get("/")
    def index():
        return jsonify({
            "service": os.environ.get("APP_NAME", "company-infrastructure-demo"),
            "message": "Application is running behind Nginx.",
            "health": "/health",
        })

    @app.get("/health")
    def health():
        return jsonify({"status": "ok"}), 200

    return app
