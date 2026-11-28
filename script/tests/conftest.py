import json

from rodi.config import DIR_CONTRACTE


def llegeix_contracte(nom: str):
    return json.loads((DIR_CONTRACTE / nom).read_text(encoding="utf-8"))
