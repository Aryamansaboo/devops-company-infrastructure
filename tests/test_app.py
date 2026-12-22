from app import create_app

def test_index_returns_service_and_health_path():
    client = create_app({"TESTING": True}).test_client()
    response = client.get("/")
    assert response.status_code == 200
    assert response.get_json()["health"] == "/health"

def test_health_returns_ok():
    client = create_app({"TESTING": True}).test_client()
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}
