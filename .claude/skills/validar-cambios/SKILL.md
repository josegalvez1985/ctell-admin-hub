---
name: validar-cambios
description: Qué validaciones existen en este repo y cómo correrlas (tsc, ESLint + verificar-iconos + verificar-convenciones, build), qué no se puede verificar desde aquí (los db/*.sql, el flujo contra ORDS real) y cómo reportarlo con honestidad. Usar al terminar cualquier cambio de código, antes de entregar. Versión de este repo de test-driven-development/testing-workflow — no hay framework de pruebas.
---

# Validar un cambio

**No hay pruebas automatizadas** ni ambiente de prueba. Agregar un framework se propone, no se
instala sin aprobación.

## Validación automática (la misma que corre `ci.yml`)

Correr en primer plano y reportar el resultado real:

| Paso | Comando | Notas |
| --- | --- | --- |
| Type-check | `npx tsc --noEmit` | Rápido |
| Lint + convenciones | `npm run lint` | ESLint + `verificar-iconos` + `verificar-convenciones` (`:body`+`JSON_VALUE`, `ui/form` sin contexto, filtro de empresa opcional en `db/`, `queryKey` sin empresa) |
| Solo convenciones | `npm run verificar-convenciones` | Si solo se tocó `db/` |
| Build | `npm run build` | Si se tocó config, rutas o imports dinámicos |

Archivos cambiados: `git diff --name-only` y `git ls-files --others --exclude-standard`.

Si algo falla, distinguir **nuevo** (archivo tocado) de **preexistente**. Nunca `git stash` ni
`git checkout` para comparar; para la versión anterior, `git show HEAD:<archivo>`.

## Lo que NO se puede verificar desde aquí — decirlo siempre

- **Que un `.sql` compile y funcione**: lo ejecuta Jose en APEX. Dejarle qué mirar en la salida
  (bloque `USER_OBJECTS`/`USER_ERRORS`: `VALID`, sin errores).
- **El flujo real contra ORDS**: `npm run dev` pega a producción. Leer sí; crear, editar o borrar
  registros requiere aprobación.

## Pruebas manuales para la entrega

Ruta y pasos con el resultado esperado; celular y escritorio; claro y oscuro; cambio de empresa y
sucursal (que no queden datos de la anterior); vacío y error; si es un listado exportable, que el
Excel/PDF traiga lo mismo que se ve; si mueve stock, que `/existencias` y la caja reflejen el
cambio.

## Formato del reporte

| Verificación | Resultado |
| --- | --- |
| `npx tsc --noEmit` | ✅ / ❌ N errores (nuevos: …) |
| `npm run lint` | … |
| `npm run build` | … / no corrido (motivo) |
| `.sql` | no verificable aquí: ejecutar en APEX y revisar … |
| Manual | pendiente para Jose: … |

"No verificado" es una respuesta válida. "Pasó" solo si se corrió y se vio la salida.
