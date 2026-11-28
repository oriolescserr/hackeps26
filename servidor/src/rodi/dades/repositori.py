"""Desa els vehicles a SQLite.

Cada vehicle és una fila amb el JSON sencer i unes poques columnes per buscar-lo.
Cada operació obre la seva connexió i les escriptures van dins `BEGIN IMMEDIATE`:
dos mòbils que desen rodes diferents del mateix cotxe alhora no es trepitgen.
"""

from __future__ import annotations

import sqlite3
from collections.abc import Iterator
from contextlib import contextmanager
from datetime import UTC, datetime
from pathlib import Path

from ..model import Pneumatic, Posicio, Vehicle, normalitza_matricula


class RepositoriVehicles:
    def __init__(self, cami: Path) -> None:
        cami.parent.mkdir(parents=True, exist_ok=True)
        self._cami = cami
        with self._connexio() as c:
            c.execute("PRAGMA journal_mode=WAL")
            c.execute(
                """CREATE TABLE IF NOT EXISTS vehicles (
                    id TEXT PRIMARY KEY,
                    matricula TEXT NOT NULL,
                    actualitzat TEXT NOT NULL,
                    dades TEXT NOT NULL
                )"""
            )
            c.execute("CREATE INDEX IF NOT EXISTS vehicles_matricula ON vehicles (matricula)")

    def obte(self, id: str) -> Vehicle | None:
        with self._connexio() as c:
            return self._llegeix(c, id)

    def llista(self, matricula: str | None = None, limit: int = 50) -> list[Vehicle]:
        sql = "SELECT dades FROM vehicles"
        params: list[object] = []
        if matricula:
            sql += " WHERE matricula = ?"
            params.append(normalitza_matricula(matricula))
        sql += " ORDER BY actualitzat DESC LIMIT ?"
        params.append(limit)
        with self._connexio() as c:
            return [Vehicle.model_validate_json(fila[0]) for fila in c.execute(sql, params)]

    def desa(self, vehicle: Vehicle) -> Vehicle:
        """Crea o substitueix el vehicle. Repetir la mateixa crida no fa res de més."""
        with self._transaccio() as c:
            anterior = self._llegeix(c, vehicle.id)
            return self._escriu(c, vehicle, creat=anterior.creat if anterior else None)

    def desa_pneumatic(self, id: str, posicio: Posicio, pneumatic: Pneumatic) -> Vehicle | None:
        """Desa una sola roda sense tocar les altres. None si el vehicle no existeix."""
        with self._transaccio() as c:
            vehicle = self._llegeix(c, id)
            if vehicle is None:
                return None
            pneumatics = {**vehicle.pneumatics, posicio: pneumatic}
            return self._escriu(c, vehicle.model_copy(update={"pneumatics": pneumatics}))

    @contextmanager
    def _connexio(self) -> Iterator[sqlite3.Connection]:
        connexio = sqlite3.connect(self._cami, timeout=10, isolation_level=None)
        try:
            yield connexio
        finally:
            connexio.close()

    @contextmanager
    def _transaccio(self) -> Iterator[sqlite3.Connection]:
        with self._connexio() as c:
            c.execute("BEGIN IMMEDIATE")
            try:
                yield c
            except BaseException:
                c.execute("ROLLBACK")
                raise
            c.execute("COMMIT")

    @staticmethod
    def _llegeix(c: sqlite3.Connection, id: str) -> Vehicle | None:
        fila = c.execute("SELECT dades FROM vehicles WHERE id = ?", (id,)).fetchone()
        return Vehicle.model_validate_json(fila[0]) if fila else None

    @staticmethod
    def _escriu(c: sqlite3.Connection, vehicle: Vehicle, creat: datetime | None = None) -> Vehicle:
        ara = datetime.now(UTC).replace(microsecond=0)
        desat = vehicle.model_copy(
            update={"creat": creat or vehicle.creat or ara, "actualitzat": ara}
        )
        c.execute(
            """INSERT INTO vehicles (id, matricula, actualitzat, dades) VALUES (?, ?, ?, ?)
               ON CONFLICT (id) DO UPDATE SET
                 matricula = excluded.matricula,
                 actualitzat = excluded.actualitzat,
                 dades = excluded.dades""",
            (desat.id, desat.matricula, ara.isoformat(), desat.model_dump_json()),
        )
        return desat
