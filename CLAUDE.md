# CLAUDE.md — Ctell Admin Hub

## Resumen del proyecto

**Ctell Admin Hub** es un sistema administrativo web y PWA para CTELL que gestiona compras, ventas, stock, tesorería y recursos humanos, con login de usuarios. Frontend en React + TanStack; backend en Oracle APEX con ORDS (PL/SQL).

### Stack técnico

| Capa        | Tecnología                               |
| ----------- | ---------------------------------------- |
| Frontend    | TanStack Start (React 19 + SSR disabled) |
| Ruteo       | TanStack Router (file-based routing)     |
| Datos       | TanStack Query                           |
| Estilos     | Tailwind CSS v4 + shadcn/ui              |
| Formularios | react-hook-form + zod                    |
| Build       | Vite 8 (SPA estática)                    |
| Backend     | Oracle APEX + ORDS (REST sobre PL/SQL)   |
| Hosting     | GitHub Pages → www.ctell.online          |

## Estructura del proyecto

```
ctell-admin-hub/
├── db/                        Backend: PL/SQL + ORDS
│   ├── auth.sql              PKG_AUTH: autenticación y sesiones
│   ├── usuarios.sql          PKG_USUARIOS: ABM de usuarios
│   ├── ventas.sql            PKG_VENTAS: punto de venta (cabecera+detalle+cuotas)
│   ├── ventas-cobros.sql     PKG_VENTAS_COBROS: cobros contra ventas
│   ├── facturas-compras.sql  PKG_FACTURAS_COMPRAS: compras (ingresan stock)
│   ├── facturas-compras-pagos.sql  PKG_FACTURAS_COMPRAS_PAGOS: pagos a proveedores
│   ├── dashboard.sql         PKG_DASHBOARD: los indicadores de la home
│   ├── stock.sql             PKG_STOCK: el único que mueve EXISTENCIAS (interno, sin ORDS)
│   ├── cloudinary-ddl.sql    CLOUDINARY_CONFIG: cuenta y api_secret (se corre una vez)
│   ├── cloudinary.sql        PKG_CLOUDINARY: borra archivos de Cloudinary (interno, sin ORDS). Va antes que articulos, profesores, manuales y reportes-*
│   ├── asistente-ddl.sql     IA_CONFIG, IA_CONSULTAS, V_IA_USUARIOS (se corre una vez)
│   ├── asistente.sql         PKG_ASISTENTE: el chat con IA (llama a la API de Claude)
│   ├── vehiculo-partes.sql   PKG_VEHICULO_PARTES: repuestos de cada vehículo. Va ANTES que vehiculos.sql
│   ├── vehiculos.sql         PKG_VEHICULOS: la cabecera; el alta lleva sus repuestos
│   ├── backup-ddl.sql        CTELL_BACKUP_*: control del backup (se corre una vez)
│   ├── backup.sql            PKG_BACKUP_CTELL: copia del esquema por correo cada madrugada (interno, sin ORDS)
│   ├── backup-panel.sql      PKG_BACKUP_PANEL: /backup/ para Configuración → Backup (sólo admin). Va después de backup.sql
│   └── [table].sql           Cada tabla nueva va aquí
├── src/
│   ├── routes/               Rutas por archivo (TanStack Router)
│   │   ├── __root.tsx        Layout raíz: <html>, providers, meta
│   │   ├── index.tsx         "/" → login
│   │   ├── _auth.tsx         Layout autenticado (requiere token)
│   │   ├── _auth.home.tsx    "/home" → dashboard
│   │   └── _auth.configuracion.tsx "/configuracion" → preferencias
│   ├── components/
│   │   ├── ctell/            Componentes propios del proyecto
│   │   │   ├── AppLayout.tsx
│   │   │   ├── AccesosRapidos.tsx   Botonera de la home, ordenada por uso
│   │   ├── Asistente.tsx        Botón flotante y chat con IA (lo monta AppLayout)
│   │   ├── Markdown.tsx         Renderer de las respuestas, sin HTML crudo
│   │   │   ├── InputMoneda.tsx      Campo de monto con separador en vivo
│   │   │   ├── UsuariosDialog.tsx
│   │   │   ├── ThemeToggle.tsx
│   │   │   ├── Logo.tsx
│   │   │   └── theme-provider.tsx
│   │   └── ui/               shadcn/ui componentes (no editar manualmente)
│   ├── hooks/
│   │   ├── use-usuario-actual.ts   Hook para auth del usuario logueado
│   │   └── use-cerrar-sesion-al-vencer.ts
│   ├── lib/
│   │   ├── api.ts            Cliente HTTP contra ORDS
│   │   ├── moneda.ts         Formato y parseo es-PY, en un solo lugar
│   │   ├── exportar.ts       Excel y PDF de un listado, con las mismas columnas
│   │   ├── stock.ts          invalidarStock(): las 4 queryKey que muestran existencia
│   │   └── uso-paginas.ts    Conteo de uso por página (localStorage)
│   ├── router.tsx            Configuración del router
│   └── styles.css            Design system: variables de color en oklch
├── docs/
│   └── GUIA-IMPLEMENTACION.md Cómo agregar una tabla nueva de punta a punta
└── public/
    └── CNAME                 www.ctell.online (crítico para el deploy)
```

## Backend: Paquetes PL/SQL en `db/`

**Regla fundamental:** cada tabla tiene su propio archivo `.sql` en `db/`, nombrado como la tabla, con todo su CRUD adentro.

### Convención de archivos

- **`auth.sql` es la excepción:** gestiona autenticación y sesiones con el paquete **`PKG_AUTH`** (toca `USUARIOS` y `TOKENS`), no es una tabla. Debe ejecutarse **primero** — `PKG_USUARIOS` llama a `PKG_AUTH` para hashear contraseñas y revocar sesiones.
- **`PKG_TOKENS`** fue eliminado — era un duplicado innecesario sin implementación. Toda la lógica de tokens está en `PKG_AUTH`.
- Cada archivo se ejecuta **de una sola vez y por separado** en APEX — modificar empresas no obliga a reejecutar usuarios.
- Los archivos son **idiopotentes** (pueden reejecutarse sin error) y **no crean tablas**: el DDL se administra aparte.

### Endpoints publicados

#### Autenticación — `/auth`

| Método | Ruta                     | Auth  | Devuelve                                                   |
| ------ | ------------------------ | ----- | ---------------------------------------------------------- |
| `POST` | `/auth/login`            | —     | `{ token, expira, usuario }`                               |
| `POST` | `/auth/logout`           | token | `{ ok: true }`                                             |
| `GET`  | `/auth/me`               | token | `{ id, usuario, nombreApellido, correo, activo, esAdmin }` |
| `POST` | `/auth/recuperar`        | —     | mensaje neutro (siempre 200) + clave provisoria por mail   |
| `POST` | `/auth/cambiar-password` | token | `{ ok: true }` + revoca **todas** las sesiones             |

**Detalles de seguridad:**

- Token en header: `Authorization: Bearer <token>` (case-insensitive per RFC).
- Token vence a las 8 horas.
- `/auth/login` devuelve **401 con un único mensaje** —"Usuario o contraseña incorrectos"— sin distinguir si el usuario no existe, la clave está mal o la cuenta está inactiva. Esto evita enumerar cuentas válidas.
- Validar token comprueba: vigencia, vencimiento, **y que la cuenta siga activa**. Inactivar un usuario corta acceso al instante.

#### ABM de usuarios — `/usuarios`

Todos requieren token autenticado.

| Método   | Ruta                      | Qué hace                          |
| -------- | ------------------------- | --------------------------------- |
| `GET`    | `/usuarios/`              | Listado paginado                  |
| `POST`   | `/usuarios/`              | Alta → 201                        |
| `GET`    | `/usuarios/:id`           | Detalle                           |
| `PUT`    | `/usuarios/:id`           | Modificación                      |
| `DELETE` | `/usuarios/:id`           | Baja física                       |
| `POST`   | `/usuarios/:id/inactivar` | Baja lógica + revoca sesiones     |
| `POST`   | `/usuarios/:id/activar`   | Alta lógica                       |
| `POST`   | `/usuarios/:id/password`  | Cambio de clave + revoca sesiones |

**Parámetros del listado:**

- `?busqueda=` — filtro por nombre/usuario
- `?activo=A|I` — activos o inactivos
- `?pagina=` — número de página
- `?tamanio=` — cantidad por página (25 por defecto, **200 como techo máximo**)

**Decisiones importantes:**

- **`USUARIO` no se modifica.** Es la identidad de login; para cambiarlo hay que crear uno nuevo.
- **Nadie puede eliminarse ni inactivarse a sí mismo** (400) — evita perder acceso a mitad de la operación.
- **Cambiar contraseña revoca todas las sesiones**, incluida la propia. Es lo esperado si se cambia por sospecha de robo.

### Correo (APEX_MAIL)

El alta de usuarios y `/auth/recuperar` mandan la contraseña por mail vía
`PKG_AUTH.ENVIAR_PASSWORD_INICIAL`.

- **Fijar el workspace antes de `SEND`.** Un handler de ORDS no corre dentro de
  ninguno: llamar a `PKG_AUTH.ESTABLECER_WORKSPACE_MAIL` primero, que usa
  `APEX_UTIL.SET_SECURITY_GROUP_ID` resolviendo el id por nombre. Sin eso,
  `ORA-20987`.
- **Nunca `APEX_SESSION.CREATE_SESSION`:** exige una aplicación APEX y este
  workspace no tiene ninguna (el frontend es React). Un `p_app_id` inventado fue
  la causa de que ningún correo se enviara nunca.
- **Un fallo de correo no deshace la operación:** avisa por `p_enviado`
  (`'A'`/`'I'`), y el alta devuelve `passwordInicial` sólo si el envío falló.
- **Diagnóstico:** `SELECT PKG_AUTH.PROBAR_CORREO('x@y.com') FROM DUAL;` —
  devuelve el error en texto en vez de tragárselo como los envíos de producción.

#### Punto de venta y cobros — `/ventas`, `/ventas-cobros`

| Método   | Ruta                                     | Qué hace                                                                                                   |
| -------- | ---------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| `GET`    | `/ventas/listar`                         | Listado con totales y saldo derivados                                                                      |
| `GET`    | `/ventas/obtener/:id/:idEmpresa`         | Cabecera, detalle, cuotas                                                                                  |
| `POST`   | `/ventas/crear`                          | Venta completa en una transacción. **Descuenta stock**: 409 si no alcanza. `idListaDescuentos` es **opcional** |
| `DELETE` | `/ventas/eliminar/:id/:idEmpresa`        | Borra y **repone el stock**                                                                                |
| `GET`    | `/ventas-cobros/listar/:idVenta/:idEmp`  | Historial de cobros                                                                                        |
| `POST`   | `/ventas-cobros/crear`                   | Cobro, validado contra el saldo                                                                            |
| `DELETE` | `/ventas-cobros/eliminar/:id/:idEmpresa` | Borra y devuelve el saldo                                                                                  |

#### Compras y pagos — `/facturas-compras`, `/compras-pagos`

Misma forma que ventas, en espejo. `/compras-pagos` es idéntico a `/ventas-cobros` con la plata saliendo.

#### Conteo físico — `/inventarios`

| Método   | Ruta                                    | Qué hace                                                     |
| -------- | --------------------------------------- | ------------------------------------------------------------ |
| `GET`    | `/inventarios/listar`                   | Paginado. `observaciones` viene **recortada** a 150 caracteres |
| `GET`    | `/inventarios/obtener/:id/:idEmpresa`   | Una fila con `observaciones` entera                          |
| `POST`   | `/inventarios/crear`                    | Nace `ABIERTO`, firmado con el usuario del token             |
| `PUT`    | `/inventarios/actualizar/:id`           | Sólo mientras está `ABIERTO`                                 |
| `POST`   | `/inventarios/cerrar/:id`               | Aplica el conteo → escribe `EXISTENCIAS`                     |
| `POST`   | `/inventarios/cerrar-varios`            | Body `{ idEmpresa, ids }`, hasta 50. Un `COMMIT` por conteo  |
| `POST`   | `/inventarios/anular/:id`               | Descarta el conteo, no toca el stock                         |
| `DELETE` | `/inventarios/eliminar/:id/:idEmpresa`  | Sólo mientras está `ABIERTO` (409 si no)                     |

