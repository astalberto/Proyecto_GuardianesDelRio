"""Cuentas en Firestore y en Firebase Auth con el Admin SDK (ADR-0026).

Nadie escribe `users/{uid}` desde la app (`firestore.rules`): solo este backend.
"""

from __future__ import annotations

from typing import Any

from firebase_admin import auth
from google.api_core.exceptions import AlreadyExists, NotFound
from google.cloud import firestore

from app.firebase import get_app

#: Firestore admite 500 escrituras por lote; se deja margen.
_BATCH = 400


class FirestoreAccountStore:
    def __init__(self, client: firestore.Client) -> None:
        self._db = client

    def create_once(self, uid: str, data: dict[str, Any]) -> dict[str, Any] | None:
        ref = self._db.document(f"users/{uid}")
        try:
            # create() falla si el documento ya existe: dos POST /me no pisan el alias.
            ref.create(data)
        except AlreadyExists:
            return ref.get().to_dict()
        return None

    def update_alias(self, uid: str, alias: str) -> dict[str, Any] | None:
        ref = self._db.document(f"users/{uid}")
        try:
            ref.update({"alias": alias})
        except NotFound:
            return None
        return ref.get().to_dict()

    def copy_role(self, uid: str, role: str) -> None:
        try:
            self._db.document(f"users/{uid}").update({"role": role})
        except NotFound:
            pass  # sin perfil todavía: POST /me copiará el rol del token

    def delete_all(self, uid: str) -> None:
        refs = [self._db.document(f"users/{uid}"), self._db.document(f"progress/{uid}")]
        for collection in ("progress_events", "reports"):
            query = self._db.collection(collection).where(filter=firestore.FieldFilter("uid", "==", uid))
            for snapshot in query.stream():
                refs.append(snapshot.reference)
                # La copia pública de un reporte aprobado (ADR-0035) se va con él.
                if collection == "reports" and (public_id := (snapshot.to_dict() or {}).get("publicId")):
                    refs.append(self._db.document(f"publicReports/{public_id}"))
        for start in range(0, len(refs), _BATCH):
            batch = self._db.batch()
            for ref in refs[start : start + _BATCH]:
                batch.delete(ref)  # borrar algo que no existe no es un error
            batch.commit()

    def list_profiles(self, *, max_docs: int) -> list[tuple[str, dict[str, Any]]]:
        return [(doc.id, doc.to_dict() or {}) for doc in self._db.collection("users").limit(max_docs).stream()]


class FirebaseAccountAuth:
    def delete_user(self, uid: str) -> None:
        try:
            auth.delete_user(uid, app=get_app())
        except auth.UserNotFoundError:
            pass  # un DELETE /me repetido

    def exists(self, uid: str) -> bool:
        try:
            auth.get_user(uid, app=get_app())
        except auth.UserNotFoundError:
            return False
        return True

    def set_role(self, uid: str, role: str) -> bool:
        try:
            claims = dict(auth.get_user(uid, app=get_app()).custom_claims or {})
        except auth.UserNotFoundError:
            return False
        # set_custom_user_claims reemplaza todos los claims: se conservan los demás.
        auth.set_custom_user_claims(uid, {**claims, "role": role}, app=get_app())
        return True
