import os
bind = f"127.0.0.1:{os.environ.get('APP_PORT', '8000')}"
workers = 2
worker_class = "sync"
timeout = 30
accesslog = "-"
errorlog = "-"
capture_output = True