- **`/cerrar` no es un campo del `PUT`.** Contar y aplicar son dos actos distintos: el primero se corrige, el segundo mueve el stock y no se deshace. Un PUT que aceptara `estado` dejaría que el formulario de carga cierre el conteo sin que nadie lo decida.
- **`/anular` y `/eliminar` no se pisan:** eliminar es para el borrador cargado por error; anular, para el conteo que se hizo y se decide no aplicar — deja la constancia de que alguien fue al depósito.
- **`ACTUALIZAR` rompe el criterio del resto del proyecto a propósito:** un campo vacío **borra**, no conserva. La cantidad puede volver a quedar sin cargar, y con el `NVL` habitual quien escribió 12 por error se quedaría con ese 12 para siempre — y cerrar lo aplicaría al stock. El cliente manda siempre los tres campos.
- **El listado devuelve dos números de "sistema", y no son intercambiables:** `cantidadSistema` (lo que decía `EXISTENCIAS` **cuando se contó**: el trigger lo sella cada vez que cambia `CANTIDAD_FISICA`, y es contra lo que el cierre ajusta) y `existenciaActual` (en vivo). En un abierto, la resta entre los dos es lo vendido y comprado desde el conteo, y lo que va a quedar es `existenciaActual + diferencia`. **Antes se sellaba en el cierre**, y eso hacía que un cierre tardío borrara las ventas del medio (contar 100, vender 30, cerrar: sellado en 70, el ajuste era +30 y la tabla volvía a 100). Un abierto sin sello —viejo, o con un estante sin contar— se compara contra `existenciaActual` y se sella al cerrar.
- **`/cerrar-varios` y `/cerrar` llaman al mismo privado `CERRAR_UNO`**: no hay dos versiones de la regla. El lote hace un `COMMIT` por conteo, así que uno que falla no frena a los demás y la fila de `EXISTENCIAS` (la que necesita la caja) se suelta enseguida. Devuelve 200 con `cerrados`, los ids `rechazados` y **sólo el primer motivo**: cincuenta mensajes pasan el techo de 4000 bytes del bind.
- **`observaciones` no viaja entera en el listado** (1000 caracteres × 20 filas pasan el techo de 4000 bytes del bind de ORDS). El formulario de edición **tiene que** usar `/obtener`: guardar el resumen escribiría 150 caracteres encima de los 1000.
- **El conteo se carga por ubicación, y es obligatorio.** `crear` y `actualizar` reciben `ubicaciones: [{ idUbicacion, cantidad }]` (tabla `INVENTARIOS_UBICACIONES`, de `db/inventarios-ubicaciones-ddl.sql`, que se corre **antes** que `inventarios.sql`) y ya **no** `cantidadFisica`: esa es la suma de las líneas, la escribe el paquete y `CERRAR` la recalcula antes de aplicar. Sigue siendo **un conteo por artículo y sucursal** —un conteo por estante ajustaría cada uno contra el total del sistema— y **no es stock por ubicación**: `EXISTENCIAS` no cambia, las líneas son evidencia del día del conteo. Una línea sin cantidad es un estante sin contar (no se cierra); el cero va explícito. **Contar en un estante asigna el artículo ahí**; un asignado que dio 0 conserva la asignación y sólo se avisa. La FK de las líneas **no** tiene `ON DELETE CASCADE`: su trigger lee `INVENTARIOS` y con cascada daría `ORA-04091`.

#### Manuales — `/manuales`

| Método   | Ruta                                | Qué hace                                              |
| -------- | ----------------------------------- | ----------------------------------------------------- |
| `GET`    | `/manuales/listar`                  | `?idEmpresa=` **obligatorio**, `&idInstitucion=&grado=&busqueda=` |
| `POST`   | `/manuales/crear`                   | Crea la fila **sin el PDF**                           |
| `PUT`    | `/manuales/actualizar/:id`          | Institución y grado. No toca `FECHA_CARGA`            |
| `DELETE` | `/manuales/eliminar/:id/:idEmpresa` | Baja física — borra el PDF de Cloudinary              |
| `GET`    | `/manuales/archivo/:id`             | Sólo los PDF viejos, guardados como BLOB. **Sin token** |
| `PUT`    | `/manuales/archivo-url/:id`         | Body `{ idEmpresa, archivoUrl, bytes }`: anota el PDF ya subido a Cloudinary |

- **`MANUALES` no tiene `ID_EMPRESA`:** cuelga de `INSTITUCIONES`, que sí la tiene, y el aislamiento se hace **contra el padre** con un JOIN — es el caso de "tabla sin columna de empresa" de la guía. Por eso `idEmpresa` viaja en todas las llamadas sin ser una columna, y en el `listar` es **obligatorio**: sin él la consulta no se acota sola y devolvería los manuales de todas las empresas, un olvido que nadie nota hasta que una institución ve los de otra.
- **La institución de destino también se valida.** Comprobar sólo que la fila editada sea de la empresa deja la puerta de atrás abierta: un PUT podría mover un manual propio a la institución de otra empresa.
- **`GRADO` tiene doce valores y ningún `CHECK`** — sólo un `COMMENT` que los enumera, y un `COMMENT` no es una restricción. Los valida `GRADO_VALIDO` en el paquete, y **la misma lista está en `GRADOS` de `api.ts`**: si se agrega un grado, van los dos. Sin eso, `'1ro'` sin punto entra como un grado distinto que el `UNIQUE (ID_INSTITUCION, GRADO)` deja pasar, y la institución termina con dos manuales de primero.
- **Se ordena por el grado real, no alfabéticamente**, en el SQL y en la pantalla: con un orden de texto `1ME.` cae entre `1ro.` y `2do.`, y la media queda intercalada con la escolar básica.
- **`FECHA_CARGA` y `FECHA_ACTUALIZACION` no son lo mismo:** la primera la mueve el alta y cada PUT del archivo —responde "de cuándo es este manual"—; la segunda, cualquier cambio de la fila. Si el `ACTUALIZAR` moviera la de carga, corregir un grado mal tipeado haría figurar el manual como recién cargado.
- **El alta no lleva el PDF**: se crea la fila y con el id que devuelve se sube el archivo a Cloudinary y se anota su URL. La pantalla encadena las llamadas para que sea una sola operación, y si la subida falla **el alta no se deshace**: la fila queda con su cartel de "Sin PDF", desde donde se reintenta.
- **El PDF vive en Cloudinary, no en la base** (ver "Archivos: Cloudinary, salvo logos y denominaciones"). Sigue siendo público —el manual se abre con un `<a href>` en el visor del navegador, se imprime y el link se comparte—, ahora servido desde el dominio de Cloudinary. **El plan gratuito bloquea la entrega de PDF por defecto** y limita cada archivo a 10 MB: hay que habilitar _Allow delivery of PDF and ZIP files_ en Settings → Security, o el link abre un 401.

#### Reportes de actividades — `/reportes-actividades`, `/reportes-multimedia`

| Método   | Ruta                                          | Qué hace                                                       |
| -------- | --------------------------------------------- | -------------------------------------------------------------- |
| `GET`    | `/reportes-actividades/listar`                | Paginado. `descripcion` viene **recortada a 200 caracteres**    |
| `GET`    | `/reportes-actividades/pendientes`            | Marcaciones del período **sin** reporte                         |
| `GET`    | `/reportes-actividades/vinculos`              | Pares (profesor, institución) con marcaciones, sin repetir      |
| `GET`    | `/reportes-actividades/obtener/:id/:idEmpresa`| La ficha, con la descripción entera                             |
| `POST`   | `/reportes-actividades/crear`                 | Body: `{ idEmpresa, idAsistencia, descripcion }` y nada más    |
| `PUT`    | `/reportes-actividades/actualizar/:id`        | Sólo la descripción                                             |
| `DELETE` | `/reportes-actividades/eliminar/:id/:idEmpresa`| Se lleva las filas de multimedia (no los archivos)             |
| `GET`    | `/reportes-multimedia/listar`                 | Galería de un reporte, paginada                                 |
| `POST`   | `/reportes-multimedia/crear`                  | Guarda la **URL**, no el archivo                                |
| `PUT`    | `/reportes-multimedia/actualizar/:id`         | Sólo el pie de foto                                             |
| `DELETE` | `/reportes-multimedia/eliminar/:id/:idEmpresa`| Borra la fila y, con `PKG_CLOUDINARY`, el archivo               |

- **Un reporte cuelga de una marcación** (`UNIQUE (ID_ASISTENCIA)`), y eso define el módulo entero: el alta manda **sólo `idAsistencia`**, y profesor, institución, fecha y empresa **se derivan** de `ASISTENCIAS_PROFESORES`. Aceptarlos del body obligaría a validar que coincidan, y el día que esa validación se afloje la base guarda un reporte del profesor A sobre la marcación de B. Es el mismo criterio con el que los totales de una venta no se guardan: **si se puede derivar, se deriva**.
- **La fecha no se edita.** Moverla sin mover la de su marcación las desalinea, y la correcta siempre es la de la marcación: si el reporte quedó en el día equivocado, lo que está mal es la marcación. La contracara es que **no se puede reportar un día que no se marcó** — se carga la marcación a mano en `/asistencias` y recién ahí se reporta.
- **`/vinculos` existe porque no hay tabla de relación:** `PROFESORES` no tiene institución y no hay cruce entre ambas — el vínculo lo escribe la marcación. Devuelve los pares distintos del período, y con eso elegir un profesor deja el combo de institución **sólo con las suyas**, en vez de las veinte de la empresa (diecinueve de las cuales devuelven la pantalla vacía). El `DISTINCT` va sobre los dos números en la subconsulta de adentro: sobre la columna CLOB del `JSON_OBJECT` falla con `ORA-00932`.
- **`/pendientes` no se deduce del listado:** saber qué días faltan exigiría traerse las marcaciones y los reportes enteros y restarlos en el navegador. El endpoint devuelve la resta (`NOT EXISTS`) con su `total`, que es el número de "faltan 7" del encabezado.
- **La columna acepta 4000 caracteres y el endpoint 2000.** No es negocio, es el techo del bind de ORDS: una descripción de 4000 no se puede devolver, y guardarla sería cargar un reporte que después no abre nunca. Por lo mismo el listado la recorta a 200 — **el formulario de edición carga de `/obtener`**, o guardaría el resumen encima del texto entero, que es la trampa de `INVENTARIOS.OBSERVACIONES`.
- **Las evidencias guardan la URL, no el binario**, como todos los archivos del proyecto salvo logos y denominaciones (ver "Archivos: Cloudinary, salvo logos y denominaciones"): el navegador sube directo a Cloudinary con un preset _unsigned_ y en Oracle queda la dirección. Un video de 80 MB no pasa por ORDS y las miniaturas salen de transformar la URL. **Borrar la fila borra el archivo, y lo hace Oracle**: firmar el borrado necesita la `api_secret`, que no puede vivir en un frontend estático, así que vive en `CLOUDINARY_CONFIG` y la usa `PKG_CLOUDINARY.BORRAR` (`db/cloudinary.sql`), **después del `COMMIT`** y _best effort_: si Cloudinary falla, el archivo queda huérfano pero la baja no se traba. La app del profesor borra con su propio paquete y **no** borra el archivo.
- **La URL se valida contra `https://`.** Es dato de entrada y termina en un `<a href>` y un `<img src>`: sin esa comprobación, un POST con `javascript:…` deja guardado un enlace que ejecuta script al abrir la galería. No se valida que sea de Cloudinary: ataría el módulo a un proveedor en el peor lugar posible.
- **El pie de foto se limita a 200 aunque la columna acepte 1000**, porque viaja entero en la galería. Recortarlo en el listado —el camino de inventarios— traería su trampa de edición; para un pie no vale la pena.
- **Nada de helpers en `PUBLICAR_ENDPOINTS`.** Envolver `ORDS.DEFINE_PARAMETER` en un procedimiento propio hace que ORDS rechace el **primer** parámetro con `ORA-02290 (REST_PARAMS_SOURCE_TYPE_CK)` sobre un `'HEADER'/'IN'` idéntico al que publican los otros cuarenta módulos; lo único distinto es pasar el valor por variable en vez de literal. El `ORA-02290` aborta la publicación a la mitad y **deja el módulo sin ningún endpoint**. Las llamadas van escritas una por una, como en `db/manuales.sql`.

