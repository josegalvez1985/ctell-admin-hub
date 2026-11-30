---
name: backend-ords
description: Convenciones para escribir o revisar el backend Oracle de este proyecto — archivos db/<tabla>.sql idempotentes con paquete PKG_<TABLA> y su módulo ORDS. Usar al crear o modificar endpoints, paquetes PL/SQL, triggers, stock, totales o filtros por empresa. Reemplaza, para este repo, a nodejs/nestjs/postgresql/rest-api-design/database-migrations.
---

# Backend Oracle + ORDS

Fuente de verdad: `docs/GUIA-IMPLEMENTACION.md` y `README.md` → *Backend*. Esto es el checklist.

## Antes de escribir

- [ ] Leer la sección de la guía que aplica: §3 esqueleto y parámetros, §3.1 empresa (y §3.1.1
      sucursal, §3.1.2 tabla sin `ID_EMPRESA`), §3.3 cabecera/detalle, §3.5 estados y triggers,
      §3.5.2 columna nueva, §3.5.3 parámetro nuevo en un `LISTAR` usado, §3.6 stock y plata,
      §3.7 trampas, §3.8 `UNIQUE` sobre texto.
- [ ] Modelo a copiar: `marcas.sql` (catálogo por empresa), `categorias.sql` (body por binds),
      `ventas.sql` / `facturas-compras.sql` (cabecera+detalle+stock), `manuales.sql` (sin
      `ID_EMPRESA`, archivo en Cloudinary), `inventarios.sql` (estados), `vehiculos.sql` +
      `vehiculo-partes.sql` (detalle editable de a una línea).
- [ ] Estructura real: el DDL manda, no los comentarios. Si no está en el repo, pedir
      `USER_TAB_COLUMNS`.

## Reglas del archivo

- `db/<tabla>.sql` con guiones, un paquete `PKG_<TABLA>`, idempotente, **sin DDL** (el DDL va en
  `db/<tabla>-ddl.sql`, se corre una vez).
- Publicación: `BORRAR_MODULO` → `DEFINE_MODULE` → **`SET_MODULE_ORIGINS_ALLOWED`** (por módulo,
  `'https://www.ctell.online,http://localhost:8080'`) → templates/handlers.
- `DEFINE_PARAMETER` escrito **literal, uno por uno**: `authorization` (HEADER IN), `resultado`
  (RESPONSE OUT), `X-APEX-STATUS-CODE` → `status_code` (HEADER OUT). Envolverlo en un helper da
  `ORA-02290` y deja el módulo sin endpoints.
- Encabezado que lista endpoints, tabla(s) y dependencias. Al final, verificación de
  `USER_OBJECTS`/`USER_ERRORS`.
- Orden de ejecución: `auth.sql` primero; `stock.sql` antes de ventas y compras;
  `cloudinary.sql` antes de los que borran archivos; `vehiculo-partes.sql` antes de
  `vehiculos.sql`. Si cambia una regla de empresa, reejecutar también `asistente.sql`.

## Reglas de cada procedimiento

1. `l_sesion := PKG_AUTH.VALIDAR_TOKEN(PKG_AUTH.TOKEN_DE_HEADER(p_authorization))` → 401
   `{"error":"Sesion invalida o vencida"}`. Administración: `VALIDAR_TOKEN_ADMIN` → 403.
2. Parámetro ausente llega como `''`: `NULLIF(TRIM(x), '')` antes de usarlo.
3. **`idEmpresa` obligatorio → 400**. Nunca `l_empresa IS NULL OR ID_EMPRESA = l_empresa`.
   Filtrar también en subconsultas; tabla sin columna o con columna copiada → JOIN al padre.
   Filas heredadas (`ID_EMPRESA` NULL) solo donde está documentado (`marcas`).
4. **El body no se lee con `:body`** (BLOB): cada clave de primer nivel es un bind (`:idEmpresa`).
5. Errores en `p_resultado` como `{"error":"..."}` con `p_status_code` (400/401/403/404/409).
   `ERROR_DE_NEGOCIO` traduce los `ORA-20xxx` de triggers.
6. Techo de 4000 bytes: textos largos recortados en `LISTAR`, enteros en `OBTENER`; nada de
   `JSON_OBJECT` grande anidado en `JSON_ARRAYAGG`; si sigue el 500, bajar `tamanio`.
7. `UPDATE` con `NVL` = conservar; donde el módulo lo documenta, vacío **borra**.
8. SQL dinámico solo con binds.

## Dinero y stock

- Totales **derivados** del detalle, nunca columnas en la cabecera.
- Precio con IVA: `gravado = ROUND(neto / GRAVADA_DIVISION, 2)`, `iva = neto - gravado`;
  divisiones con `NULLIF(…, 0)`.
- Stock **solo** por `PKG_STOCK` (`SALIDA`/`ENTRADA`) con `FOR UPDATE` antes de decidir;
  sin existencia → 409; `ES_GASTO = 'S'` no mueve stock (filtra quien llama).
- Toda baja revierte lo que movió o se rechaza con 409 (venta con cobros, compra con pagos).

## Trampas de PL/SQL ya cometidas (guía §3.7)

`PLS-00231` helper privado en SQL · `PLS-00684` `RETURNING CLOB` suelto · `ORA-00932` `LONG` o
`DISTINCT` sobre CLOB · `ORA-00942` tabla mal escrita (paquete `INVALID`, 500 mudo) · `ORA-02290`
`DEFINE_PARAMETER` en helper · `BOOLEAN` dentro de SQL · `PLS-00201` orden de ejecución.

## Archivos y secretos

- Archivos a Cloudinary (URL validada `https://`), no BLOB: cuota de 25 MB (`ORA-01536`). Borrado
  con `PKG_CLOUDINARY.BORRAR` después del `COMMIT`.
- Tabla nueva con secretos → `c_sin_datos` de `db/backup.sql` **y** `ES_PRIVADA` de
  `db/asistente.sql`.

## Datos

Datos desalineados: la verificación los **cuenta e imprime** el `UPDATE`; no lo corre. Nada de
`DROP`/`TRUNCATE`/`DELETE` masivo sin aprobación de Jose.

## Al terminar

- [ ] Tipos de `src/lib/api.ts` coinciden con lo que devuelve el paquete.
- [ ] `npm run verificar-convenciones` (atrapa `:body`+`JSON_VALUE` y filtro de empresa opcional).
- [ ] Documentación (skill `documentar-cambios`).
- [ ] Avisar: **"ejecutar `db/<tabla>.sql` en APEX, con `npm run dev` frenado, y mirar la salida
      de verificación antes de publicar el front"**. Nadie lo ejecuta desde acá.
