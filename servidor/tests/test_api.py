"""L'API que fan servir els mòbils i la pàgina del taller."""

from conftest import llegeix_contracte

ID = "6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c"
RODA = {"profunditat_mm": {"interior": 4.8, "centre": 5.0, "exterior": 4.9}}


def crea(client, matricula="1234 klm"):
    resposta = client.put(f"/api/vehicles/{ID}", json={"id": ID, "matricula": matricula})
    assert resposta.status_code == 200
    return resposta.json()


def test_salut(client):
    assert client.get("/salut").json()["estat"] == "ok"


def test_pagina_del_taller(client):
    resposta = client.get("/")
    assert resposta.status_code == 200
    assert "Rodi Vision" in resposta.text


def test_crear_i_trobar_per_matricula(client):
    vehicle = crea(client)
    assert vehicle["matricula"] == "1234KLM"
    assert vehicle["creat"] and vehicle["actualitzat"]
    trobats = client.get("/api/vehicles", params={"matricula": "1234-KLM"}).json()
    assert [v["id"] for v in trobats] == [ID]


def test_repetir_la_creacio_no_duplica_ni_canvia_la_data(client):
    primer = crea(client)
    segon = crea(client)
    assert segon["creat"] == primer["creat"]
    assert len(client.get("/api/vehicles").json()) == 1


def test_dos_mobils_desen_rodes_diferents(client):
    crea(client)
    client.put(f"/api/vehicles/{ID}/pneumatics/DE", json=RODA)
    vehicle = client.put(f"/api/vehicles/{ID}/pneumatics/PD", json=RODA).json()
    assert set(vehicle["pneumatics"]) == {"DE", "PD"}


def test_informe(client):
    crea(client)
    client.put(f"/api/vehicles/{ID}/pneumatics/DE", json=RODA)
    informe = client.get(f"/api/vehicles/{ID}/informe").json()
    assert informe["pneumatics"]["DE"]["estat"] == "correcte"
    assert informe["falten"] == ["DD", "PE", "PD"]


def test_vehicle_exemple_es_desa_sencer(client):
    exemple = llegeix_contracte("vehicle.exemple.json")
    desat = client.put(f"/api/vehicles/{exemple['id']}", json=exemple).json()
    assert desat["pneumatics"] == exemple["pneumatics"]


def test_errors(client):
    assert client.get(f"/api/vehicles/{ID}").status_code == 404
    assert client.put(f"/api/vehicles/{ID}/pneumatics/DE", json=RODA).status_code == 404
    assert client.put(f"/api/vehicles/{ID}/pneumatics/XX", json=RODA).status_code == 422
    assert client.put(
        f"/api/vehicles/{ID}", json={"id": "un-altre", "matricula": "X"}
    ).status_code in (400, 422)
    crea(client)
    camp_desconegut = {**RODA, "pressio": 2.2}
    assert client.put(f"/api/vehicles/{ID}/pneumatics/DE", json=camp_desconegut).status_code == 422


def test_text_del_flanc(client):
    dades = client.post("/api/flanc/text", json={"text": "205/55 R16 91V"}).json()
    assert dades["mida"]["amplada"] == 205