#### Justificaciones de ausencia — `/justificaciones-ausencia`

| Método | Ruta                                            | Qué hace                                                            |
| ------ | ----------------------------------------------- | ------------------------------------------------------------------- |
| `GET`  | `/justificaciones-ausencia/listar`              | Paginado. `motivo` y `observaciones` **recortados a 200**            |
| `GET`  | `/justificaciones-ausencia/obtener/:id/:idEmp`  | La ficha, con los dos textos enteros                                 |
| `PUT`  | `/justificaciones-ausencia/actualizar/:id`      | Body: `{ idEmpresa, estado, suplenteAsignado, observaciones }`       |

- **La tabla la escriben dos programas, y cada uno escribe su mitad.** La solicitud la crea la **app del profesor** (otro proyecto): profesor, institución, materia, fechas, turno, cursos, motivo, adjunto y `FECHA_ENVIO`. El hub sólo la resuelve: estado, suplente, observaciones y el sello de recepción. Por eso **no hay `/crear` ni `/eliminar`**, y no es un olvido: una justificación es un documento que mandó una persona, y un ABM completo dejaría cargar una ausencia a nombre de quien nunca la pidió, o borrar la única constancia de una que sí. El `ACTUALIZAR` no menciona ni una columna de la app — que la pantalla no las muestre no alcanza, porque al endpoint le pega cualquiera con un token.
- **`ID_EMPRESA` es una columna que no se lee.** Su propio `COMMENT` dice que la app la fija **siempre en 1**. El filtro va contra `PROFESORES` con un JOIN, igual que en asistencias: la cédula es única en todo el sistema, así que la solicitud se lista donde está su profesor. Va en las tres consultas —listado, `COUNT` y `UPDATE`, este último como `EXISTS`—: creerle a esa columna dejaría a toda empresa que no sea la 1 con la bandeja vacía, y a la 1 viendo las de todos.
- **`ESTADO_SOLICITUD` acepta NULL, no tiene `CHECK`, y lo escribe otro programa** — las tres cosas juntas. Se lee con `NVL(…, 'PENDIENTE')` (una solicitud sin estado es una pendiente, no una fila que ningún filtro encuentra) y **normalizado al leer**, no sólo al escribir: si la app guardó `'aprobada'`, el filtro tiene que encontrarla. Los cuatro valores viven en un `COMMENT`, así que los valida `ESTADO_VALIDO` y **la misma lista está en `ESTADOS_JUSTIFICACION` de `api.ts`**: si se agrega uno, van los dos. Un estado desconocido **se muestra pero no se filtra**, como `PROCESADO` en el reporte de inventarios.
- **`RECIBIDO_POR` y `FECHA_RECEPCION` no viajan en el body:** los sella el paquete con el usuario del token la **primera** vez que se gestiona, y después no se pisan (`NVL` contra el valor de la fila). Aceptarlos del cliente convertiría una auditoría en una casilla de texto; reescribirlos en cada guardado haría que corregir una observación seis meses después mueva la fecha de recepción a hoy.
- **Un campo vacío BORRA** en suplente y observaciones —el formulario manda siempre los tres, como en inventarios—, pero el estado vacío es 400: una solicitud sin estado no significa nada.
- **El rango de fechas es un solapamiento**, no una comparación contra el inicio: `INICIO < hasta+1 AND NVL(FIN, INICIO) >= desde`. Con `BETWEEN` sobre el inicio, la licencia del 29 de marzo al 4 de abril no aparece en abril, que es cuando hay que resolverla. `FECHA_AUSENCIA_FIN` en NULL **significa un solo día**, así que ese `NVL` es la definición de la columna, no un parche.
- **El adjunto se ofrece sólo si es `https://`.** Lo escribió otro programa y termina en un `<a href>`: un `javascript:` ahí es un enlace que ejecuta script. `tieneArchivo` va aparte para distinguir "no adjuntó nada" de "adjuntó algo que no se puede abrir" — el caso que hay que ver, no esconder.

#### Fichas de traspaso de clase — `/fichas-traspaso-clase`

Qué tiene que hacer el suplente de un profesor ausente: por dónde entra, con quién se presenta, qué materiales lleva, y grado por grado qué tema toca y a qué hora. **Cabecera y detalle**, como una factura.

| Método   | Ruta                                                        | Qué hace                                                        |
| -------- | ----------------------------------------------------------- | --------------------------------------------------------------- |
| `GET`    | `/fichas-traspaso-clase/listar`                             | Paginado. **No manda los cuatro textos largos**, sólo flags      |
| `GET`    | `/fichas-traspaso-clase/obtener/:id/:idEmpresa`             | La ficha entera con su detalle                                   |
| `GET`    | `/fichas-traspaso-clase/por-justificacion/:idJust/:idEmp`   | La ficha de una ausencia, o `ficha: null` — **200, no 404**      |
| `POST`   | `/fichas-traspaso-clase/crear`                              | Ficha + detalle en una transacción. **409 si la ausencia ya tiene** |
| `PUT`    | `/fichas-traspaso-clase/actualizar/:id`                     | Reemplaza el detalle entero, y sólo si vino                      |
| `DELETE` | `/fichas-traspaso-clase/eliminar/:id/:idEmpresa`            | Baja física — se lleva el detalle                                |

- **`ID_EMPRESA` existe y no se lee.** La tabla tiene la columna, con su FK y su `NOT NULL`, y aun así el filtro va contra `PROFESORES` **encadenando el JOIN un nivel más** que en justificaciones: `FICHAS → JUSTIFICACIONES_AUSENCIA → PROFESORES`. Una ficha no puede usar un criterio de empresa distinto al de su padre, o la bandeja y el listado mostrarían conjuntos distintos de la misma realidad — una ausencia visible cuya ficha no aparece. La columna **se escribe** con la del profesor (es `NOT NULL` y hay que ponerle algo; ponerle el dato bueno cuesta lo mismo), pero el `idEmpresa` del cliente se usa para **autorizar**, nunca como valor a guardar.
- **Una ficha por justificación, garantizada por el paquete y no por la base.** El DDL no trae `UNIQUE (ID_JUSTIFICACION)` y debería: sin esa regla una ausencia termina con tres fichas y nadie sabe cuál rige, que es justo el problema que la ficha viene a resolver. Mientras tanto lo cubre un `COUNT` antes del `INSERT` — con la limitación conocida de que **dos altas simultáneas lo pasan las dos**. El `ALTER TABLE` está escrito al pie del archivo y el paquete ya traduce el `DUP_VAL_ON_INDEX` al mismo 409, así que agregarlo no rompe nada: sólo convierte la regla en garantía.
- **`ID_INSTITUCION` y `FECHA_AUSENCIA` se derivan de la justificación**, no se piden: el alta manda sólo `idJustificacion`. Aceptarlas del body obligaría a validar que coincidan, y el día que esa validación se afloje la ficha dice un colegio y la ausencia otro. **`MATERIA_AREA` sí se pide**, y esa es la diferencia entre un dato que se copia y uno que se aclara: la ficha puede precisarla para el suplente ("Matemática" → "Matemática - Geometría, unidad 4"). Se propone la del padre como valor inicial.
- **Consecuencia asumida: una ausencia de varios días tiene UNA ficha**, fechada el primer día. Si hace falta una por día, el cambio es `UNIQUE (ID_JUSTIFICACION, FECHA_AUSENCIA)` y aceptar la fecha en el alta **validándola dentro del rango** de la ausencia — no aceptarla libre.
- **`/por-justificacion` devuelve 200 con `ficha: null`**, no 404. La pantalla entra por la ausencia y al abrirla todavía no sabe si hay ficha: "esta ausencia no tiene ficha todavía" es el camino normal de una solicitud recién recibida, y un 404 obligaría a pintar una falla donde no la hay. El 404 queda para la justificación que no existe o no es de esta empresa. Devuelve además `materiaSugerida`, que es lo que el formulario propone.
- **Las horas son `VARCHAR2(10)` sin `CHECK`, y por eso se validan y se normalizan.** Texto libre aceptaría `"8hs"` o `"a la mañana"`, dejando la ficha impresa con una columna de horario que no tiene horarios. Se guardan como `HH:MM` **con cero a la izquierda**: sin él, `'8:00'` ordena después de `'13:30'` en cualquier `ORDER BY` de texto y los grados salen desordenados. No se valida el solapamiento entre líneas: dos grados a la misma hora es raro pero puede ser real (dos secciones juntas), y rechazarlo sería decidir por el colegio.
- **El listado no manda los cuatro textos largos**, sólo un flag por cada uno más `cantidadGrados`. Veinte filas con los cuatro llenos son 80.000 caracteres, muy por encima del techo de 4000 bytes del bind de ORDS. La trampa de `INVENTARIOS.OBSERVACIONES` acá está **impedida por estructura**: los textos ni siquiera viajan, así que no hay resumen que guardar por error.
- **Una ficha sin grados se guarda igual.** Se puede cargar el acceso ahora y los horarios después, así que rechazarla sería impedir el uso real. Pero sin grados no le sirve al suplente: la pantalla lo avisa con `cantidadGrados` y hay una consulta de auditoría al pie del archivo.

#### Vehículos y sus repuestos — `/vehiculos`, `/vehiculo-partes`

El catálogo de repuestos por vehículo: `VEHICULOS` es la cabecera y `VEHICULO_PARTES` el detalle (código + descripción).

| Método   | Ruta                                       | Qué hace                                                                    |
| -------- | ------------------------------------------ | --------------------------------------------------------------------------- |
| `GET`    | `/vehiculos/listar`                        | Paginado, con `cantidadPartes`. `?codigo=` (exacto): **los vehículos que llevan ese repuesto**. `?busqueda=`: nombre y códigos con `LIKE` |
| `POST`   | `/vehiculos/crear`                         | Body `{ idEmpresa, nombre, partes: [...] }`, en una transacción. 409 si el nombre se repite; 400 si una línea está mal o repetida |
| `PUT`    | `/vehiculos/actualizar/:id`                | **Sólo la cabecera**: nombre y `nroChasis` (vacío BORRA)                    |
| `DELETE` | `/vehiculos/eliminar/:id/:idEmpresa`       | Se lleva los repuestos, devuelve `partesEliminadas`                         |
| `GET`    | `/vehiculo-partes/listar`                  | Paginado. `?idVehiculo=`: **lo que lleva ese vehículo**; `?codigo=`: en qué vehículos está. Cada fila trae con cuántos `articulos` coincide |
| `POST`   | `/vehiculo-partes/crear`                   | Una línea. **409** si el código ya está en ese vehículo                     |
| `PUT`    | `/vehiculo-partes/actualizar/:id`          | Código y descripción; el vehículo no se cambia. Descripción vacía BORRA     |
| `DELETE` | `/vehiculo-partes/eliminar/:id/:idEmpresa` | Baja física                                                                 |

