---
name: seguridad-app
description: Checklist de seguridad defensiva específico de este sistema (token ORDS, aislamiento por empresa, administradores, PL/SQL dinámico, CORS por módulo, asistente con IA que ejecuta SQL, Cloudinary, backup por correo, XSS en el front, secretos y dependencias). Usar al revisar cambios sensibles o pedir una auditoría. Complementa a la skill integrada security-review.
---

# Seguridad de la aplicación

Solo análisis defensivo sobre el repo. Nada de pruebas activas contra ORDS, Cloudinary ni la API
de Claude. Nunca copiar un secreto a un informe.

## Autenticación (`db/auth.sql`, `src/lib/api.ts`)
- [ ] Todo handler valida el token con `PKG_AUTH.VALIDAR_TOKEN` (vigencia + cuenta activa).
- [ ] Login: un único 401 "Usuario o contraseña incorrectos" (sin enumerar cuentas);
      `/auth/recuperar` siempre 200 neutro.
- [ ] Cambio de contraseña e inactivar revocan sesiones.
- [ ] Token en `sessionStorage` + `BroadcastChannel`, nunca `localStorage` (decisión documentada).

## Autorización
- [ ] Administración (`usuarios`, páginas, permisos) con `VALIDAR_TOKEN_ADMIN` → 403.
- [ ] `USUARIO_PAGINAS` es el **menú**, no un control: un endpoint nuevo solo pide sesión salvo
      que valide algo más. Señalar si un endpoint sensible depende solo del menú.
- [ ] **Aislamiento por empresa**: `idEmpresa` exigido, en todas las subconsultas, en el
      `UPDATE`/`DELETE` (fila **y** destino), JOIN al padre cuando la columna falta o es copiada.
      ¿Se puede leer o mover un `:id` de otra empresa?
- [ ] Nadie se elimina ni inactiva a sí mismo.

## PL/SQL
- [ ] `EXECUTE IMMEDIATE` / `OPEN … FOR` con texto: solo binds; identificadores con
      `DBMS_ASSERT` o lista blanca.
- [ ] Mensajes de error que no filtran SQL ni estructura.
- [ ] Sin `GRANT`s amplios ni objetos públicos nuevos.

## Asistente con IA (`db/asistente.sql`)
- [ ] Solo `SELECT`; tablas privadas (`IA_*`, `TOKENS`, `USUARIOS`, `CLOUDINARY_CONFIG`, las de
      `ES_PRIVADA`) no consultables; usuarios por `V_IA_USUARIOS`.
- [ ] `OCULTAR_ESTRUCTURA` y errores genéricos: la respuesta no nombra tablas ni muestra SQL.
- [ ] Prompt injection desde datos: ningún resultado le da una herramienta que escriba.
- [ ] Límite diario por usuario vigente; la clave solo en `IA_CONFIG`.

## Archivos (Cloudinary)
- [ ] `api_secret` solo en `CLOUDINARY_CONFIG`; nunca en `VITE_*`.
- [ ] URL guardada validada contra `https://` (un `javascript:` en `href` ejecuta script).
- [ ] Datos de otra app (justificaciones) también validados antes de ir a un `href`.

## Backup (`db/backup.sql`)
- [ ] Tabla nueva con secretos en `c_sin_datos` **y** en `ES_PRIVADA`.
- [ ] `CONTRASENA_HASH` y `SALT` no viajan.

## Front
- [ ] Sin `dangerouslySetInnerHTML` con datos (hoy solo el script del tema en `__root.tsx`);
      `Markdown.tsx` sin HTML crudo ni `javascript:`.
- [ ] Links externos con `rel="noopener noreferrer"`.

## Infraestructura y secretos
- [ ] `.env.local` gitignored (`*.local`) y no trackeado (`git ls-files`).
- [ ] `ORIGINS_ALLOWED` del módulo acotado a `www.ctell.online` y `localhost:8080`.
- [ ] Workflows sin `${{ }}` con datos controlables dentro de `run`.
- [ ] `.claude/settings*.json` sin `allow` de comandos destructivos.
- [ ] `npm audit --omit=dev` como información; no actualizar sin aprobación.

## Pendientes conocidos (no reportarlos como nuevos)
Hash SHA-256 en vez de PBKDF2 (falta `DBMS_CRYPTO`); sin rate limiting; permisos por página solo
en el menú. Sí señalar si un cambio los **empeora**.

## Formato del hallazgo
Severidad · archivo:línea · entrada que controla el atacante · qué obtiene · mitigación · ¿nuevo o
preexistente?
