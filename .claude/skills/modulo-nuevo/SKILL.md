---
name: modulo-nuevo
description: Proceso de punta a punta para una tabla o pantalla nueva — db/<tabla>.sql, tipos y funciones en api.ts, ruta, menú, permisos, exportación, manual y orden de publicación. Usar cuando se pida "un módulo nuevo", "una pantalla para la tabla X" o "el ABM de X".
---

# Módulo nuevo

Fuente de verdad: `docs/GUIA-IMPLEMENTACION.md` (backend) y `docs/GUIA-FRONTEND.md` (§2 página,
§3 menú, §4 API, §5 listados, §6 formularios). Regla: **cada tabla del backend lleva su página**.

## 1. Preguntas antes de empezar

Resolver con el repo; preguntar a Jose solo lo que no se pueda deducir:

- ¿DDL de la tabla? (Los `db/*.sql` no crean tablas; pedir `USER_TAB_COLUMNS` si no está.)
- ¿Por empresa, por empresa y sucursal, o sin `ID_EMPRESA` (cuelga de un padre)?
- ¿ABM simple, cabecera + detalle, máquina de estados, reporte (→ Excel/PDF)?
- ¿Mueve stock o plata? (→ `PKG_STOCK`, reversión en la baja o 409.)
- ¿Tiene archivos? (→ Cloudinary, URL `https://`.) ¿Secretos? (→ backup y asistente.)
- ¿Qué FK elige el formulario (`SelectorModal`, con `alta` si es un catálogo de un campo)?

## 2. Checklist

Backend (skill `backend-ords`):
- [ ] `db/<tabla>.sql` + `PKG_<TABLA>`, modelo copiado de un archivo parecido.
- [ ] `ORIGINS_ALLOWED` del módulo; verificación final; orden de ejecución anotado.
- [ ] Regla de empresa nueva → `INSTRUCCIONES` de `db/asistente.sql`.

Front (skill `frontend-sitio`):
- [ ] Tipos y funciones en `src/lib/api.ts`.
- [ ] `src/routes/_auth.<ruta>.tsx` con `AppLayout active="/<ruta>"`.
- [ ] `empresa.id` en `queryKey`/`enabled`; edición con `obtener()` si hay textos recortados.
- [ ] Nombre en `ICONOS_PAGINA` de `menu-iconos.ts`.

Lo hace Jose:
- [ ] Ejecutar el `.sql` en APEX (con `npm run dev` frenado) y mirar la verificación.
- [ ] Administración → Páginas (módulo, nombre, ruta, entrada D/O/R) y Permisos por empresa.

Documentación (skill `documentar-cambios`):
- [ ] `CLAUDE.md`: estructura, endpoints y ruta. `README.md`: orden de ejecución y endpoints.
- [ ] Manual: `docs/MANUAL-DE-USO.md`, `_auth.ayuda.tsx`, `public/manual.html` si aplica.

Validación (skill `validar-cambios`): `npx tsc --noEmit` y `npm run lint`.

## 3. Orden de publicación

1. Jose ejecuta `db/<tabla>.sql` (y sus dependencias, en orden).
2. Jose hace commit + push (publica en www.ctell.online).
3. Alta de la página y permisos.
4. Verificar en producción (skill `deploy-web`).