- **Orden:** `vehiculo-partes.sql` → `vehiculos.sql`. El alta del vehículo llama a `PKG_VEHICULO_PARTES.GUARDAR_LINEAS` (público, interno, sin ORDS ni token), que valida con el mismo `ERROR_DE_LINEA` que el alta de a una; al revés, `PKG_VEHICULOS` compila `INVALID` con `PLS-00201`. Después, reejecutar `asistente.sql` (lleva la regla de empresa de los repuestos).
- **Cabecera y detalle, pero no como una factura.** El alta sí lleva el detalle en el mismo request (3.3 de la guía), pero **`ACTUALIZAR` no reemplaza el detalle entero ni hay `OBTENER` con el detalle anidado**: un vehículo puede tener cientos de repuestos, y reenviarlos todos para corregir uno —o devolverlos en un JSON— pasa el techo de 4000 bytes del bind. El detalle se edita de a una línea y se lista paginado.
- **Los dos sentidos de la relación son filtros, y el de código es EXACTO.** Vehículo → repuestos es `?idVehiculo=`; repuesto → vehículos es `?codigo=`, normalizado igual que al guardar. Va aparte de `busqueda` (`LIKE`): "W-71" no contesta "¿a qué vehículos va el W-712?". En `/vehiculos/listar` es un `EXISTS`, para que un vehículo con el código dos veces salga una.
- **La empresa de un repuesto es la de su vehículo.** `VEHICULO_PARTES.ID_EMPRESA` existe y no se lee: listado, `COUNT` y el `EXISTS` del `DELETE` filtran por `v.ID_EMPRESA` con un JOIN. La columna se escribe con la del vehículo ya validado.
- **El código se guarda normalizado** (`UPPER(TRIM)`), como en `CODIGOS_EQUIVALENTES`: es lo que hace exacto el cruce contra los artículos —por código equivalente **o** por `CODIGO_ARTICULO`— y lo que detecta el repetido. `idArticulo`/`articulo` sólo vienen cuando la coincidencia es **única**: con dos o más, elegir es del vendedor. El cruce corre sobre la página ya recortada, no antes de paginar.
- **Un código por vehículo y un nombre por empresa, garantizados por el paquete** y no por la base: el DDL no trae los `UNIQUE`. El de códigos corre con la fila del vehículo bloqueada (`FOR UPDATE`), así que dos cargas simultáneas no lo pasan; el de nombres es un `COUNT` con la carrera conocida. Los `ALTER`/`CREATE UNIQUE INDEX` están al pie de cada archivo y el `DUP_VAL_ON_INDEX` ya se traduce al mismo 409.

#### Dashboard — `/dashboard/resumen?idEmpresa=&idSucursal=`

Los indicadores de la home en una consulta: montos del mes con su mes anterior, valor de stock, artículos bajo mínimo, últimos movimientos, stock crítico y cuotas de compra por vencer.

De los indicadores de stock, **sólo el valor sigue en cero**: unidades en depósito, artículos bajo mínimo y stock crítico ya salen de `EXISTENCIAS`, acotados a la sucursal activa. El valor necesita un costo que la tabla todavía no guarda.

Un endpoint propio y no sumar en el frontend porque los listados están paginados: sumarlos en el cliente daría el total de la página, no del mes.

**"Últimos movimientos" une ventas, compras e inventarios** con `UNION ALL`, ocho de cada uno. El monto de un inventario es la **diferencia** del conteo y viaja con `enUnidades: 'S'`, porque son unidades y no guaraníes. Se resta contra `CANTIDAD_SISTEMA` (el sello del conteo); sólo un `ABIERTO` **sin sello** va contra `EXISTENCIAS` en vivo, porque restar 0 mostraría lo contado como si fuera la diferencia. Es el mismo criterio que `sistemaDe()` en `_auth.inventarios.tsx`, `_auth.inventarios-reporte.tsx` y `_auth.inventarios-cierre.tsx`: **si cambia uno, cambian todos**.

#### Asistente con IA — `/asistente/preguntar`

`POST` con token. Body `{ pregunta, historial, manual, pantalla, idEmpresa, idSucursal }` → `{ respuesta, usadasHoy, limite }`. Un chat en un botón flotante de `AppLayout`, para todo el que tenga sesión: explica cómo se usa el sistema (con `docs/MANUAL-DE-USO.md`, que manda el sitio) y responde sobre los datos corriendo `SELECT`s de solo lectura. La IA corre **en Oracle**: `PKG_ASISTENTE` llama a la API de Claude con `APEX_WEB_SERVICE`, y la clave vive en `IA_CONFIG`, nunca en el repo ni en el navegador.

- **Orden:** `auth.sql` → `asistente-ddl.sql` (una vez) → `asistente.sql`. Después, a mano: `PKG_ASISTENTE.FIJAR_CLAVE('sk-ant-…')` y `PKG_ASISTENTE.PROBAR`. Sin clave, 503.
- **La estructura de la base es secreta para el usuario.** Ninguna respuesta nombra tablas, columnas, paquetes ni muestra SQL, aunque se lo pidan. Son tres capas: las instrucciones lo prohíben, `OCULTAR_ESTRUCTURA` reemplaza en la respuesta todo identificador del esquema con guión bajo, y los errores que ve el usuario son genéricos. El detalle técnico y el SQL que corrió quedan **sólo** en `IA_CONSULTAS`.
- **Privadas:** `IA_*`, `TOKENS` y `USUARIOS` (hash y sal) no se describen ni se pueden consultar; los usuarios se leen por `V_IA_USUARIOS`. Una tabla nueva con secretos va en `ES_PRIVADA`.
- **La empresa se filtra por instrucción, no por garantía.** `idEmpresa` es obligatorio (400) y viaja al contexto con la sucursal y las reglas de filtrado del proyecto. Si cambia una de esas reglas (como "la empresa de una marcación es la del profesor"), va también en `INSTRUCCIONES`.
- **Rompe dos convenciones a propósito:** lee el body crudo con **`:body_text`** (un CLOB, no el BLOB `:body`), porque `historial` es un array y `manual` pasa los 32K; y responde con **`HTP`** en vez de `:resultado`, porque una respuesta con una tabla pasa los 4000 bytes del parámetro.
- **El manual es `MANUAL-DE-USO.md` desde "Primeros pasos" hasta el anexo**, importado con `?raw` en un chunk aparte. Documentar una pantalla ahí alcanza para que el asistente la conozca con el deploy.
- **Gasto:** 50 preguntas por usuario y por día (`LIMITE_DIARIO`). La clave es la misma de ethos, y el tope de la organización es compartido. La consulta del costo por mes está en el encabezado de `asistente.sql`.

### Archivos: Cloudinary, salvo logos y denominaciones

El esquema tiene **25 MB de cuota compartida** y los BLOB ya la llenaron una vez (`ORA-01536` en todo `INSERT`, de cualquier tabla). Por eso los archivos van a Cloudinary y en Oracle queda la URL:

| Qué | Dónde | Cómo se achica antes de subir |
| --- | ----- | ----------------------------- |
| Foto de artículo | Cloudinary (`articulos/`) | Cuadrada, 800 px, ≤ 300 KB |
| Foto de profesor | Cloudinary (`profesores/`) | Cuadrada, 800 px, ≤ 300 KB |
| Evidencia de reporte | Cloudinary | Fotos JPEG/PNG/WebP: 1600 px, ≤ 500 KB, sin recortar. Videos y PDF, como vienen |
| PDF de manual | Cloudinary (`manuales/`) | No se puede: un PDF no se recomprime en el navegador |
| Logo de empresa | **BLOB**, por ahora | — |
| Foto de denominación | **BLOB**, por ahora | — |

- **Mismo patrón en los tres paquetes** (`articulos`, `profesores`, `manuales`): columna `*_URL` agregada en el paso 0, un `PUT …-url/:id` con body JSON aislado por empresa, y **ningún PUT del binario** — se retiró para que un cliente viejo (una PWA cacheada) no vuelva a llenar la base sin que nadie lo note. Guardar vacía el BLOB viejo; reemplazar, quitar o eliminar borra el archivo de Cloudinary con `PKG_CLOUDINARY.BORRAR`, después del `COMMIT`.
- **El `GET` viejo sigue publicado** sólo para lo cargado antes del cambio, y el listado devuelve `*Url` más `tiene*`: sin URL y con `tiene*`, el frontend pide el BLOB. Cada archivo tiene al pie la consulta de cuánto queda en la base; cuando dé 0, se retira el GET. **Vaciar un BLOB no devuelve cuota**: hace falta el `SHRINK SPACE` que está al pie de cada archivo.

### Backup: `PKG_BACKUP_CTELL`

Todas las madrugadas (`JOB_BACKUP_CTELL`, 03:00 de Paraguay) genera el esquema en scripts SQL comprimidos y los manda por correo: estructura, módulos ORDS, datos y archivos, numerados en el orden de restauración. Cada corrida termina con un correo de **resumen**: si no llegó, no terminó; si dice `CON ERRORES`, la copia no está completa. **La puesta en marcha, cómo comprobar la copia y cómo restaurar están en [GUIA_BACKUP.md](GUIA_BACKUP.md)**, y resumidos en el encabezado de `db/backup.sql`. Una copia sin restaurar no está probada.

- **Orden:** `auth.sql` → `backup-ddl.sql` (y otra vez cuando suma algo, como `CTELL_BACKUP_LOG.DESTINO`) → `backup.sql` → `backup-panel.sql` → `asistente.sql`. `PKG_BACKUP_CTELL` es interno, como `PKG_STOCK`. La casilla se carga con `fijar_destino`: no va en el repo.
- **Configuración → Backup** (`BackupDialog`, sólo administradores) usa `/backup/estado`, `/backup/lanzar` y `/backup/job` de `db/backup-panel.sql`, todos con `VALIDAR_TOKEN_ADMIN`: prende o apaga `JOB_BACKUP_CTELL` y pide una copia ahora. **La casilla que se escribe es sólo de esa copia**: va en `CTELL_BACKUP_LOG.DESTINO`, que los tramos siguientes leen, y no reemplaza la guardada. Se valida estricta (`casilla_valida`) porque `lanzar` la escribe dentro del `job_action`. El panel va en un archivo aparte para que reejecutarlo no reemplace el paquete en uso ni recree el job; y **reejecutar `backup.sql` respeta si el job estaba apagado**.
- **Corre en tramos** porque `CPU_PER_CALL` corta un job entero (`ORA-02393`), y lo que falta queda en `CTELL_BACKUP_TAREA`. Por eso **no es una foto única**: una venta cargada durante la copia puede quedar sin su detalle.
- **Una tabla nueva con secretos va en dos listas:** `c_sin_datos` de `db/backup.sql` y `ES_PRIVADA` de `db/asistente.sql`. El filtro de columnas no la salva si el secreto vive en una columna genérica: en `IA_CONFIG` y `CLOUDINARY_CONFIG` se llama `VALOR`.
- **`CONTRASENA_HASH` y `SALT` no viajan**, pero son `NOT NULL`: el `INSERT` lleva un valor que no coincide con ningún hash. Tras restaurar nadie entra hasta pedir su clave por `/auth/recuperar`, así que la base nueva necesita `APEX_MAIL` funcionando.
- **Los BLOB sí viajan**, como bloques en hexadecimal: logos y denominaciones sólo existen en la base (ver la sección anterior). Hace falta una clave primaria numérica. **Lo que está en Cloudinary no se copia**: queda la URL, no el archivo.
- **No se exporta aplicación APEX ni workspace:** no hay ninguna aplicación, y el export del workspace lleva hashes. ORDS sí, pero que falle es un aviso: lo publicado se reconstruye corriendo `db/`.
- **Los datos van sin saltos de línea dentro de los literales** (`literal()`): SQL*Plus lee por línea y no mira las comillas, así que una descripción con una línea terminada en `;` cortaría el `INSERT` al restaurar.

### Los totales no se guardan: se calculan

`VENTAS_CABECERAS` y `FACTURAS_COMPRAS_CAB` **no tienen** columnas de monto. Total, descuento, gravado, IVA, cobrado/pagado y saldo se derivan sumando el detalle en cada consulta.

Guardarlos además permitiría que la cabecera diga 500.000 mientras sus líneas suman 480.000 — una inconsistencia que nadie detecta hasta que alguien cuadra la caja. Es el mismo criterio de la diferencia de un inventario: **si se puede derivar, se deriva.**

### Los precios incluyen IVA: el impuesto se desglosa, no se suma

Es como se factura en Paraguay. El precio que carga el cajero es el de la etiqueta: 11.000 la unidad, no 10.000 + IVA.

```
MONTO_GRAVADO = ROUND(neto / GRAVADA_DIVISION, 2)   (1,1 al 10%; 1,05 al 5%)
MONTO_IVA     = neto - MONTO_GRAVADO
```

donde `neto = cantidad * precio - descuento`. Con una línea de 110.000 al 10%: gravado 100.000, IVA 10.000, y el cliente paga **110.000**.

- **El IVA sale por resta**, no por su propia división: dos divisiones redondean por separado y su suma no tiene por qué dar el neto. Con una división y una resta, `gravado + iva = neto` siempre, exacto.
- **Nunca `neto * porcentaje / 100`** — eso cobraría impuesto sobre impuesto.
- Toda división va con `NULLIF(..., 0)`: la exenta tiene `IVA_DIVISION = 0`. Ojo que en `GRAVADA_DIVISION` la exenta va en **1**, no en 0 — los dos divisores usan criterios opuestos.
- **La columna virtual `TOTAL` no debe sumar `MONTO_IVA`.** El DDL original lo hacía y no se notaba porque `MONTO_IVA` se guardaba siempre en 0.

