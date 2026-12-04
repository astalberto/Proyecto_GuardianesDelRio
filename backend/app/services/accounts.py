"""La propia cuenta: `POST/PATCH/DELETE /me` y la asignación de roles (ADR-0026).

- `POST /me` crea `users/{uid}` una sola vez, con un alias propuesto por el servidor; si ya
  existe, lo devuelve. Así la app lo puede llamar cada vez que alguien entra.
- `PATCH /me` solo cambia el alias, validado por `services/alias.py`.
- `DELETE /me` borra todo lo del usuario y después su cuenta de Auth (derecho de
  eliminación de la LOPDP). Si falla a mitad, repetirlo termina el trabajo.
"""

from __future__ import annotations

from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Any, Protocol

from app.auth.firebase_auth import CurrentUser
from app.errors import ApiError
from app.schemas.accounts import AdminAccount, Profile, Role
from app.services import alias as aliases
from app.services.photos import (
    NoPhotoStore,
    PhotoDeleteFailed,
    PhotoStore,
    photo_delete_error,
)

#: Cuántos perfiles lee como máximo `GET /admin/users` (Firestore cobra por documento leído).
MAX_USERS_SCAN = 1000


class AccountStore(Protocol):
    """`users/{uid}` y los datos del usuario en Firestore (o un doble en las pruebas)."""

    def create_once(self, uid: str, data: dict[str, Any]) -> dict[str, Any] | None:
        """Crea `users/{uid}`. Si ya existía, no escribe y devuelve lo guardado; si lo creó, `None`."""
        ...

    def update_alias(self, uid: str, alias: str) -> dict[str, Any] | None:
        """Cambia el alias y devuelve el documento; `None` si no existe."""
        ...

    def copy_role(self, uid: str, role: str) -> None:
        """Copia el rol en `users/{uid}` si el documento existe."""
        ...

    def delete_all(self, uid: str) -> None:
        """Borra `users/{uid}`, `progress/{uid}` y los `progress_events` y `reports` del usuario."""
        ...

    def list_profiles(self, *, max_docs: int) -> list[tuple[str, dict[str, Any]]]:
        """Hasta `max_docs` documentos de `users/`, como `(uid, datos)`."""
        ...


class AccountAuth(Protocol):
    """Las cuentas de Firebase Auth (Admin SDK)."""

    def delete_user(self, uid: str) -> None:
        """Borra la cuenta; si ya no existía, no hace nada."""
        ...

    def set_role(self, uid: str, role: str) -> bool:
        """Pone el claim `role`; `False` si la cuenta no existe."""
        ...

    def exists(self, uid: str) -> bool:
        """`True` si la cuenta existe en Firebase Auth."""
        ...


@dataclass(frozen=True)
class EnsuredProfile:
    profile: Profile
    #: `False` si ya existía y se devolvió el guardado.
    created: bool


class AccountService:
    def __init__(
        self, store: AccountStore, auth: AccountAuth, photos: PhotoStore | None = None
    ) -> None:
        self._store = store
        self._auth = auth
        self._photos = photos or NoPhotoStore()

    def ensure(self, *, user: CurrentUser, now: datetime) -> EnsuredProfile:
        data = {
            "alias": aliases.propose(),
            "role": user.role,
            "provider": user.provider,
            "createdAt": now,
        }
        existing = self._store.create_once(user.uid, data)
        if existing is not None:
            return EnsuredProfile(_profile(existing), created=False)
        return EnsuredProfile(_profile(data), created=True)

    def update_alias(self, *, user: CurrentUser, alias: str) -> Profile:
        try:
            clean = aliases.validate(alias)
        except aliases.InvalidAlias as error:
            raise ApiError(422, "invalid_alias", str(error)) from error
        updated = self._store.update_alias(user.uid, clean)
        if updated is None:
            raise ApiError(404, "profile_not_found", "La cuenta todavía no tiene perfil")
        return _profile(updated)

    def delete(self, *, user: CurrentUser) -> None:
        # Primero los datos: si se borrara antes la cuenta, el token dejaría de servir y
        # no se podría repetir la llamada para terminar. Las fotos de sus reportes van
        # antes que los reportes, por lo mismo (ADR-0023).
        try:
            self._photos.delete_user_photos(user.uid)
        except PhotoDeleteFailed as error:
            raise photo_delete_error(error) from error
        self._store.delete_all(user.uid)
        self._auth.delete_user(user.uid)

    def list_accounts(self, *, limit: int) -> list[AdminAccount]:
        """Para el admin: las cuentas con perfil (`users/{uid}`), de la más nueva a la más
        vieja. Un invitado no tiene perfil, así que no aparece."""
        accounts: list[AdminAccount] = []
        for uid, data in self._store.list_profiles(max_docs=MAX_USERS_SCAN):
            try:
                accounts.append(AdminAccount(uid=uid, **data))
            except ValueError:
                continue  # un perfil que no se entiende no tumba el listado
        oldest = datetime.min.replace(tzinfo=UTC)
        accounts.sort(key=lambda account: account.createdAt or oldest, reverse=True)
        return accounts[:limit]

    def delete_account(self, *, uid: str, admin: CurrentUser) -> None:
        """Lo mismo que "Eliminar mi cuenta", hecho por un admin: datos y cuenta de Auth."""
        if uid == admin.uid:
            raise ApiError(400, "cannot_delete_self", "Para borrar tu propia cuenta usa DELETE /me")
        if not self._auth.exists(uid):
            raise ApiError(404, "user_not_found", "Esa cuenta no existe")
        self.delete(user=CurrentUser(uid=uid, role=Role.USER, is_anonymous=False))

    def set_role(self, *, uid: str, role: Role) -> None:
        if not self._auth.set_role(uid, role.value):
            raise ApiError(404, "user_not_found", "Esa cuenta no existe")
        self._store.copy_role(uid, role.value)


def _profile(data: dict[str, Any]) -> Profile:
    return Profile(alias=data["alias"], role=data.get("role", "user"), provider=data.get("provider", ""))