### El stock: `EXISTENCIAS` y `PKG_STOCK`

**Una cantidad única por empresa, sucursal y artículo** (`EXISTENCIAS.CANTIDAD_DISPONIBLE`, con su `UNIQUE`). No hay lotes, no hay partidas, no hay costo.

**Todo lo que la mueve pasa por `PKG_STOCK`** (`db/stock.sql`), con dos operaciones: `SALIDA` (resta, exige saldo) y `ENTRADA` (suma, crea la fila si no existe). Es un paquete **interno**: no publica módulo ORDS ni valida token — quien lo llama ya validó el suyo. Rompe la regla de "un archivo por tabla" a propósito, como `auth.sql`.

**Orden de ejecución en APEX:** `stock.sql` → `ventas.sql` → `facturas-compras.sql`. Al revés, los dos últimos compilan `INVALID` con `PLS-00201` y devuelven 500 mudo.

**Quién escribe la tabla, y son dos:**

| Quién | Qué hace |
| ----- | -------- |
| `PKG_STOCK` | Vender resta, comprar suma, borrar cualquiera de las dos revierte |
| `TRG_INVENTARIOS_AU_EXISTENCIAS` | El cierre de un conteo **ajusta por diferencia** contra `CANTIDAD_SISTEMA` |

El conteo no pasa por `PKG_STOCK` a propósito: no es una transacción, es la **corrección** de las transacciones, y no tiene un documento del cual colgar.

**`FOR UPDATE` sobre la fila, siempre.** Sin él, dos cajas vendiendo la última unidad leen 1 las dos, las dos concluyen que alcanza, y la fila queda en −1. El bloqueo se toma **antes de decidir**, no antes de escribir. Es la misma carrera que ya se cubría sobre el talonario para que dos ventas no compartan número.

**No se vende sin existencia: 409.** Si a una línea no le alcanza, la venta **entera** se rechaza — no se vende parcial ni queda negativo. El mensaje nombra el artículo y da los dos números. La contracara hay que saberla: **una existencia mal cargada traba la caja** hasta que se cargue la compra que falta o se haga un conteo.

**`ES_GASTO = 'S'` no mueve stock.** Un flete o una comisión no tienen existencia; restársela dejaría filas en −40 que ensucian el reporte de stock crítico. El filtro está en **quien llama** (ventas y compras), no en `PKG_STOCK`: ponerlo en los dos lados invita a que se desincronicen.

**En compras el movimiento vive en los dos privados**, no en cada procedimiento: `GUARDAR_DETALLE` ingresa (lo llaman `INSERTAR` y `ACTUALIZAR`) y `BORRAR_DETALLE` reversa (lo llaman `ACTUALIZAR` y `ELIMINAR`). Así los tres caminos quedan cubiertos por construcción.

**Volvió la regla de "mercadería vendida", por otro camino.** Antes se detectaba con `CANTIDAD_DISPON < CANTIDAD` del lote; hoy cae sola: el reverso de `BORRAR_DETALLE` es una **salida**, y si esas unidades ya se vendieron el disponible no alcanza y la operación se rechaza con 409. La pantalla **no puede anticiparlo** —necesitaría el stock de cada artículo del detalle, que el listado no trae—, así que sólo avisa del otro motivo (los pagos).

**El ajuste del conteo es por diferencia y eso no es un detalle.** Fijando la cantidad, un cierre tardío borra lo vendido en el medio: se cuenta el lunes y hay 100, el martes se venden 30, el miércoles se cierra el conteo → fijar devuelve la tabla a 100 y las 30 vendidas reaparecen. Con la diferencia `(100 − 100) = 0` queda en 70, que es lo correcto. **Para eso `CANTIDAD_SISTEMA` se sella al contar** (cuando cambia `CANTIDAD_FISICA`), no al cerrar: sellada en el cierre, la diferencia se calculaba contra 70 y daba el mismo resultado que fijar. El límite que queda: "al contar" es "al guardar el conteo" — lo cargado horas después de contar mete en la diferencia lo vendido en esas horas, y sólo el libro de movimientos lo resolvería.

**En el frontend, `invalidarStock(queryClient)`** (`src/lib/stock.ts`) invalida las cuatro claves que muestran stock: `articulos`, `pos-articulos`, `existencias` y `dashboard`. Está centralizado porque **son cuatro y se olvida una**, y el síntoma no es un error: es una pantalla que sigue diciendo 12 disponibles después de vender los 12.

**Lo que falta es el costo y el libro de movimientos.** `EXISTENCIAS` guarda la cantidad, no a cuánto entró, así que el **valor** de stock del dashboard sigue en cero. Y ningún cambio deja asiento: un `CANTIDAD_DISPONIBLE` en 3 que debería ser 5 no se puede explicar. Cuando exista `MOVIMIENTOS_STOCK`, el asiento va **dentro de `MOVER`** —un solo lugar— y no en cada llamador.

**Por qué se abandonaron los lotes.** Se habían implementado sólo para registrar el costo de cada compra — dato que en realidad vive en `FACTURAS_COMPRAS_DET.PRECIO_UNITARIO`, con su proveedor y su fecha; el lote lo copiaba. A cambio cobraban caro: el cajero tenía que elegir de qué partida salía cada línea (40 unidades en cuatro lotes de 10 no permitían vender 12), y **el conteo físico era imposible**: en el estante las unidades son idénticas. La tabla `LOTES` se eliminó; `db/retirar-lotes-inventarios.sql` hace la limpieza que el `DROP` no se lleva y se ejecuta una vez.

**El conteo se carga desde la app:** `db/inventarios.sql` publica `/inventarios/` y `/inventarios` es su pantalla. El paquete **no repite las reglas de los triggers**: las chequea antes para devolver 404/409/400 con el mismo texto, porque un `ORA-20102` sin traducir sale como un 500 mudo. Los códigos y su traducción viven en `ERROR_DE_NEGOCIO`; si se agrega una regla al trigger, su código va también ahí.

### El DDL manda, no los comentarios

Los archivos de `db/` **no crean tablas**, así que describen la estructura de
memoria y pueden quedar desactualizados. Antes de asumir que una columna es
obligatoria, verificalo:

```sql
SELECT COLUMN_NAME, NULLABLE, DATA_TYPE FROM USER_TAB_COLUMNS
 WHERE TABLE_NAME = 'VENTAS_CABECERAS' ORDER BY COLUMN_ID;
```

`VENTAS_CABECERAS.ID_LISTA_DESCUENTOS` siempre aceptó NULL, pero tres capas del
código la trataban como obligatoria y el `COMMENT ON COLUMN` decía "OBLIGATORIO"
contradiciendo a la propia columna. **Un `COMMENT` no es una restricción.**

Ojo también: una columna con `FOREIGN KEY` **acepta NULL** mientras no tenga
`NOT NULL` — la FK sólo valida las filas que traen valor.

### Estado: `'A'` (activo) / `'I'` (inactivo)

Las columnas `ACTIVO` son `VARCHAR2(1)` con valores `'A'` o `'I'`. **Este código viaja en el JSON sin traducción**. No hacía falta traducir a 1/0 (generaba `ORA-01722` en conversiones fallidas) y la presente unificación vale para **todas** las tablas.

- Helper para comparar: `esActivo(x.activo)` en lugar de literales.
- Nota histórica: `TOKENS.ACTIVO` era `NUMBER(1,0)` con 1/0; se unificó a `VARCHAR2(1)` con `'A'`/`'I'`.

### Reejecutar un archivo `db/`

1. **Frená `npm run dev`** antes — la sesión dev mantiene tomadas filas de metadatos que `DELETE_MODULE` necesita. Sin frenarla: `ORA-00060` y el endpoint viejo sigue publicado.
2. El código corregido en el repo **no cambia nada por sí solo** — ORDS solo conoce lo ejecutado en APEX. Revisa siempre el resultado de cada paso.

## Frontend: Rutas y componentes

### Rutas (TanStack Router — `src/routes/`)

- **`__root.tsx`:** Layout raíz con `<html>`, providers globales, meta global.
- **`index.tsx`:** "/" → Login (público).
- **`_auth.tsx`:** Layout protegido (requiere token). Las rutas bajo `_auth` heredan este layout.
- **`_auth.home.tsx`:** "/home" → Dashboard. Los KPIs, movimientos y stock crítico salen de `/dashboard/resumen`; arriba va `<AccesosRapidos />`.
- **`_auth.punto-venta.tsx`:** "/punto-venta" → Caja. Carrito con IVA por línea; al guardar abre el modal de cobro. **Ya no se elige lote**: el techo de cada línea es la existencia del artículo **en esta sucursal**, y sin ella el botón de confirmar no se habilita. Un artículo con `esGasto = "S"` no tiene techo y muestra "Servicio" en vez de "0 disp." — mostrarle stock lo haría parecer agotado.

  > **El techo de la pantalla no es la garantía, es el aviso.** Entre que cargó el listado y el cajero confirma, otra caja pudo llevarse la última unidad: quien decide es el backend, con la fila bloqueada. Dejar pasar un número mayor sería prometer un cobro que falla recién al confirmar, con el cliente enfrente.
- **`_auth.ventas.tsx`:** "/ventas" → Comprobantes emitidos: ver detalle y eliminar. **No** se editan.
- **`_auth.cobros.tsx`:** "/cobros" → Cobros de ventas, historial y baja.
- **`_auth.pagos.tsx`:** "/pagos" → Pagos a proveedores. Espejo de cobros.
- **`_auth.asistencias.tsx`:** "/asistencias" → Reporte de marcaciones de profesores. Dos vistas: **Planilla** (se imprime y se firma) y **Detalle**. Tocar un día abre el modal con sus marcaciones, para editarlas, borrarlas o agregar una. Los combos de año y mes ofrecen **sólo períodos con datos**, que salen de `/asistencias-profesores/periodos`. Exporta a **Excel solamente**: el PDF se retiró.

  > **La empresa de una marcación es la de su profesor**, no la de su columna `ID_EMPRESA`. Las tres consultas del módulo filtran por `p.ID_EMPRESA` con un JOIN a `PROFESORES`: la cédula es única en todo el sistema, así que un profesor pertenece a una sola empresa, y nada en el DDL obliga a que `ASISTENCIAS_PROFESORES.ID_EMPRESA` coincida. Confiar en esa columna hacía aparecer marcaciones de otra empresa en el detalle. De regalo, el `IS NULL` de las filas históricas deja de necesitar una rama aparte.
  >
  > **Una planilla es de UNA persona.** Si en la institución marcaron tres profesores, la vista muestra tres grillas apiladas, no una sola mezclada: ahí un día con dos entradas puede ser alguien que entró y salió dos veces o dos personas distintas, y un papel que se firma no admite esa ambigüedad. El Excel ya salía separado por profesor, así que la pantalla mostraba una cosa y el archivo otra — hubo que avisarlo con un cartel hasta que se corrigió. Hoy **las dos salen de la misma agrupación** (`grillasPorProfesor`), que es lo que garantiza que no vuelvan a divergir.
  >
  > **La hora cátedra y el precio son POR PROFESOR**, en el encabezado de cada planilla: no todos dan cátedras de la misma duración —45 minutos en un colegio, 60 en otro— ni cobran lo mismo, y un campo global hacía que el total de alguno saliera mal sin que nada lo avisara. No se guardan: `PROFESORES` no tiene columna para eso.
  >
  > La grilla lleva columnas **Semana** y **Total** con `rowSpan` (el número alineado abajo, donde cierra la cuenta), y al pie **Actividad extra** —en blanco, se completa a mano— y el **Resumen** con el desglose del IVA. Con varios profesores, un cuadro consolidado al final. **Sumar minutos y convertir al final, nunca al revés:** redondear las horas de cada día y después sumarlas hace que el total de la semana no cierre contra su propia columna.
- **`_auth.reportes-actividades.tsx`:** "/reportes-actividades" → Bitácora de clases: qué se hizo cada día, con sus fotos. **Una línea de tiempo por mes, no una tabla.**

  > **Los pendientes van en el mismo hilo que los reportes.** Una marcación sin reporte aparece como tarjeta punteada en su día, con el botón para escribirlo. En una pestaña aparte el hueco hay que acordarse de ir a mirarlo; acá se ve donde está. El buscador filtra los reportes en el SQL y los pendientes **en memoria**, por profesor e institución: no tienen texto que buscar, y sin eso escribir en el buscador dejaría la línea de tiempo a medias.
  >
  > **El alta no pide profesor, institución ni fecha:** se escribe sobre una marcación y el backend deriva los tres. Al crear se abre la ficha del reporte nuevo, porque el paso siguiente es cargarle las fotos.
  >
  > **La ficha carga con `obtener()`, nunca con la fila del listado** — ahí la descripción viene recortada a 200 y guardar eso pisaría los 2000. El pie de foto se escribe **en el visor, con la foto a la vista**, y no al subir: se cargan cinco de una, y pedir la descripción de cada una antes de guardar convierte un gesto en un formulario.
  >
  > **Cada evidencia se baja con un nombre que la explica:** `2026-09-02-0730-Maria-Duarte-Colegio-San-Jose-01`. Fuera de la app queda una `IMG_0001.jpg` en Descargas, así que el nombre lleva cuándo, quién y dónde, más la posición —cinco fotos de la misma clase comparten todo lo demás—. Lo hace `fl_attachment` en la URL de Cloudinary, **no el atributo `download`**, que el navegador ignora cuando el archivo es de otro origen. **Grado y sección no están en el nombre porque no están en ninguna tabla** (`GRADO` existe sólo en `MANUALES`, `SECCION` en ninguna): el día que `REPORTES_ACTIVIDADES` los guarde, van entre la institución y la posición.
  >
  > **El combo de institución depende del de profesor:** elegido un profesor ofrece sólo donde marcó ese mes (`/vinculos`), con un cartel que lo dice — un colegio ausente sin explicación parece un dato perdido. Si la institución elegida no es suya, vuelve a "Todas": un filtro que ya no figura en su propio combo es invisible y deja la pantalla vacía sin motivo aparente.
  >
  > **La subida necesita `VITE_CLOUDINARY_CLOUD_NAME` y `VITE_CLOUDINARY_UPLOAD_PRESET`** (ver `.env.example`; en el deploy son _variables_ del repo, no secrets). Sin ellas la pantalla no muestra un botón que falla siempre: ofrece pegar la URL a mano. **El `public_id` lo manda la app**, no el preset: con `use_filename` y sin `unique_filename`, dos `IMG_0001.jpg` de dos celulares comparten identificador y Cloudinary devuelve 200 con la URL de la primera sin subir la segunda — la evidencia de una clase mostrando la foto de otra, sin ningún error.

- **`_auth.justificaciones-ausencia.tsx`:** "/justificaciones-ausencia" → Bandeja de las solicitudes que mandaron los profesores. Se reciben y se resuelven; **no se dan de alta ni se borran**.

  > **No hay botón "Nueva", y el vacío lo explica** en vez de dejar la duda: las cargan los profesores desde su app. Arriba, un aviso con cuántas quedan pendientes y un botón que **deja el filtro puesto** — informar sin ofrecer la acción es media ayuda. Ese número sale de **una consulta aparte** (`estado=PENDIENTE`, `tamanio=1`, se lee el `total`): contar las filas en pantalla diría "3 pendientes" cuando hay treinta, porque el listado está paginado y filtrado.
  >
  > **Todos los filtros van al servidor** —estado, profesor, institución, fechas y búsqueda— y por eso están en un panel y no en el embudo de cada columna. Con el listado paginado, filtrar u ordenar en memoria miraría sólo las páginas ya traídas: el resultado dependería de cuántas veces se tocó "Mostrar más". Por lo mismo acá **no hay orden por columna**.
  >
  > **El diálogo carga con `obtener()`, y el formulario ni siquiera puede ver la fila del listado**: vive en un componente aparte que sólo se monta con la ficha traída. En el listado el motivo y las observaciones vienen recortados a 200, y guardar ese resumen escribiría 200 encima de los 1000 — la trampa de `INVENTARIOS.OBSERVACIONES`, pero acá impedida por la estructura y no por acordarse.
  >
  > **Las fechas se formatean sin `new Date`.** `new Date("2026-09-04")` es medianoche **UTC**, y en Asunción eso es el día anterior a las 21:00: una ausencia del 4 se mostraría como del 3. Con hora —`fechaEnvio`— no pasa, porque un ISO sin zona se parsea como local.
  >
  > **Quién recibió la solicitud no es un campo**, es un dato que se muestra: lo sella el backend con el usuario del token. Y el badge de estado **tiene caso por defecto**, porque la columna no tiene `CHECK` y la escribe otro programa.
  >
  > **La ficha de traspaso se abre desde acá** (`FichaTraspasoDialog`), no desde una pantalla propia ni una entrada de menú: existe por y para una ausencia concreta, y se entra por la solicitud que la motivó. El diálogo se abre **encima** del de gestión y no lo reemplaza — al cerrarlo se vuelve a resolver la solicitud, que es lo que se estaba haciendo. Se abre con el id de la **justificación**, no con el de la ficha: al abrirlo todavía no se sabe si existe, y de eso se encarga `/por-justificacion`.
  >
  > **El mismo formulario sirve para el alta y la edición:** la única diferencia es si `datos.ficha` vino, y con eso se elige a qué endpoint pega el submit. Separarlos duplicaría el formulario entero para cambiar una línea.
  >
  > **Los grados van con `useFieldArray` y `type="time"`.** El input nativo garantiza el `HH:MM` que el backend espera y da el selector del sistema; el `zod` lo valida igual por si llega escrito a mano. Un suplente sin asignar **no impide** cargar la ficha —se prepara antes de saber quién va— pero se avisa, porque la ficha es para alguien.
  >
  > **La impresión es HTML en una ventana nueva, no jsPDF.** Es un documento de texto que se firma, no una tabla de datos: el visor del navegador lo resuelve sin sumar dos librerías al bundle por una pantalla. **La ventana se abre en la primera línea del handler**, antes de cualquier trabajo — es la misma regla de bloqueadores que `abrirPdf` en `lib/exportar.ts`. Sólo se ofrece con la ficha ya guardada: imprimir un formulario a medio llenar sacaría un papel que no es el que se va a entregar.

- **`_auth.manuales.tsx`:** "/manuales" → ABM de los manuales en PDF, por institución y grado. La institución y el grado se filtran desde el header de su columna; el PDF se ve y se reemplaza desde la fila.

  > **La tabla no tiene `ID_EMPRESA` ni `ACTIVO`.** Lo primero significa que el recorte por empresa lo hace el backend contra `INSTITUCIONES` (ver arriba), pero la pantalla se escribe igual que cualquier otra por empresa: `empresa.id` en la `queryKey` y en el `enabled`. Lo segundo, que **no hay baja lógica**: no va el toggle de activo, y el diálogo de borrado avisa que se lleva el PDF.
  >
  > **Un manual sin archivo es un estado normal**, no un error: el alta crea la fila y el PDF se sube después. La fila lo muestra con su cartel, y un aviso arriba cuenta cuántos hay — en la fila se ve de a uno, y lo que importa es que no queden olvidados.
  >
  > **El link al PDF sólo se ofrece si `tieneArchivo`:** el endpoint devuelve 404 mientras no se subió, y mandar a alguien a una pestaña con un error es peor que no ofrecerlo. Es un `<a>` a la URL pública y no un `fetch`: el navegador lo abre en su visor, desde donde se imprime.
- **`_auth.marcas.tsx`:** "/marcas" → ABM de marcas de artículos, **por empresa** (`useEmpresa()`, como el resto). Las filas con `ID_EMPRESA` en NULL son anteriores a esa columna y las ve toda empresa ("heredadas"): los filtros van como `(ID_EMPRESA = l_empresa OR ID_EMPRESA IS NULL)`.
- **`_auth.articulos.tsx`:** "/articulos" → ABM del catálogo. **La foto va a Cloudinary** (carpeta `articulos`, recortada cuadrada y achicada a 800 px, ≤ 300 KB; en el celular, **Sacar foto** abre la cámara con `capture`; tocarla, en la ficha o en el listado, la abre en grande) y la base guarda sólo `IMAGEN_URL` vía `PUT /articulos/imagen-url/:id`, que además vacía el BLOB viejo y borra de Cloudinary la anterior (también `DELETE /articulos/imagen-url/:id/:idEmpresa` y eliminar el artículo); el `GET /articulos/imagen/:id` sigue sólo para las imágenes de antes del cambio y el `PUT` del binario se retiró — la cuota de 25 MB del esquema se llenó con BLOB (`ORA-01536`). Categoría y marca se filtran desde el header de su columna; **la ubicación no puede** —un artículo está en varios estantes a la vez, así que no hay columna que la muestre— y va en un `SelectorModal` al lado del buscador. Ese selector ofrece **sólo estantes con artículos** (`conArticulos`) y de la sucursal activa: en un depósito con la grilla entera cargada, la mayoría están vacíos y ofrecerlos es ofrecer búsquedas que ya se sabe que no devuelven nada.
- **`_auth.existencias.tsx`:** "/existencias" → Consulta de existencia de artículos, con exportación a Excel y PDF. Es una CONSULTA: no da de alta ni edita nada.
- **`_auth.inventarios.tsx`:** "/inventarios" → Carga del conteo físico **de la sucursal activa**. Un conteo `ABIERTO` se edita, se anula o se elimina; uno `CERRADO` o `ANULADO` **sólo se mira**.

  > **Acá NO se cierra, a propósito.** Cargar el conteo y aplicarlo son dos actos distintos: el primero se corrige cuantas veces haga falta, el segundo escribe `EXISTENCIAS` y no se deshace. Una acción así no va como un ícono más en la fila de un listado, al lado de editar y borrar, donde se toca de paso. Anular sí está, porque no mueve stock. Se cierra en `/inventarios-cierre`.

  El diálogo de alta ofrece completar la ficha del artículo si le falta **marca o categoría**, y un filtro por estante arriba del selector para contar recorriendo el depósito. **Lo contado se carga por ubicación** (`useFieldArray`): al elegir el artículo se precargan sus estantes de esta sucursal —el del filtro primero— con la cantidad en blanco, y el total es la suma. La ubicación ya no se "asigna" con un botón aparte: la que se cuenta queda asignada al guardar.

  > **`api.articulosUbicaciones.asignar` no mandaba `idEmpresa`** y el backend la exige: asignar una ubicación fallaba con 400 en las tres pantallas que lo usaban. Hoy el tipo la pide.
- **`_auth.inventarios-reporte.tsx`:** "/inventarios-reporte" → Los conteos de la sucursal activa por período, con exportación a Excel y PDF. Es una CONSULTA: no da de alta, no edita, no cierra. Filtros de **fechas** (desde/hasta sobre `FECHA_INVENTARIO`, con atajos), **estado** y **diferencia** (Con / Sin), a la vista en un panel y también en el embudo de su columna.

  > **`PROCESADO` no se ofrece como filtro** —ninguna transición lo produce—, pero sigue en `EstadoInventario` y en la traducción: si quedó una fila vieja con ese valor, el reporte tiene que poder pintarla. Se ve, no se filtra.
  >
  > La diferencia se calcula con `sistemaDe()`, **copiada de `_auth.inventarios.tsx`**: contra `cantidadSistema`, y sólo un `ABIERTO` sin sello contra `existenciaActual`. Está en cuatro lugares —las tres pantallas de inventario y el `UNION ALL` de `PKG_DASHBOARD`— y **si cambia uno, cambian todos**.
- **`_auth.inventarios-cierre.tsx`:** "/inventarios-cierre" → Aplica los conteos `ABIERTO` de la sucursal activa: se tildan y se cierran en lote (`cerrarVarios`, de a tandas de 50, una detrás de otra). Muestra **Contado**, **Sistema al contar**, **Diferencia** y **Queda en** (`existenciaActual + diferencia`, que no es lo contado si hubo ventas desde el conteo).

  > **Es una página aparte para que los permisos la separen**: quien cuenta no tiene por qué ser quien aplica, y los permisos del sistema son por página. Los incompletos (sin ubicación o con un estante sin contar) se ven pero no se tildan, con un aviso que manda a `/inventarios`. Al terminar —también si falló a mitad, porque las tandas anteriores se aplicaron— llama a `invalidarStock` e invalida `["inventarios"]` y `["inventarios-reporte"]`. Su `queryKey` cuelga de `["inventarios"]`, así que editar o anular en la otra pantalla la refresca.
  >
  > Fechas y diferencias se filtran **en memoria**, no en el SQL: la diferencia no es una columna sino una resta que cambia según el estado, y llevarla al backend obligaría a duplicar ese `CASE` en el `COUNT` y en el `SELECT` — desincronizados, el total dice una cosa y las filas otra. Trae el historial completo paginando de a 50, como `/existencias`, para que **lo que sale en el archivo sea exactamente lo que se ve**.
- **`_auth.articulos-ubicaciones-reporte.tsx`:** "/articulos-ubicaciones-reporte" → Los artículos de cada ubicación **de la sucursal activa** y los que no tienen ninguna, en el mismo reporte, con exportación a Excel y PDF. Es una CONSULTA. La situación (**Todos / Con / Sin**) es un parámetro del servidor (`situacion` en `GET /articulos-ubicaciones/reporte`); zona, categoría y marca se filtran en memoria.

  > **No sale de `/articulos-ubicaciones/listar`:** aquél recorre el cruce y nunca ve un artículo sin asignar. `PKG_ARTICULOS_UBICACIONES.REPORTE` recorre el catálogo con `LEFT JOIN` a una vista (cruce + ubicación de la sucursal), así que ubicado en otra sucursal = sin ubicar acá. **"Sin ubicación" es activo y no gasto**; lo ubicado sale siempre, inactivos incluidos. El resumen de arriba no mira `situacion`: son los números de la sucursal entera. La `queryKey` cuelga de `["articulos-ubicaciones"]` para que asignar o quitar lo refresque.
  >
  > En el menú, cargarla como **"Reporte de ubicaciones"**: "Artículos por ubicación" ya resuelve al ícono del ABM del cruce en `menu-iconos.ts`.
- **`_auth.vehiculos.tsx`:** "/vehiculos" → ABM de vehículos. El alta carga las líneas en el mismo formulario (`useState` con `clave`, como facturas; las vacías se descartan y el repetido se avisa comparando en mayúsculas) y al crear se abren sus repuestos. La edición cambia **sólo la cabecera** (nombre y nro. de chasis). `NRO_CHASIS` es opcional, corto (el código del modelo, "NZZ"), se guarda en mayúsculas y **no es único**. Dos filtros: el buscador (nombre, chasis y códigos a medias) y **"Lleva el repuesto"** (código exacto → los vehículos que lo llevan). La llave de cada fila abre los repuestos en un diálogo, y desde ahí el auto de un repuesto cierra el diálogo y filtra la lista por ese código.
- **`_auth.vehiculo-partes.tsx`:** "/vehiculo-partes" → Los repuestos de todos los vehículos, con **los dos sentidos como filtros**: vehículo → sus repuestos (`SelectorVehiculo`, que busca en el servidor porque el listado pagina) y código → los vehículos que lo llevan. Desde la fila se salta de uno al otro (auto / llave), y cada salto limpia el otro filtro.

  > **La página y el diálogo de `/vehiculos` son el mismo componente** (`PartesListado` en `components/ctell/VehiculoPartes.tsx`): mismo endpoint, mismos avisos, sin dos copias que terminen filtrando distinto. Los saltos son callbacks opcionales (`onVerVehiculos`, `onVerRepuestos`): quien monta el listado decide qué hacer, y sin callback no hay botón. Todo filtro va al servidor y no hay orden por columna, como en justificaciones. Cambiar un repuesto invalida `["vehiculo-partes"]`, `["vehiculos"]` y `["vehiculos-selector"]` — `cantidadPartes` vive en los dos últimos.
- **`_auth.sucursales.tsx`:** "/sucursales" → Sucursales **de la empresa activa**. El recorte lo hace el backend (`?idEmpresa=`), con la misma queryKey que `sucursal-provider` para compartir caché. No hay selector de empresa: el alta va a la activa.
- **`_auth.configuracion.tsx`:** "/configuracion" → Preferencias (tema, acento).

> Las páginas nuevas hay que **darlas de alta en administración** con su ruta: `PAGINAS` es data, no hay seed en SQL. El ícono se resuelve por nombre normalizado contra `menu-iconos.ts`.
>
> `PAGINAS` tiene `UNIQUE (ID_MODULO, RUTA, ENTRADA)`: la misma ruta **sí** puede estar en dos módulos —dos entradas al mismo destino para dos perfiles—, lo que no se puede es repetirla en el mismo módulo y sección. El backend normaliza la ruta antes de guardar (minúsculas, barra inicial, sin barra final) porque si no el `UNIQUE` compara strings y no aplica; el choque sale como 409, y el alta lo avisa mientras se completa el formulario.

### Montos: siempre `InputMoneda` y `lib/moneda.ts`

Todo campo de dinero usa `<InputMoneda>`, que **separa los miles mientras se escribe** y preserva la posición del cursor. Para parsear lo que devuelve, `numeroMoneda()`; para mostrar un número, `formatearMoneda()`.

Nunca `Number(texto)` sobre un monto: `Number("34.200")` da **34,2** y guarda un importe mil veces menor sin ningún error a la vista. Fue exactamente el bug que había en compras, inventarios, lotes y cuentas bancarias.

Al precargar un campo desde un número va `formatearMoneda(n)`, no `String(n)`: `String(34200.5)` da `"34200.5"` con punto decimal de JS, que el componente leería como separador de miles.

### Exportar un listado: `lib/exportar.ts`

Un listado que se baja a Excel y a PDF declara sus columnas **una sola vez**
(`ColumnaExport<T>`) y de ahí salen los dos archivos. Declararlas por separado
garantiza que tarde o temprano el Excel tenga una columna que el PDF no.

- **`descargarExcel`** hace un `.xlsx` de verdad, no un CSV renombrado: las
  cantidades entran como número y se pueden sumar en la planilla.
- **`abrirPdf`** abre el PDF en una pestaña nueva. **La pestaña se abre en la
  primera línea, antes de cualquier `await`**: los bloqueadores de ventanas
  emergentes sólo dejan pasar el `window.open` que ocurre dentro del click, así
  que el handler que la llama tampoco puede ser `async`. Si igual la bloquean,
  el archivo se descarga.
- **El guaraní (`₲`) no existe en las fuentes de fábrica de jsPDF** y sale como
  un cuadrito: en un PDF, poné "Gs." en el título de la columna y mandá el
  número pelado.
- **`urlLogo`** pone el logo de la empresa arriba a la derecha del PDF. Se pasa
  sólo si `empresa.tieneLogo` —`urlLogoEmpresa(empresa.id)`— para no pedir una
  imagen que ya se sabe que da 404. jsPDF **no acepta una URL**: el helper la
  baja con `fetch` y la convierte a data URL, y **nunca lanza** — sin logo el
  reporte sale igual, que es mejor que no generarlo porque la imagen falló. El
  nombre de la empresa sigue en los subtítulos: el logo lo acompaña, no lo
  reemplaza (en una fotocopia en blanco y negro un logo puede no decir de quién
  es el reporte). La tabla arranca debajo de **lo más bajo** del encabezado —
  `max(bloque de texto, logo)`— porque con pocos subtítulos el logo es lo más
  alto y la primera fila se le montaba encima.
- Las dos librerías entran con `import()` dinámico y quedan en su propio chunk:
  no las paga quien nunca exporta.

La primera pantalla que lo usa es `/existencias`, que además trae el catálogo
entero paginando en vez de ofrecer "Mostrar más" — en una consulta que se
exporta, **lo que sale en el archivo tiene que ser exactamente lo que se ve**.

**Pide de a 50, no de a 200 aunque el backend lo acepte.** ORDS devuelve el JSON
por un parámetro tipado `STRING`, con techo de 4000 bytes: una página de 200
artículos con descripciones largas lo pasa y la petición muere con un 500 que el
`WHEN OTHERS` no llega a registrar, porque el PL/SQL ya había terminado bien.

### Canal de pago: `IND_BANCO`, no el nombre

`requiereCuentaBancaria(canal)` lee `CANALES_PAGOS.IND_BANCO` (`'S'`/`'N'`) para saber si al cobrar hay que pedir la cuenta receptora. Antes era un `idCanalPago !== "1"` escrito a mano, y después una heurística sobre el nombre; las dos se rompían solas. Un canal sin el indicador cargado se trata como efectivo.

### Temas y colores (`src/styles.css` + `src/components/ctell/color-themes.ts`)

El sistema anclado al azul del logo (`#1362c0` → `oklch(0.506 0.164 256.5)`).

**Preferencias del usuario:**

- **Modo:** claro, oscuro o sistema.
- **Acento:** 10 paletas predefinidas.

Ambas se guardan en `localStorage` y se aplican antes del primer render (script inline en `<head>`) para evitar parpadeo.

**Nota:** Colores semánticos (`--success`, `--warning`, `--destructive`) son fijos a propósito — si cambiaran con el acento, un tema rojo haría que los errores no parecieran errores.

## Cliente HTTP: `src/lib/api.ts`

El cliente HTTP maneja:

- Rutas relativas en desarrollo (`/ords/ctell` → proxy Vite → ORDS).
- Rutas absolutas en producción (`https://oracleapex.com/ords/ctell/` → directo a ORDS, sin proxy).
- Token en `Authorization: Bearer <token>`.
- Gestión de errores y parseo de respuestas.

**El token vive en `sessionStorage` y las pestañas se lo pasan por un `BroadcastChannel`** (`recuperarSesion`, que llama el `beforeLoad` de `_auth`): una pestaña nueva arranca sin token y se lo pide a las abiertas. No se movió a `localStorage` a propósito —sobreviviría a cerrar el navegador, y en una PC compartida el siguiente entraría con la sesión del anterior—: la sesión muere con la última pestaña. Logout, cambio de contraseña y 401 se avisan por el mismo canal y sacan a las demás. **Un 401 sólo cierra la sesión si la petición llevaba el token vigente**: los providers de empresa y sucursal viven en `__root`, fuera del guard, y en una pestaña nueva piden antes de que llegue el token; tratar ese 401 como sesión vencida borraba la empresa de `localStorage` y desconectaba a todas las pestañas.

`BASE_URL` elige entre las dos según `import.meta.env.DEV` — ver `src/lib/api.ts`.

Detalle importante: **Content-Type se envía solo cuando es POST/PUT** y hay body. En GET no se envía (previene headers innecesarios).

## CORS

### Problema

Por defecto ORDS no manda `Access-Control-Allow-Origin`, así que el navegador bloquea llamadas directas a `oracleapex.com` desde otro origen.

### Solución

Cada entorno lo resuelve distinto:

| Entorno       | Cómo evita el bloqueo                                                                                      | Config                                        |
| ------------- | ---------------------------------------------------------------------------------------------------------- | --------------------------------------------- |
| `npm run dev` | Proxy de Vite: la app pide a la ruta relativa `/ords/ctell` (mismo origen, sin CORS) y Vite reenvía a APEX | `server.proxy` en `vite.config.ts`            |
| Producción    | CORS habilitado directo en ORDS: la app pega con URL absoluta a `oracleapex.com`                           | `ORDS.SET_MODULE_ORIGINS_ALLOWED` — ver abajo |

**GitHub Pages** no puede hacer de proxy (sirve archivos estáticos), así que en producción no hay intermediario: la única forma de esquivar CORS ahí es que el propio ORDS lo habilite.

**ORIGINS_ALLOWED es POR MÓDULO, no a nivel de workspace.** La pantalla de APEX se llama "Administración del Workspace → RESTful Services → orígenes permitidos", lo que sugiere un ajuste global — no lo es. Habilitarlo en `auth` no lo propaga a `usuarios` ni a ningún módulo nuevo. Cada `db/<tabla>.sql` tiene que llamar a `ORDS.SET_MODULE_ORIGINS_ALLOWED(p_module_name, p_origins_allowed)` aparte de su `DEFINE_MODULE` (no es un parámetro de esa llamada — pasarlo ahí falla con `PLS-00306`). Sin esto, ORDS rechaza la petición cross-origin _antes_ de llegar al handler, con un "Service Unavailable" genérico — ni el `WHEN OTHERS` con `SQLERRM` lo captura, porque el PL/SQL nunca llega a ejecutarse. Costó varias vueltas diagnosticarlo la primera vez que pasó.

> El proyecto usó antes un Worker de Cloudflare como proxy delante del dominio. Se reemplazó por CORS directo en ORDS porque requería que `ctell.online` estuviera administrado por Cloudflare (nameservers desde Hostinger) — una dependencia externa de más.

## Deploy: GitHub Pages → www.ctell.online

### Automático

Cada push a `main` triggerea el workflow `deploy-pages.yml`, que:

1. Build SPA en `dist/client/`.
2. Publica en GitHub Pages.
3. Dominio: `www.ctell.online` (vía `public/CNAME`).

### Manual

Pestaña **Actions** → _Deploy to GitHub Pages_ → _Run workflow_.

### Configuración inicial (una sola vez)

1. Repo → _Settings_ → _Pages_ → **Source** = GitHub Actions.
2. **Custom domain** = `www.ctell.online`.
3. Esperar certificado HTTPS (hasta 24h), tildar **Enforce HTTPS**.
4. DNS en Hostinger (ver sección siguiente).

### DNS — Hostinger

| Tipo    | Nombre | Valor                      |
| ------- | ------ | -------------------------- |
| `CNAME` | `www`  | `josegalvez1985.github.io` |
| `A`     | `@`    | `185.199.108.153`          |
| `A`     | `@`    | `185.199.109.153`          |
| `A`     | `@`    | `185.199.110.153`          |
| `A`     | `@`    | `185.199.111.153`          |

Los cuatro registros `A` hacen que `ctell.online` sin `www` redirija con `www`. Borra los registros `A` que Hostinger crea solos (apuntarían a su hosting).

### Cómo funciona

Pages sirve **archivos estáticos** → build es SPA (sin SSR). Detalles:

- `spa: { enabled: true }` en `vite.config.ts` → `dist/client/_shell.html` (no servidor nitro).
- Workflow copia shell a `index.html` y `404.html`. El 404 es lo que hace funcionar el ruteo: Pages lo devuelve ante URLs que no sean archivos, el router del cliente resuelve.
- `.nojekyll` previene que Pages ignore archivos que empiezan con `_`.

**SPA + GitHub Pages = sin SSR.** No cuesta nada aquí: backend es ORDS (datos detrás de token), SSR solo aportaba el primer render.

### Probar build en local

```sh
npm run build
npx serve dist/client
```

## Convenciones de código

### Para agregar una tabla nueva

Ver [docs/GUIA-IMPLEMENTACION.md](docs/GUIA-IMPLEMENTACION.md) — explica cómo hacerlo de punta a punta:

1. Paquete PL/SQL + endpoints ORDS (`db/[tabla].sql`).
2. Cliente HTTP (`src/lib/api.ts`).
3. Página y formulario (`src/routes/` + `src/components/`).

### Convenciones generales

- **Estados uniforme:** `'A'`/`'I'` en todas las tablas (no 1/0).
- **Comparar estado:** usar `esActivo(x.activo)` en lugar de literales.
- **Montos:** `<InputMoneda>` para cargar, `numeroMoneda()` para parsear, `formatearMoneda()` para mostrar. Nunca `Number()` sobre un monto.
- **Totales:** derivarlos del detalle, no guardarlos en la cabecera.
- **Toda baja que movió stock o plata tiene que revertirlo**, o rechazarse con 409 si no puede.
- **El JSON del body NO se lee con `:body`.** `:body` es el payload crudo como
  **BLOB** —sirve para subir archivos, nada más—. Para un JSON, ORDS crea un
  bind por cada clave de primer nivel (`:idEmpresa`, `:fecha`), que se vinculan
  solos sin `DEFINE_PARAMETER`. Un `JSON_VALUE(p_body, ...)` sobre él devuelve
  NULL en todos los campos: el paquete compila VALID, el `GET` y el `DELETE`
  andan (toman todo de la ruta) y sólo el `POST`/`PUT` responde 400 "son
  obligatorios" con el body bien puesto. Del lado del cliente, mandar **todas**
  las claves con `""` cuando están vacías: una clave omitida deja el bind sin
  definir en vez de en NULL. Patrón correcto: `db/categorias.sql`.
- **Los hijos de `ui/form` van dentro de un `<FormItem>`.** `FormLabel`,
  `FormControl`, `FormDescription` y `FormMessage` llaman a `useFormField()`,
  que **lanza** sin su contexto y tira abajo la página entera ("This page didn't
  load"). Una nota del formulario que no pertenece a ningún campo va como
  `<p className="text-[0.8rem] text-muted-foreground">`.
- **Los helpers privados del _body_ de un paquete no se pueden llamar desde SQL** (`PLS-00231`): calcular en una variable PL/SQL y usar la variable en el `INSERT`/`UPDATE`. Este error se cometió dos veces — si vas a llamar un helper dentro de una sentencia SQL, mirá primero dónde está declarado.
- **`RETURNING CLOB` no va en una asignación PL/SQL suelta** (`PLS-00684`): usar `SELECT ... INTO x FROM DUAL`.
- **Un `UNIQUE` sobre texto necesita el texto normalizado**, o no aplica: para Oracle `/Ventas` y `/ventas` son distintos. Normalizar en una función privada antes de guardar, y traducir el `DUP_VAL_ON_INDEX` a un 409 que diga qué hacer.

Las tres están explicadas con ejemplos en [GUIA-IMPLEMENTACION.md](docs/GUIA-IMPLEMENTACION.md#37-trampas-de-plsql-que-se-repiten).

- **Hash de contraseñas:** `STANDARD_HASH` SHA-256 hoy (débil frente a fuerza bruta). Si conseguís `GRANT EXECUTE ON SYS.DBMS_CRYPTO`, migra a PBKDF2 (versión lista en comentario dentro de `HASH_PASSWORD`). Migrar invalida hashes existentes.

## Comandos

| Comando            | Qué hace                                   |
| ------------------ | ------------------------------------------ |
| `npm run dev`      | Servidor dev con HMR (proxy CORS incluido) |
| `npm run build`    | Build de producción en `dist/client/`      |
| `npm run preview`  | Sirve build ya generado                    |
| `npm run lint`     | ESLint + Prettier + `verificar-*`          |
| `npm run format`   | Aplica formato a todo                      |
| `npx tsc --noEmit` | Type checking                              |

## Puntos clave para recordar

1. **`auth.sql` primero:** `PKG_USUARIOS` depende de `PKG_AUTH`.
2. **No hacen falta secrets:** workflow GitHub Actions usa `GITHUB_TOKEN` provisto.
3. **`public/CNAME` es crítico:** cada deploy reemplaza el sitio, si falta el archivo Pages pierde el dominio.
4. **SPA en Pages:** no hay servidor, todo se resuelve en el cliente.
5. **CORS por entorno:** proxy de Vite en dev, CORS directo en ORDS en producción (sin proxy ni Worker).
6. **Estado uniforme:** `'A'`/`'I'` en todas las tablas, sin traducción.
7. **Reejecutar `db/`:** frena dev primero (evita `ORA-00060`).
8. **Los totales se derivan**, no se guardan en la cabecera.
9. **El precio incluye IVA:** se desglosa, nunca se suma.
10. **Todo el stock pasa por `PKG_STOCK`**, con `FOR UPDATE` sobre la fila. Vender resta y **no se vende sin existencia** (409); comprar suma; borrar cualquiera de las dos revierte. `db/stock.sql` se ejecuta **antes** que ventas y compras. Y sigue vigente: una venta con cobros o una compra con pagos no se borran (409).
11. **Mirá la salida al ejecutar en APEX.** Cada archivo termina con un bloque que consulta `USER_OBJECTS`/`USER_ERRORS`. Un paquete `INVALID` da un 500 mudo: el `WHEN OTHERS` no captura errores de compilación.
12. **El techo de 4000 bytes pega en tres lugares** (agregado anidado, CLOB final, bind de ORDS). Si desanidaste y paginaste y sigue el 500, bajá el tamaño de página — no busques más en el SQL.
13. **Filtrar por empresa incluye las subconsultas**, no sólo el `WHERE` principal. Y **`idEmpresa` se exige con un 400 — nunca vale "todas"**: un `WHERE l_empresa IS NULL OR ID_EMPRESA = l_empresa` convierte un olvido del cliente en una fuga silenciosa, porque la pantalla no muestra un error sino filas de más. Una tabla **sin** `ID_EMPRESA` (cruces como `ARTICULOS_UBICACIONES`, detalles como `DETALLE_MONEDAS`) **no lleva la columna**: se filtra con un JOIN contra el padre que sí la tiene. Y a una `ID_EMPRESA` **copiada** tampoco se le cree: la empresa de una marcación es la del profesor (`UNIQUE (NUMERO_CI)` global ⇒ un profesor, una empresa), y nada en el DDL obliga a que la columna coincida — se filtra por `p.ID_EMPRESA`. `npm run lint` chequea las dos formas del error — el filtro opcional en `db/` y la `queryKey` sin empresa en el frontend.
14. **`:body` es un BLOB, no el JSON.** Los campos llegan como binds sueltos por
    nombre. Si el `DELETE` anda y el `UPDATE` no, es esto.
15. **`npm run lint` corre `verificar-convenciones`**, que atrapa cuatro trampas:
    el `:body` con `JSON_VALUE`, `ui/form` sin contexto, el filtro por empresa
    escrito como opcional en `db/` y la `queryKey` sin empresa en el frontend.
    Las dos últimas son la misma fuga vista de los dos lados. Correlo antes de
    ejecutar nada en APEX.

## Agentes, skills y consumo

La sesión principal es el **coordinador** y resuelve directo casi todo. Los
agentes están en `.claude/agents/` y las skills en `.claude/skills/`; si una
regla cambia, se sincroniza con la skill `registrar-decision`.

### Política de optimización de consumo

- Priorizar la ejecución directa para tareas simples.
- Delegar únicamente tareas que requieran especialización, contexto
  independiente o trabajo paralelo.
- Evitar agentes duplicados: nunca dos agentes investigando lo mismo.
- Utilizar modelos económicos para tareas rutinarias.
- Reservar modelos avanzados (Opus) para decisiones complejas y auditorías
  importantes.
- No cargar skills innecesarias.
- Solicitar resúmenes concisos de los subagentes: hallazgos y archivo:línea, no
  copias de los archivos analizados.
- No repetir análisis ya realizados.

### Equipo y modelo

| Agente               | Modelo | Cuándo                                                   |
| -------------------- | ------ | -------------------------------------------------------- |
| `Plan` (integrado)   | Opus   | Arquitectura de un cambio grande, antes de implementar   |
| `security-engineer`  | Opus   | Auditoría de login, empresa, asistente, Cloudinary       |
| `code-reviewer`      | Sonnet | Revisión independiente de un cambio grande               |
| `backend-developer`  | Sonnet | `db/*.sql` nuevo o con lógica no trivial                 |
| `frontend-developer` | Sonnet | Pantalla nueva o cambio amplio en `src/`                 |
| `database-architect` | Sonnet | Tabla, columna, constraint o índice nuevo                |
| `api-specialist`     | Sonnet | Contrato que cambia y ya usa el front publicado          |
| `ux-ui-designer`     | Sonnet | Pantalla que no encaja en un patrón existente            |
| `devops-engineer`    | Sonnet | Workflows, build, dominio, CORS                          |
| `qa-engineer`        | Haiku  | Correr validaciones y armar el plan de prueba manual     |
| `technical-writer`   | Haiku  | Documentar lo ya implementado y verificado               |

Skills del repo: `analisis-requisitos`, `modulo-nuevo`, `backend-ords`,
`frontend-sitio`, `validar-cambios`, `diagnosticar-error`, `documentar-cambios`,
`registrar-decision`, `seguridad-app`, `deploy-web`.
