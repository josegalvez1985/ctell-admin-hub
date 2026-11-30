# Ctell Admin Hub

Sistema administrativo web y PWA para CTELL: compras, ventas, stock, tesorería
y recursos humanos, con login de usuarios.

## Stack

| Capa        | Tecnología                               |
| ----------- | ---------------------------------------- |
| Framework   | TanStack Start (React 19 + SSR disabled) |
| Ruteo       | TanStack Router (rutas por archivo)      |
| Datos       | TanStack Query                           |
| Estilos     | Tailwind CSS v4 + shadcn/ui              |
| Formularios | react-hook-form + zod                    |
| Build       | Vite 8 (SPA estática)                    |
| Hosting     | GitHub Pages                             |
| **Backend** | **Oracle APEX + ORDS (PL/SQL)**          |

El backend es independiente del frontend: son paquetes PL/SQL publicados como
REST por ORDS, en `https://oracleapex.com/ords/ctell/`. El frontend sólo los
consume por HTTP — no hay server functions ni acceso directo a la base.

## Desarrollo

Requiere Node.js 22 o superior.

```sh
npm install
npm run dev
```

Vite imprime la URL local al arrancar (normalmente `http://localhost:5173`).

### Variables de entorno

Ninguna es obligatoria: la app arranca sin `.env`. Las únicas que existen hoy son
las de Cloudinary, para subir las evidencias de `/reportes-actividades` y las
fotos de `/articulos` (éstas van siempre a la carpeta `articulos`; sin las
variables, el botón de subir foto no aparece). Se
copian de [.env.example](.env.example) a `.env.local` (que `.gitignore` excluye
por `*.local`):

| Variable                        | Para qué                                     |
| ------------------------------- | -------------------------------------------- |
| `VITE_CLOUDINARY_CLOUD_NAME`    | La cuenta a la que sube el navegador         |
| `VITE_CLOUDINARY_UPLOAD_PRESET` | Un preset con **Signing Mode = Unsigned**    |
| `VITE_CLOUDINARY_CARPETA`       | Opcional; por defecto `reportes-actividades` |

**No son secretos.** Terminan en el bundle, igual que la URL de ORDS: un preset
unsigned está pensado para eso. Lo que no puede salir nunca de Cloudinary es la
`api_secret` — por eso la app no puede borrar archivos ni firmar subidas. Los
límites de tamaño y formato se configuran en el preset, que es el único lugar
donde se hacen cumplir.

Sin ellas la pantalla de reportes funciona igual, pero en vez del selector de
archivos ofrece pegar una URL `https://` a mano. En el deploy van como
**Variables** del repo (no secrets): ver [Workflows](#workflows).

### Comandos

| Comando            | Qué hace                              |
| ------------------ | ------------------------------------- |
| `npm run dev`      | Servidor de desarrollo con HMR        |
| `npm run build`    | Build de producción en `dist/client/` |
| `npm run preview`  | Sirve el build ya generado            |
| `npm run lint`     | ESLint + Prettier + los verificadores |
| `npm run format`   | Aplica formato a todo el proyecto     |
| `npx tsc --noEmit` | Verificación de tipos                 |

`npm run lint` corre además dos chequeos propios, que también se pueden llamar
sueltos:

| Comando                          | Qué evita                                                                  |
| -------------------------------- | -------------------------------------------------------------------------- |
| `npm run verificar-iconos`       | Dos entradas del menú con el mismo ícono                                   |
| `npm run verificar-convenciones` | Cuatro trampas que ya costaron horas y no se ven leyendo el código (abajo) |

Los cuatro casos del segundo se cobraron su tiempo, y ninguno se ve al leer el
código:

1. **`:body` leído con `JSON_VALUE`** → responde 400 con el body perfectamente
   puesto.
2. **Hijos de `ui/form` sin `<FormItem>`** → tira abajo la página entera.
3. **El filtro por empresa escrito como opcional en `db/`** → devuelve las filas
   de todas las empresas cuando el parámetro no llega. No falla: mezcla.
4. **La empresa ausente de la `queryKey`** → al cambiar de empresa se sirve la
   caché de la anterior. Mismo síntoma, sin ninguna petición mal hecha.

Ver [`scripts/verificar-convenciones.mjs`](scripts/verificar-convenciones.mjs).

## Estructura

```
db/                      Backend: un archivo SQL por tabla
│                        (el orden de la lista es el ORDEN DE EJECUCIÓN)
├── auth.sql             PKG_AUTH + módulo ORDS /auth/  (ejecutar PRIMERO)
├── usuarios.sql         ABM de usuarios          ─┐
├── modulos.sql          Módulos del menú          │ Sólo administradores
├── paginas.sql          Páginas del menú          │ (ES_ADMIN = 'S')
├── usuario-paginas.sql  Permisos por empresa     ─┘
├── paises.sql           ─┐
├── departamentos.sql     │ Jerarquía geográfica (catálogos globales)
├── ciudades.sql         ─┘
├── personas.sql         Padrón de físicas y jurídicas (catálogo GLOBAL)
├── iva.sql              Tasas de IVA (catálogo global)
├── condiciones-pago.sql Contado, plazos y cuotas (catálogo global)
├── empresas.sql         Empresas + logo (BLOB) + listado público del login
├── sucursales.sql       Sucursales de cada empresa
├── bancos.sql           Entidades bancarias (catálogo GLOBAL)
├── cuentas-bancarias.sql Cuentas bancarias, POR EMPRESA, con banco y moneda
├── talonarios.sql        Numeración fiscal POR EMPRESA Y SUCURSAL
├── ventas.sql            Punto de venta: cabecera, detalle y cuotas
├── ventas-cobros.sql     Cobros de ventas y cuenta bancaria destino
├── monedas.sql          ─┐
├── detalle-monedas.sql   │ Denominaciones de cada moneda + foto (BLOB)
├── unidades-medida.sql   │ Definiciones POR EMPRESA
├── categorias.sql       ─┘
├── ubicaciones.sql      Zona/estante/nivel del depósito, POR EMPRESA Y SUCURSAL
├── existencias.sql      Stock por artículo y sucursal. SÓLO LECTURA: nadie la
│                        escribe hasta que exista PKG_STOCK
├── articulos.sql        Artículos + imagen (BLOB). Búsqueda por nombre, código
│                        OEM, descripción, MARCA y códigos EQUIVALENTES
│                        cantidadStock sale de EXISTENCIAS
├── articulos-ubicaciones.sql  Cruce: en qué ubicaciones está cada artículo
├── retirar-lotes-inventarios.sql  Limpieza tras el DROP de LOTES. Se corre UNA
│                        vez y se borra: módulos ORDS, paquetes, triggers, menú
├── facturas-compras.sql Cabecera + detalle. La primera TRANSACCIÓN del proyecto
│                        Ya NO crea lotes: comprar no mueve stock (por ahora)
├── facturas-compras-pagos.sql  Pagos a proveedores. Espejo de ventas-cobros
├── manuales.sql         Manuales en PDF (BLOB) por institución y grado. NO tiene
│                        ID_EMPRESA: se aísla contra INSTITUCIONES con un JOIN
├── reportes-actividades.sql  Qué se hizo en cada clase. Cuelga de una MARCACIÓN
│                        (UNIQUE sobre ID_ASISTENCIA): profesor, institución y
│                        fecha se DERIVAN de ella, no se mandan
├── reportes-multimedia.sql   Fotos y videos del reporte. Guarda la URL de
│                        Cloudinary, NO el binario; borrar la fila borra el
│                        archivo (con PKG_CLOUDINARY)
├── cloudinary-ddl.sql   CLOUDINARY_CONFIG: la cuenta y la api_secret (una vez)
├── cloudinary.sql       PKG_CLOUDINARY: borra archivos de Cloudinary (interno,
│                        sin ORDS). Lo llaman artículos y reportes
├── justificaciones-ausencia.sql  Ausencias que justifican los profesores. La
│                        tabla la escriben DOS programas: la app del profesor la
│                        crea, el hub sólo la resuelve (estado, suplente,
│                        observaciones). Sin /crear ni /eliminar, y el filtro por
│                        empresa va contra PROFESORES: su ID_EMPRESA está fija
│                        en 1
├── vehiculo-partes.sql  Repuestos de cada vehículo (código + descripción), y en
│                        qué vehículos va un código. Va ANTES que vehiculos.sql
├── vehiculos.sql        La cabecera: el alta lleva sus repuestos en una
│                        transacción; la edición, nombre y chasis
└── dashboard.sql        PKG_DASHBOARD: los indicadores de la home, en 1 consulta

(La lista no está completa: el módulo educativo —instituciones.sql,
profesores.sql, asistencias-profesores.sql, notificaciones.sql— y varios
catálogos más viven en db/ sin figurar acá. Para saber qué existe, `ls db/`.)

src/
├── routes/              Rutas (el archivo define la URL)
│   ├── __root.tsx       Layout raíz: <html>, providers, meta global
│   ├── index.tsx        "/" → login (elegir empresa + credenciales)
│   ├── _auth.tsx        Layout protegido (requiere token)
│   ├── _auth.home.tsx           "/home"          → panel general
│   ├── _auth.punto-venta.tsx    "/punto-venta"   → caja: carrito y cobro
│   ├── _auth.ventas.tsx         "/ventas"        → comprobantes: ver y eliminar
│   ├── _auth.cobros.tsx         "/cobros"        → cobros de ventas
│   ├── _auth.pagos.tsx          "/pagos"         → pagos a proveedores
│   ├── _auth.existencias.tsx    "/existencias"   → consulta de stock + Excel/PDF
│   ├── _auth.inventarios.tsx    "/inventarios"   → carga del conteo físico
│   ├── _auth.inventarios-reporte.tsx  "/inventarios-reporte" → conteos por
│   │                                    período y diferencia + Excel/PDF
│   ├── _auth.asistencias.tsx    "/asistencias"   → planilla por profesor + Excel
│   ├── _auth.manuales.tsx       "/manuales"      → manuales en PDF por
│   │                                    institución y grado
│   ├── _auth.reportes-actividades.tsx  "/reportes-actividades" → bitácora de
│   │                                    clases: línea de tiempo por mes, con
│   │                                    las marcaciones sin reporte en el
│   │                                    mismo hilo y galería de evidencias
│   ├── _auth.justificaciones-ausencia.tsx  "/justificaciones-ausencia" →
│   │                                    bandeja de ausencias justificadas: se
│   │                                    reciben y se resuelven, no se cargan
│   ├── _auth.configuracion.tsx  "/configuracion" → preferencias
│   ├── _auth.ayuda.tsx          "/ayuda"         → manual de uso: módulo ›
│   │                                    sección › pantalla. FIJA en el menú de
│   │                                    todos, no se da de alta en PAGINAS
│   └── _auth.<tabla>.tsx        una por cada ABM
├── components/
│   ├── ctell/           Componentes propios del proyecto
│   │   ├── empresa-provider.tsx  Empresa activa de la sesión
│   │   ├── AccesosRapidos.tsx    Botonera de la home, ordenada por uso
│   │   ├── InputMoneda.tsx       Campo de monto: separa miles al escribir
│   │   ├── LogoEmpresa.tsx       Logo con iniciales de respaldo
│   │   ├── ImagenArticulo.tsx    Imagen con ícono de respaldo
│   │   ├── TableHeadFiltrable.tsx / TableHeadOrdenable.tsx
│   │   ├── SelectorModal.tsx     Toda lista de valores, con alta al vuelo
│   │   └── menu-iconos.ts        Íconos del menú, por nombre
│   └── ui/              shadcn/ui (no editar a mano)
├── hooks/
│   ├── use-usuario-actual.ts        Auth del usuario logueado
│   ├── use-menu-usuario.ts          Menú según permisos + empresa activa
│   ├── use-tabla-listado.ts         Búsqueda y orden de los listados
│   └── use-cerrar-sesion-al-vencer.ts
├── lib/
│   ├── api.ts           Cliente HTTP contra ORDS
│   ├── moneda.ts        Formato y parseo es-PY: el ÚNICO lugar donde se hace
│   └── uso-paginas.ts   Cuántas veces se abrió cada página (localStorage)
└── styles.css           Design system (variables de color en oklch)
```

## Backend

> **Regla: cada tabla tiene su propio archivo en `db/`, nombrado como la tabla,
> con todo su CRUD adentro.** Y cada uno de esos archivos termina en una página
> `src/routes/_auth.<tabla>.tsx` con su entrada de menú — incluidas las tablas de
> detalle y las de cruce, que no se resuelven como diálogo dentro de otra
> pantalla.

Cada archivo define `PKG_<TABLA>` con sus 4 procedimientos —`LISTAR`,
`INSERTAR`, `ACTUALIZAR`, `ELIMINAR`— y publica su módulo ORDS. Los endpoints
siguen siempre la misma forma:

| Método   | Ruta                                 |
| -------- | ------------------------------------ |
| `GET`    | `/<tabla>/listar`                    |
| `POST`   | `/<tabla>/crear`                     |
| `PUT`    | `/<tabla>/actualizar/:id`            |
| `DELETE` | `/<tabla>/eliminar/:id/:idEmpresa`\* |

\* En las tablas por empresa el borrado lleva **también el `idEmpresa`** — ver
[Aislamiento por empresa](#aislamiento-por-empresa). En los catálogos globales
(países, departamentos, ciudades, módulos, páginas, personas, IVA, condiciones de
pago) sigue siendo `/eliminar/:id`.

> **El `PUT` también lo exige, en el body.** No es un dato más a guardar: acota
> **a cuál fila** se aplica el cambio, igual que en el `DELETE`. Sin él la
> respuesta es `400 {"error":"idEmpresa es obligatorio"}`.
>
> Es fácil de olvidar porque no es un campo del formulario y el alta funciona
> igual —ahí el `idEmpresa` ya se manda—, así que el 400 aparece sólo al
> modificar. Pasó en siete pantallas a la vez: se copió el mismo formulario y se
> arrastró el mismo olvido. Los tipos de `api.ts` ahora lo declaran
> **obligatorio** en cada `actualizar`, para que el compilador lo atrape en vez
> de descubrirlo en producción.

**Los listados de tablas que crecen sin techo van paginados** (`?pagina=`,
`?tamanio=`, con búsqueda y filtros en SQL). No es una optimización: devolver el
catálogo entero en un solo JSON hace fallar al endpoint con 500 a partir de
cierta cantidad de filas — le pasó a `/articulos/listar` al cargar el catálogo
real. Ver el detalle en
[GUIA-IMPLEMENTACION.md](docs/GUIA-IMPLEMENTACION.md). Los catálogos acotados
(monedas, unidades, países) no lo necesitan.

`auth.sql` es la única excepción a la regla: no corresponde a una tabla sino a
una responsabilidad —verificar credenciales y manejar sesiones— que cruza
`USUARIOS` y `TOKENS`. El ABM de usuarios va aparte, en `usuarios.sql`.

#### Los que se salen del patrón

Cuatro módulos publican endpoints que no son los cuatro de arriba, y en todos los
casos porque la tabla no se comporta como una ficha:

| Endpoint                                       | Por qué existe                                                                                                                                       |
| ---------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| `GET /facturas-compras/obtener/:id/:idEmpresa` | La factura **con su detalle**. El listado no lo trae: cien facturas con todas sus líneas serían un CLOB enorme para dibujar una tabla de encabezados |
| `GET /inventarios/obtener/:id/:idEmpresa`      | El conteo con su `observaciones` **entera**: el listado la recorta a 150 caracteres por el techo del bind de ORDS                                    |
| `POST /inventarios/cerrar/:id`                 | `ABIERTO → CERRADO`, y ahí el trigger escribe `EXISTENCIAS`. Dispara una acción con efectos, no reemplaza un recurso — por eso `POST` y no `PUT`     |
| `POST /inventarios/anular/:id`                 | `ABIERTO → ANULADO`. Descarta el conteo sin tocar el stock                                                                                           |
| `GET /empresas/publicas`                       | El único endpoint **sin token**: alimenta el selector de empresa del login, donde todavía no hay sesión                                              |
| `GET /<tabla>/<imagen>/:id`                    | Los BLOB, también públicos: los consume un `<img>`, que no manda el header `Authorization`                                                           |

`INVENTARIOS` **sí tiene `/eliminar`**, pero sólo mientras el conteo está
`ABIERTO`: es para el borrador cargado por error. El que ya se contó y se decide
no aplicar se **anula**, que deja constancia de que alguien fue al depósito. Ver
[Máquina de estados](#máquina-de-estados-inventarios).

### Filas heredadas: una columna de empresa agregada tarde

`MARCAS.ID_EMPRESA` se agregó **después** de que la tabla estuviera en uso, así
que el catálogo tiene dos clases de fila:

| Fila          | `ID_EMPRESA` | Quién la ve      |
| ------------- | ------------ | ---------------- |
| De la empresa | Cargado      | Sólo esa empresa |
| **Heredada**  | `NULL`       | **Todas**        |

Por eso cada filtro va como `(ID_EMPRESA = l_empresa OR ID_EMPRESA IS NULL)`.
Con un filtro estricto, las heredadas desaparecen del combo de artículos **sin
ningún error visible**, y los artículos que ya las usan quedan apuntando a una
marca que nadie puede volver a elegir. Es el mismo criterio que
`db/asistencias-profesores.sql` aplica a sus filas previas a la columna.

**Ojo con el `COMMENT` del DDL**: dice "OBLIGATORIO", pero la columna no tiene
`NOT NULL`, y una FK acepta NULL mientras no lo tenga. Un `COMMENT` no es una
restricción — ver [El DDL manda](docs/GUIA-IMPLEMENTACION.md#351-el-ddl-manda-no-los-comentarios).

`ARTICULOS.ID_MARCA` pasa entonces a validarse como las demás FK: el backend
rechaza con 400 una marca de otra empresa. El bloque de verificación de
[db/marcas.sql](db/marcas.sql) trae el `UPDATE` para asignar las heredadas y
terminar la migración.

### Tablas por empresa

`SUCURSALES`, `CUENTAS_BANCARIAS`, `MONEDAS`, `UNIDADES_MEDIDA`, `CATEGORIAS`, `ARTICULOS`,
`UBICACIONES`, `LOTES`, `INVENTARIOS` y `FACTURAS_COMPRAS_CAB` **cuelgan de
`EMPRESAS`**: cada empresa tiene su propio juego. El `idEmpresa` no sale de un
combobox del formulario sino de la **empresa activa de la sesión**, que se elige
al iniciar sesión (ver [Empresa activa](#empresa-activa)).

Consecuencia en el listado: **no hacen JOIN contra `EMPRESAS`**. Como ya vienen
filtradas por una sola empresa, su nombre sería la misma constante repetida en
cada fila, y el frontend ya lo tiene.

`CUENTAS_BANCARIAS` se filtra por la empresa activa. `ID_BANCO` es obligatorio;
`ID_MONEDA` es opcional y, si se informa, debe pertenecer a la misma empresa.
Su `PUT` y su `DELETE` reciben `idEmpresa` y lo usan para aislar la operación.

`BANCOS` es un catálogo global referenciado por las cuentas. Sus endpoints no
reciben `idEmpresa`.

### Punto de venta

`/punto-venta` usa una vista operativa de una sola pantalla: catálogo buscable a
la izquierda y carrito sticky a la derecha. El precio se carga manualmente por
línea. La lista de descuentos seleccionada aplica su porcentaje en el servidor.

`VENTAS_CABECERAS` y `VENTAS_DETALLES` se guardan en una sola transacción. Al
confirmar, el backend **no toca ninguna existencia**: el descuento por lote se
retiró con `VENTAS_DETALLES.ID_LOTE` (ver "El stock, en migración").
`VENTAS_CUOTAS` se genera usando vencimientos acumulados: una condición de 30
días y 3 cuotas produce días 30, 60 y 90.

El POS exige un talonario activo de la sucursal. `PKG_VENTAS` lo bloquea, toma
de allí el tipo de comprobante, timbrado, establecimiento, punto de expedición
y número actual, y avanza `TALONARIOS.NRO_ACTUAL` en la misma transacción. El
frontend no genera ni envía un número fiscal manual.

`VENTAS_COBROS` se registra después de la venta y puede apuntar a una cuota,
canal, moneda y cuenta bancaria. `ventas-cobros.sql` agrega idempotentemente
`ID_CUENTA_BANCARIA`, que no estaba en el DDL original.

Endpoints agregados:

- `GET/POST /bancos/listar` y `/bancos/crear`, más `PUT/DELETE` sobre
  `/bancos/actualizar/:id` y `/bancos/eliminar/:id`.
- `GET /cuentas-bancarias/listar?idEmpresa=...`, `POST
/cuentas-bancarias/crear`, `PUT /cuentas-bancarias/actualizar/:id` y
  `DELETE /cuentas-bancarias/eliminar/:id/:idEmpresa`.

### Aislamiento por empresa

> **Regla: ninguna operación puede tocar una fila de otra empresa. Filtrar el
> listado no alcanza — eso es la pantalla, no el endpoint.**

Cada `ACTUALIZAR` y cada `ELIMINAR` de una tabla por empresa **exige
`idEmpresa`** y lo lleva en el `WHERE`, no sólo en los campos a modificar:

```sql
UPDATE MONEDAS
   SET NOMBRE_MONEDA = NVL(TRIM(p_nombre_moneda), NOMBRE_MONEDA), …
 WHERE ID_MONEDA  = l_id
   AND ID_EMPRESA = l_id_empresa;   -- ← esto es el aislamiento
```

Sin ese `AND`, un `PUT /articulos/actualizar/57` modificaba el artículo 57
**aunque fuera de otra empresa**. No pasa usando la interfaz —la pantalla sólo
muestra los de tu empresa— pero sí llamando al endpoint directamente. El guard
del cliente evita el acceso accidental; sólo el del backend evita el
deliberado.

**Y el filtro va también en las subconsultas que calculan un derivado.** Es el
olvido más silencioso de todos: no da error, da **un número mal**.

```sql
-- ❌ Suma las existencias de TODAS las empresas
'cantidadStock' VALUE NVL((SELECT SUM(x.CANTIDAD)
                             FROM EXISTENCIAS x
                            WHERE x.ID_ARTICULO = a.ID_ARTICULO), 0),

-- ✅ Acotado a la empresa del artículo
                            WHERE x.ID_ARTICULO = a.ID_ARTICULO
                              AND x.ID_EMPRESA  = a.ID_EMPRESA), 0),
```

Pasó de verdad, contra `LOTES`: un artículo cargado en dos empresas mostraba —y
**exportaba a Excel**— la suma de las dos. Se correlaciona contra `a.ID_EMPRESA`
y no contra la variable del parámetro, para que el filtro siga aplicando cuando
el listado se pide sin `idEmpresa`. El ejemplo está escrito contra
`EXISTENCIAS`, que es de donde va a salir el stock: hoy ese campo devuelve 0
porque `LOTES` se eliminó, y la trampa hay que recordarla para cuando vuelva.

**El `LISTAR` exige `idEmpresa`: sin él, 400 — nunca "todas".** Esta forma es la
que costó un bug real:

```sql
-- ❌ "Si no la mandan, devuelvo las de todas". No falla: MEZCLA.
WHERE l_id_empresa IS NULL OR ID_EMPRESA = l_id_empresa

-- ✅ Sin empresa no hay respuesta.
IF l_id_empresa IS NULL THEN
  p_status_code := 400; p_resultado := '{"error":"idEmpresa es obligatorio"}'; RETURN;
END IF;
```

El default de "todas" convierte **un olvido del cliente en una fuga silenciosa**:
la pantalla no muestra un error, muestra filas de más, y hay que conocer los
datos para notarlo. `/articulos-ubicaciones` mostró durante semanas el cruce de
todas las empresas por esto — la tabla es un cruce, no tiene `ID_EMPRESA`
propia, y nadie la acotaba contra el padre.

**Una tabla sin `ID_EMPRESA` no lleva la columna: se filtra contra el padre.**
Los cruces (`ARTICULOS_UBICACIONES`) y los detalles (`DETALLE_MONEDAS`) reciben
`idEmpresa` igual y hacen `JOIN` contra la tabla que sí la tiene — y el `COUNT`
lleva el mismo `JOIN`, o el total cuenta filas que la lista no muestra.

**Y a una `ID_EMPRESA` copiada tampoco se le cree.** `ASISTENCIAS_PROFESORES`
tiene la columna, pero la empresa de una marcación es la del profesor que marcó
—`PROFESORES` tiene `UNIQUE (NUMERO_CI)` global, así que pertenece a una sola
empresa— y nada en el DDL obliga a que las dos coincidan. Una marcación grabada
con la empresa equivocada aparecía en el reporte de esa empresa con el nombre de
un profesor ajeno. El filtro es `JOIN PROFESORES … WHERE p.ID_EMPRESA = …`, y
como efecto lateral el `IS NULL` de las filas históricas deja de ser un caso
especial. La consulta que lista las filas descoordinadas está al final de
[db/asistencias-profesores.sql](db/asistencias-profesores.sql).

**`npm run lint` verifica las dos formas del error:** el filtro opcional en
`db/` y la `queryKey` sin empresa en el frontend (esta última da el mismo
síntoma sin ninguna petición mal hecha — se sirve la caché de la empresa
anterior). Ver [Convenciones](#convenciones).

No se toca el DDL para esto: si el backend no tiene `ID_EMPRESA`, **no se le
agrega**.

Tres detalles que hacen que el control no tenga puerta trasera:

- **`ID_EMPRESA` NO es modificable.** Salió del `SET` de todos los `UPDATE`:
  poder cambiarla permitiría **mover una fila a otra empresa**, que es
  exactamente lo que el `WHERE` impide. En `SUCURSALES` era lo más grave —
  arrastraría con ella sus ubicaciones y lotes.
- **La respuesta es 404, no 403.** Decir "existe pero no es tuya" confirma que
  el id existe, que es justamente lo que no debería poder averiguarse.
- **Las FK de destino también se validan.** Reasignar una denominación a una
  moneda ajena, o un lote a un artículo de otra empresa, es la misma fuga por
  otro camino.

Las tablas **sin** columna `ID_EMPRESA` heredan la empresa de su padre y se
validan con un `JOIN` antes de escribir:

| Tabla                   | Se valida contra         |
| ----------------------- | ------------------------ |
| `DETALLE_MONEDAS`       | su `MONEDA`              |
| `ARTICULOS_UBICACIONES` | su `ARTICULO`            |
| `USUARIO_PAGINAS`       | la empresa está en la PK |

> Los catálogos globales —`PAISES`, `DEPARTAMENTOS`, `CIUDADES`, `MODULOS`,
> `PAGINAS`, `USUARIOS`, `PERSONAS`, `IVA`, `CONDICIONES_PAGO`— **no** llevan
> este control: no cuelgan de ninguna empresa. `EMPRESAS` tampoco, porque ahí
> `ID_EMPRESA` es la PK.
>
> Ojo con los tres últimos, que son los más recientes: un proveedor, una tasa de
> IVA o una condición de pago **se comparten entre todas las empresas**. La misma
> persona puede ser cliente de una y proveedor de otra sin cargarse dos veces, y
> por eso sus endpoints no reciben `idEmpresa` ni acotan por ella.

`UBICACIONES` va un paso más: cuelga de la empresa **y** de la sucursal, y los dos
ids salen de los providers globales (ver
[Sucursal activa](#sucursal-activa)).

> **Dos FK no garantizan coherencia entre sí.** `UBICACIONES` tiene una FK a
> `EMPRESAS` y otra a `SUCURSALES`, y cada una valida sólo contra su tabla: la
> base acepta una fila con la empresa A y una sucursal de la empresa B, y el
> UNIQUE tampoco lo detecta. `PKG_UBICACIONES` lo verifica a mano antes de
> escribir y devuelve 400 — con una vuelta extra en el `ACTUALIZAR`, donde hay que
> resolver **cómo va a quedar la fila** (un `PUT` que cambia sólo la sucursal
> también puede romperla). El `.sql` cierra con una consulta de auditoría que debe
> devolver cero filas.

### Tablas de cruce: `ARTICULOS_UBICACIONES`

Un artículo puede estar en varias ubicaciones y una ubicación tener varios
artículos. La tabla que los une **no tiene datos propios** (tuvo una
`CANTIDAD_UBICADA` que se quitó del DDL), y eso cambia la forma del ABM:

- **No hay `actualizar`, sólo `crear` y `eliminar`.** Cambiar cualquiera de los
  dos ids es en la práctica otra asignación, así que reasignar es quitar y volver
  a asignar. Un `PUT` que cambiara ambos ids sería indistinguible de un
  `DELETE` + `POST`, con el riesgo extra de pisar una fila existente.
- **El listado SÍ hace `JOIN`**, al revés que las tablas por empresa: cada fila
  cruza un artículo distinto con una ubicación distinta, así que sus nombres no
  son una constante repetida. Sin el JOIN el frontend tendría que traerse las dos
  tablas enteras para mostrar una lista legible.
- **El `:id` del `DELETE` es el de la asignación**, no el del artículo ni el de la
  ubicación.

> **La coherencia de empresa tampoco está en el DDL, y acá cruza dos tablas.**
> `ARTICULOS` cuelga de `EMPRESAS` y `UBICACIONES` también, pero las FK de la
> tabla de cruce apuntan a sus propias tablas sin mirar la empresa: se puede
> asignar un artículo de la empresa A a una ubicación de la B. `ASIGNAR` compara
> las dos empresas y devuelve 400. El `.sql` cierra con la consulta de auditoría
> correspondiente.

En el frontend va como diálogo sobre el ABM de artículos (botón de ubicación en
cada fila), no como página propia: siempre se mira "dónde está **este**
artículo". El selector ofrece sólo las ubicaciones **no** asignadas todavía —
ofrecer una ya asignada daría 409 — y **no** se filtra por la sucursal activa, porque
un artículo puede estar en depósitos de varias sucursales.

#### La pregunta inversa: "¿qué hay en este estante?"

El mismo cruce se lee al revés desde dos lugares, y los dos usan
`?idUbicacion=` de `/articulos/listar`:

- **`/articulos`**, como filtro al lado del buscador. No puede ir en el header de
  una columna como categoría y marca: un artículo está en varios estantes a la
  vez, así que **no hay columna que lo muestre**.
- **El diálogo de conteo físico**, arriba del campo Artículo. Ahí acota la lista
  de valores en vez de una tabla, y es como se cuenta de verdad: alguien se para
  delante de un estante y cuenta lo que hay ahí, uno por uno. Sin eso hay que
  teclear cada nombre de memoria sobre el catálogo entero.

**El filtro va con `EXISTS`, no con `JOIN`.** Un artículo asignado a tres
ubicaciones aparecería tres veces en el listado y el total del paginador diría
cualquier cosa. Es la misma razón por la que el `COUNT` y la consulta repiten el
predicado idéntico.

**Y los dos ofrecen sólo estantes que tienen algo** (`?conArticulos=S` en
`/ubicaciones/listar`): en un depósito con la grilla entera cargada la mayoría
está vacía, y ofrecerlas es ofrecer búsquedas que ya se sabe que no devuelven
nada. El ABM de `/ubicaciones` **no** lo usa — ahí las vacías son justamente las
que se pueden editar o borrar sin romper nada. Ese mismo listado devuelve
`cantidadArticulos` por fila, que es lo que deja mostrar "A · Estante 3 — 12
artículos" al elegir.

#### El reporte: por ubicación, y lo que no tiene ninguna

`GET /articulos-ubicaciones/reporte?idEmpresa=&idSucursal=&situacion=CON|SIN`
alimenta `/articulos-ubicaciones-reporte`. **No es el `listar` con otro nombre:**
aquél recorre el cruce, así que un artículo sin asignar no aparece nunca. Éste
recorre el **catálogo** con un `LEFT JOIN` al cruce, y el que no tiene ubicación
sale con la ubicación en `null`.

- **`idSucursal` es obligatorio.** "Sin ubicación" es siempre en un depósito: un
  artículo ubicado en la casa central está sin ubicar en el local. El cruce y la
  ubicación se juntan en una vista **antes** del `LEFT JOIN`, para que un
  artículo ubicado sólo en otra sucursal quede como lo que es acá.
- **"Sin ubicación" es activo y no gasto.** Un flete no va en un estante, y un
  artículo dado de baja no se va a ubicar. Los que **sí** tienen ubicación salen
  siempre: un inactivo ocupando un estante es lo que hay que ver.
- **El resumen no mira `situacion`.** `asignaciones`, `ubicacionesOcupadas`,
  `articulosUbicados` y `sinUbicacion` son de la sucursal entera, y `total` es la
  suma de las mitades que se pidieron, contadas sobre la misma consulta base que
  el listado.
- **Una fila por asignación**, paginado con 50 de techo. La pantalla trae todo,
  como `/existencias`, para que el archivo sea lo que se ve. Su `queryKey` cuelga
  de `["articulos-ubicaciones"]`, así que asignar o quitar desde el ABM lo
  refresca sin que nadie se acuerde de él.

### Imágenes (BLOB)

`EMPRESAS.LOGO` y `DETALLE_MONEDAS.FOTO` son BLOB y **no viajan en el JSON** —
un binario no entra en un `JSON_OBJECT`. Cada uno tiene dos endpoints propios.
La foto de un artículo **ya no**: va a Cloudinary (ver más abajo), y de su BLOB
queda sólo el `GET`, para las imágenes cargadas antes del cambio:

| Método | Ruta                        | Auth  | Qué hace                   |
| ------ | --------------------------- | ----- | -------------------------- |
| `GET`  | `/empresas/logo/:id`        | —     | Devuelve la imagen cruda   |
| `PUT`  | `/empresas/logo/:id`        | token | Guarda el binario del body |
| `GET`  | `/articulos/imagen/:id`     | —     | Sólo las imágenes viejas   |
| `PUT`  | `/articulos/imagen-url/:id` | token | Guarda la URL (Cloudinary) |
| `GET`  | `/detalle-monedas/foto/:id` | —     | Devuelve la imagen cruda   |
| `PUT`  | `/detalle-monedas/foto/:id` | token | Guarda el binario del body |

Los `GET` son **públicos** porque los consume un `<img>`, y el navegador no
manda el header `Authorization` al descargar una imagen. Los `PUT` sí piden
token: escribir nunca es público.

El listado devuelve `tieneLogo` / `tieneImagen` (booleano) en vez del binario,
así el frontend sabe si pedir la imagen o dibujar el respaldo —las iniciales de
la empresa, un ícono en el artículo— sin traerse todos los BLOB.

> **El `GET` de imagen NO se publica como los demás endpoints.** Lo natural
> sería un procedimiento con un `OUT BLOB` como parámetro `RESPONSE`, y **no
> funciona**: `DEFINE_PARAMETER` valida `p_param_type` contra
> `REST_PARAMS_PARAM_TYPE_CK`, y ni `'BLOB'` ni `'RESOURCE'` pasan esa
> restricción. El `ORA-02290` aborta la publicación a la mitad y deja el módulo
> **sin ningún endpoint**, no solo sin el que falló.
>
> La forma que sí funciona es `ORDS.source_type_media`: una consulta que
> devuelve dos columnas —content-type y BLOB— sin declarar parámetros de
> salida. De yapa, el 404 sale gratis: si la consulta no devuelve filas, ORDS
> responde 404 solo.

El content-type se guarda junto al binario en `LOGO_MIME` / `IMAGEN_MIME` /
`FOTO_MIME`. Esas columnas son la **única excepción** a la regla de no tocar el
DDL: los archivos las agregan en un paso 0 idempotente, que consulta
`USER_TAB_COLUMNS` antes del `ALTER`.

`MANUALES.ARCHIVO_PDF` sigue el mismo patrón con un PDF en vez de una imagen.

#### La excepción: `REPORTES_MULTIMEDIA` y `ARTICULOS` guardan la URL, no el archivo

**La foto de un artículo también va a Cloudinary** (carpeta `articulos`, recortada cuadrada), por la
cuota: el esquema tiene 25 MB compartidos con otro proyecto y los BLOB lo
llenaron — todo `INSERT` fallaba con `ORA-01536`. El navegador la achica a
800 px, la sube y guarda la URL en `ARTICULOS.IMAGEN_URL` con
`PUT /articulos/imagen-url/:id` (`{ idEmpresa, imagenUrl }`). Ese `PUT` **vacía
el BLOB viejo** del artículo, así que migrar es volver a subir cada foto desde
la ficha. El listado devuelve `imagenUrl` y `tieneImagen` (true con cualquiera de
las dos); sin URL y con `tieneImagen`, `<ImagenArticulo>` cae al `GET` viejo. El
`PUT` del binario **se retiró**: mientras existiera, un cliente viejo podía
volver a llenar la base. Vaciar BLOB no devuelve cuota por sí solo: el `SHRINK`
está al pie de `db/articulos.sql`.

Las fotos y videos de un reporte de actividades **no van a la base**: el
navegador los sube directo a Cloudinary y la fila guarda `URL_ARCHIVO`. Un video
de 80 MB no atraviesa ORDS y las miniaturas salen de transformar la dirección.

Lo que hay que tener presente:

- **Borrar la fila borra el archivo**, pero lo hace **Oracle**, no el navegador:
  firmar el borrado exige la `api_secret`, que no puede vivir en un frontend
  estático. `PKG_CLOUDINARY` (`db/cloudinary.sql`) la lee de
  `CLOUDINARY_CONFIG` —cargada a mano con `FIJAR_CREDENCIALES`, nunca en el
  repo— y llama a `/destroy` con `APEX_WEB_SERVICE`. Va **después del
  `COMMIT`** y es _best effort_: si Cloudinary falla, la fila igual se borró y
  el archivo queda huérfano (lo que pasaba siempre); al revés quedaría una fila
  apuntando a una foto inexistente. Sólo toca URLs de la propia cuenta. Lo usan
  borrar una evidencia, borrar un reporte, y reemplazar, quitar o eliminar la
  foto de un artículo. **La app del profesor no**: su propio
  `ELIMINAR_MULTIMEDIA` sigue dejando el archivo.
- **La URL se valida contra `https://`.** Es dato de entrada y termina en un
  `<a href>` y un `<img src>`: sin esa comprobación, un POST con `javascript:…`
  deja guardado un enlace que ejecuta script al abrir la galería.
- **El `public_id` lo manda la app**, no el preset: con `use_filename` y sin
  `unique_filename`, dos `IMG_0001.jpg` distintos comparten identificador y
  Cloudinary devuelve la URL del primero sin subir el segundo.

### Transacciones: cabecera y detalle

`FACTURAS_COMPRAS_CAB` + `FACTURAS_COMPRA_DET` es la **primera transacción** del
proyecto, y se comporta distinto de todas las tablas anteriores. Hasta acá cada
fila era una ficha independiente; una factura es una cabecera con sus líneas, y
las dos partes sólo tienen sentido juntas. Eso obliga a tres decisiones:

- **El detalle viaja como array JSON en el mismo request.** Guardar la cabecera y
  después las líneas de a una permitiría que la red se corte en el medio y quede
  una factura sin detalle —que no es una factura—. Con el array, `INSERTAR` hace
  todo en una transacción: o entra completa o no entra nada. Se parsea con
  `JSON_TABLE`.
- **`ACTUALIZAR` reemplaza el detalle entero**: borra las líneas y las reinserta.
  Comparar línea por línea sería mucho más código para el mismo resultado en
  facturas de cinco o diez líneas. Consecuencia: los `ID_DETALLE` cambian en cada
  edición.
- **`ELIMINAR` borra las dos tablas, detalle primero.** El DDL no declara
  `ON DELETE CASCADE`, así que al revés da `ORA-02292`.

`SUBTOTAL` es una **columna virtual** (`GENERATED ALWAYS AS`): la calcula Oracle
y mencionarla en un `INSERT` da `ORA-54013`. Está bien que sea así — no hay forma
de que quede desincronizada de sus factores.

Los totales **no se guardan**: se suman del detalle en cada consulta. Es el mismo
criterio que el vencimiento de una factura (`FECHA_FACTURA + DIAS_PAGO`) y que la
diferencia de un inventario. Si se puede derivar, se deriva.

#### Cuando el detalle no tiene techo: `VEHICULOS` + `VEHICULO_PARTES`

Un vehículo puede llevar cientos de repuestos, y con ese volumen dos piezas del
patrón de facturas dejan de servir —por el techo de 4000 bytes del bind de ORDS—:
**`ACTUALIZAR` no reemplaza el detalle** (cambia sólo la cabecera: nombre y chasis; las líneas se
editan de a una en `/vehiculo-partes`) y **no hay `OBTENER` con el detalle
anidado** (se lista paginado con `?idVehiculo=`). Lo que sí se conserva es el
alta en una transacción: la cabecera llega con sus líneas.

La relación se consulta en los dos sentidos: **vehículo → repuestos** con
`/vehiculo-partes/listar?idVehiculo=`, y **repuesto → vehículos** con `?codigo=`
(exacto, contra el código normalizado) en ese mismo listado o en
`/vehiculos/listar`, que devuelve cada vehículo una vez aunque lleve el código
dos. Cada repuesto trae con cuántos artículos coincide su código —por código
equivalente o por el del fabricante—, que es lo que contesta "de lo que lleva
este auto, qué tenemos".

`VEHICULO_PARTES.ID_EMPRESA` existe y no se lee: la empresa de un repuesto es la
de su vehículo, como la de una marcación es la de su profesor.

> El stock de un artículo **era** el otro ejemplo de esta regla (`SUM` sobre sus
> lotes) y deja de serlo: pasa a ser una columna real con su libro de
> movimientos al lado. Es la excepción que confirma el criterio — se derivaba
> mientras la partida era la unidad de stock, y ya no lo es.

### IVA: los precios lo incluyen, así que se divide

Es como se factura en Paraguay, y es la razón de que la tabla `IVA` tenga **dos
divisores** además del porcentaje:

| Columna            | Ejemplo (10%) | Para qué                      |
| ------------------ | ------------- | ----------------------------- |
| `PORCENTAJE`       | 10            | La tasa nominal, para mostrar |
| `IVA_DIVISION`     | 11            | Saca el impuesto contenido    |
| `GRAVADA_DIVISION` | 1,1           | Saca la base imponible        |

El método actual es **gravado por división, IVA por resta**:

```sql
GRAVADO = ROUND(SUBTOTAL / GRAVADA_DIVISION, 2)
IVA     = SUBTOTAL - GRAVADO
```

Con 110.000 al 10%: gravado 100.000, IVA 10.000. Y nunca
`SUBTOTAL * PORCENTAJE / 100`, que daría 11.000 — cobra impuesto sobre impuesto.

> **Por qué el IVA se resta en vez de dividirse por `IVA_DIVISION`:** las dos
> divisiones redondean por separado y sus redondeos son independientes, así que
> su suma no tiene por qué dar el subtotal. Con una división y una resta,
> `gravado + iva = total` siempre, exacto. En un libro de compras una diferencia
> de un guaraní por línea se acumula y no cuadra contra el papel.

**`GRAVADA_DIVISION` es NULLABLE** y las tasas cargadas antes de que existiera la
tienen vacía. Ahí el cálculo cae al método anterior —IVA por división, gravado
por resta— para que las facturas viejas sigan mostrando lo mismo. La elección es
**por fila**, con un `CASE`, no global.

> **La exenta usa criterios opuestos en los dos divisores**, y es lo más fácil de
> equivocar: `IVA_DIVISION` va en **0** ("no divide nada") y `GRAVADA_DIVISION`
> en **1** ("el monto entero es gravado"). Con `IVA_DIVISION` en 1 el desglose
> diría que todo el monto es impuesto; con `GRAVADA_DIVISION` en 0 sería división
> por cero. Ninguno de los dos falla visiblemente: dan cifras mal.
>
> Toda división va protegida con `NULLIF(..., 0)`.

### Máquina de estados: `INVENTARIOS`

El conteo físico volvió, ahora **por artículo y sucursal** — sin lotes, que era
lo que lo hacía imposible: en el estante las unidades son idénticas y nadie sabe
de qué compra vino cada una. Es la única tabla con estados y transiciones:

```
                    ┌─> CERRADO   escribe EXISTENCIAS y congela la fila
(alta) ──> ABIERTO ─┤
                    └─> ANULADO   descarta el conteo, no toca nada
```

**Tres estados y nada más.** Un conteo **nace `ABIERTO`** —el alta no acepta otro
valor— y desde ahí sale hacia uno de los dos terminales. **De un terminal no se
vuelve:** ni `CERRADO` ni `ANULADO` se modifican, ni en la cantidad, ni en las
observaciones, ni en el estado. Si el número cambió o el conteo se descartó, lo
que corresponde es **contar de nuevo** y cargar otro.

Eso vale en las tres capas, y no por casualidad:

| Capa     | Cómo lo impone                                                                  |
| -------- | ------------------------------------------------------------------------------- |
| Triggers | `TRG_INVENTARIOS_BIUD` rechaza todo `UPDATE`/`DELETE` sobre una fila no abierta |
| Paquete  | Chequea el estado antes y devuelve **409** con el texto que explica qué hacer   |
| Pantalla | Un conteo no abierto sólo ofrece **Ver**: no hay editar, anular ni borrar       |

La pantalla no es la que garantiza nada —esconder un botón no impide llamar al
endpoint— pero sí evita ofrecer una acción que va a fallar. El paquete traduce, y
el trigger es el que realmente cierra la puerta.

> **`/inventarios` carga conteos; no los cierra.** Sobre un `ABIERTO` ofrece
> editar, anular y eliminar — no **cerrar**, aunque el estado lo permita. Aplicar
> un conteo escribe `EXISTENCIAS` y no se deshace: no puede ser un ícono más en
> la fila de un listado, donde se toca de paso. Anular sí, porque no mueve stock.
> `POST /inventarios/cerrar/:id` existe y está probado; le falta la pantalla
> donde cerrar sea el acto principal y no un botón al costado.
>
> **`/inventarios-reporte` tampoco cierra**, y no es la pantalla que falta: es
> una consulta con filtros de período, estado y diferencia, más Excel y PDF. Mira
> los conteos, no los aplica.

Las dos reglas las imponen los **triggers** de
[db/inventarios-triggers-ddl.sql](db/inventarios-triggers-ddl.sql), no un
paquete, y ese es el punto: valen aunque alguien corrija la tabla a mano en la
hoja SQL de APEX. El candado no puede vivir sólo en la API.

| Trigger                            | Qué hace                                                          |
| ---------------------------------- | ----------------------------------------------------------------- |
| `TRG_INVENTARIOS_BIUD`             | El candado: fuera de `ABIERTO` no se toca nada                    |
| `TRG_INVENTARIOS_AU_EXISTENCIAS`   | Al cerrar, escribe `EXISTENCIAS.CANTIDAD_DISPONIBLE`              |
| `TRG_INVENTARIOS_UBICACIONES_BIUD` | El mismo candado sobre las líneas, y sólo estantes de su depósito |

**`PKG_INVENTARIOS` no repite esas reglas: las chequea antes.**
[db/inventarios.sql](db/inventarios.sql) publica `/inventarios/` y
[/inventarios](src/routes/_auth.inventarios.tsx) es su pantalla. El paquete lee
la fila con `SELECT … FOR UPDATE`, verifica el estado y responde 404/409/400 con
el mismo texto que diría el trigger; y su `WHEN OTHERS` traduce igual los
`ORA-201xx` por si el trigger dispara de todos modos —dos sesiones cerrando el
mismo conteo—. Sin esa traducción, un `RAISE_APPLICATION_ERROR` sale como un
**500 mudo** y la pantalla muestra "Error al guardar" tapando el mensaje que
explicaba qué pasaba. La tabla de códigos vive en `ERROR_DE_NEGOCIO`: una regla
nueva en el trigger tiene que sumar su código ahí.

#### El conteo se carga por ubicación

El alta y la edición reciben `ubicaciones: [{ idUbicacion, cantidad }]`: en qué
estantes se encontró el artículo y cuánto había en cada uno
(`INVENTARIOS_UBICACIONES`, creada por
[db/inventarios-ubicaciones-ddl.sql](db/inventarios-ubicaciones-ddl.sql)).
**Es obligatorio**: al menos una línea para guardar y para cerrar.

- **Sigue siendo un conteo por artículo y sucursal**, y lo que se aplica al
  cerrar es el **total**. `CANTIDAD_FISICA` es la suma de las líneas: la escribe
  el paquete al guardar y la vuelve a calcular justo antes de cerrar. No hay un
  conteo por estante porque el cierre ajusta por diferencia contra el total del
  sistema: con 7 + 5 = 12 y el sistema en 12, dos cierres separados restarían 5
  y 7 sin que faltara nada.
- **No es stock por ubicación.** `EXISTENCIAS` no cambia: una venta no dice de
  qué estante sale, así que un número por estante dejaría de ser cierto con la
  primera venta. Las líneas son evidencia de dónde estaban las unidades **el
  día del conteo**.
- **Una línea sin cantidad es un estante sin contar**, no cero: el total queda
  `NULL` y el conteo no se cierra. El cero va explícito.
- **Contar en un estante asigna el artículo ahí** (`ARTICULOS_UBICACIONES`), en
  la misma transacción: si se lo encontró ahí, está ahí. Al revés no: un estante
  asignado que dio 0 **conserva** la asignación —puede ser su lugar cuando se
  reponga— y la pantalla sólo lo avisa.
- `TRG_INVENTARIOS_UBICACIONES_BIUD` congela las líneas de un conteo cerrado y
  rechaza un estante de otra sucursal, con los **mismos códigos** (`-20102`,
  `-20106`) que `ERROR_DE_NEGOCIO` ya traduce. La FK **no** tiene
  `ON DELETE CASCADE`: ese trigger lee `INVENTARIOS`, y con cascada daría
  `ORA-04091` (tabla mutante). `ELIMINAR` borra las líneas primero.
- Los conteos anteriores no tienen líneas: se ven igual, y uno `ABIERTO` se marca
  "Falta la ubicación" porque no se puede cerrar hasta cargársela.

**Cerrar tiene endpoint propio, no es un campo del `PUT`.** Contar y aplicar son
dos actos distintos: el primero se corrige cuantas veces haga falta, el segundo
mueve el stock y no se deshace. Igual que `/anular` no es lo mismo que
`/eliminar`: eliminar es para el borrador cargado por error, anular para el
conteo que se hizo y se decide no aplicar — deja la constancia de que alguien
fue al depósito.

**El conteo fija la cantidad, no la ajusta**: `CANTIDAD_DISPONIBLE` pasa a valer
`CANTIDAD_FISICA`. Lo que hay en el estante manda, y hoy ninguna transacción
mueve stock, así que no hay nada que se pise. **Cuando exista `PKG_STOCK` hay
que volver sobre esto**: con ventas moviendo la existencia, un cierre tardío
borraría las ventas posteriores al conteo, y el ajuste pasa a ser por diferencia
contra `CANTIDAD_SISTEMA`.

`CANTIDAD_SISTEMA` la sella el trigger **en el cierre**, con lo que `EXISTENCIAS`
decía un instante antes de pisarla — no con lo que el formulario haya cargado al
abrir el conteo. El número que explica un ajuste es el que el ajuste reemplazó;
sin él la fila no deja rastro de cuánto se corrigió.

> **Cuidado al leer la diferencia: hay DOS números de "sistema" y no son
> intercambiables.** `existenciaActual` es lo que hay ahora, en vivo, y es contra
> lo que se compara **mientras se cuenta**; `cantidadSistema` es lo que había al
> cerrar, congelado, y es contra lo que se mide un conteo **ya aplicado**. Usar
> el primero en un cerrado da cero siempre, porque el propio cierre los igualó.
> El panel de la home todavía se equivoca en esto — ver la nota de más abajo.

**`FECHA_INVENTARIO` lleva hora, no sólo el día.** Dos conteos del mismo artículo
el mismo día se ordenan entre sí por ella, y el que se cierra después es el que
manda: sin hora los dos empatan a medianoche y el orden lo termina decidiendo el
id, que es el momento de **carga** y no el del conteo. El paquete acepta
`YYYY-MM-DDTHH:MI:SS`, `YYYY-MM-DDTHH:MI` (un `<input type="datetime-local">`
omite los segundos cuando son cero) y `YYYY-MM-DD` a secas, que vale medianoche.
En el frontend, el campo necesita `step="1"` o el navegador redondea a minutos y
descarta lo que ya estaba guardado.

**El conteo también completa la ficha del artículo.** Si el artículo elegido no
tiene marca, categoría o ubicación en esa sucursal, el diálogo ofrece cargarla
ahí mismo — elegir una existente o crearla. Es el momento en que alguien tiene la
pieza en la mano; mandarlo a `/articulos` significa perder el conteo a medio
cargar, así que en la práctica no se hace nunca y el catálogo se queda incompleto.
Son cambios sobre el **artículo**, no sobre el conteo, y se aplican al tocar
"Asignar" sin esperar al guardado — ver
[GUIA-FRONTEND.md](docs/GUIA-FRONTEND.md).

> **Este es el primer escritor de `EXISTENCIAS`.** La tabla era de sólo lectura
> y está escrito que `PKG_STOCK` iba a ser su único escritor. Un conteo físico
> es la excepción razonable —no es una transacción, es la corrección de las
> transacciones— pero cuando `PKG_STOCK` exista van a ser dos, y hay que decidir
> si el cierre pasa a llamarlo en vez de escribir la tabla de frente.

> **Borrar se permite sólo mientras está `ABIERTO`.** Un conteo cerrado ya movió
> el stock: borrarlo deja la existencia sin la explicación de por qué dice lo que
> dice. Un módulo ORDS sobre esta tabla usaría `/anular` en el lugar del
> `/eliminar` de las demás.

> **`PROCESADO` es un valor legado.** El `COMMENT` de la tabla lo describe como
> "aplicado a `LOTES.CANTIDAD`", de cuando el stock vivía en partidas. Hoy el
> efecto lo tiene `CERRADO` y ninguna transición produce `PROCESADO`; las filas
> históricas que lo tengan quedan congeladas igual, porque no están `ABIERTO`.
> Otro `COMMENT` que no es una restricción.

**Los triggers originales tenían dos errores**, y por eso se reemplazaron
enteros en vez de corregirse:

1. `TRG_INVENTARIOS_AU` ajustaba `LOTES.CANTIDAD` al procesar, pero el stock de
   un artículo sumaba `CANTIDAD_DISPON`. Procesar un conteo no movía el stock
   que se veía en pantalla, y no fallaba — simplemente no hacía efecto.
2. `TRG_INVENTARIOS_BIU` escribía `USUARIO_PROCESA`, columna que el DDL nuevo
   reemplazó por `ID_USUARIO` (FK a `USUARIOS`). El trigger no compilaba, y **un
   trigger inválido bloquea todo `INSERT` y `UPDATE` de la tabla**.

`ID_USUARIO` no lo escribe ningún trigger: lo resuelve del token quien haga el
alta. `USER` dentro de un handler de ORDS devuelve el esquema del workspace,
igual para todo el mundo.

> **El panel de la home usa el mismo criterio, y hubo que corregirlo.**
> "Últimos movimientos" calculaba el monto del inventario como
> `NVL(CANTIDAD_FISICA, 0) - NVL(CANTIDAD_SISTEMA, 0)`, sin mirar el estado. Como
> `CANTIDAD_SISTEMA` está en `NULL` hasta el cierre, un conteo `ABIERTO` de 40
> unidades sobre un artículo que ya tenía 40 salía como **+40 de diferencia** en
> vez de 0 — y cuanto más grande el conteo, mayor el número inventado.
>
> No se notaba porque hasta que existió `/inventarios` nadie podía crear una fila
> desde la app: el panel nunca mostró una. `db/dashboard.sql` ahora elige con un
> `CASE` según el estado, igual que `sistemaDe()` en la pantalla. **Si se cambia
> uno hay que cambiar el otro**, o los dos números dejan de coincidir.

### `PERSONAS`: físicas y jurídicas en una tabla

El DDL declara `NOMBRE` y `APELLIDO` como `NOT NULL` pero `RAZON_SOCIAL` como
nullable — y una persona jurídica es exactamente al revés. Se resuelve sin tocar
el DDL:

| Tipo           | Qué se pide       | Qué guarda el backend                                  |
| -------------- | ----------------- | ------------------------------------------------------ |
| `'F'` física   | Nombre y apellido | Tal cual. `RAZON_SOCIAL` en null                       |
| `'J'` jurídica | Razón social      | Copia la razón social en `NOMBRE`, `'-'` en `APELLIDO` |

El guión de relleno **no viaja al frontend**: el listado lo traduce a null, así
que la pantalla nunca ve la convención. Y para mostrar está el campo calculado
`nombreCompleto`, que resuelve cuál de los dos nombres corresponde — el frontend
usa ese y no repite la regla.

> `ACTUALIZAR` valida **cómo va a quedar la fila**, no lo que llegó: un PUT que
> cambia el tipo a `'J'` sin mandar razón social puede ser válido (si ya la tenía)
> o inválido. Por eso lee la fila actual antes de decidir.

### El techo de 4000 bytes, en tres pisos

Los listados devuelven el JSON por un `OUT CLOB`, y **el número 4000 aparece en
tres lugares distintos**. Los tres dan el mismo 500 genérico:

| Piso                    | Dónde pega                        | Se arregla con           |
| ----------------------- | --------------------------------- | ------------------------ |
| `JSON_OBJECT` anidado   | Resultado intermedio del agregado | Desanidar en subconsulta |
| CLOB final muy grande   | El JSON completo                  | Paginar en el servidor   |
| Bind `'STRING'` de ORDS | Al devolver la respuesta          | Pedir páginas más chicas |

El tercero es el más difícil de ver: `ORDS.DEFINE_PARAMETER` publica la salida
con `p_param_type => 'STRING'`, que topa en 4000 bytes. **El PL/SQL termina
bien** y el error ocurre después, al leer el resultado — así que el
`WHEN OTHERS` no registra nada y `APEX_DEBUG` tampoco.

Por eso `/existencias` pide páginas de **50** y no de 200, aunque el backend
acepte 200: ese techo es la defensa contra un `?tamanio=99999`, no un tamaño
recomendado. Ver
[el diagnóstico completo](docs/GUIA-IMPLEMENTACION.md#y-si-paginás-y-igual-da-500-es-el-bind-de-ords).

### El JSON del body no se lee con `:body`

**Síntoma: el `GET` y el `DELETE` andan, el `POST` y el `PUT` responden 400
"son obligatorios"** — con el body perfectamente armado y visible en la pestaña
Network.

`:body` es el payload **crudo, como BLOB**: existe para subir archivos, y es lo
único para lo que se usa en `db/` (`GUARDAR_IMAGEN`, `GUARDAR_FOTO`,
`GUARDAR_LOGO`). Para un JSON, **ORDS ya crea un bind por cada clave de primer
nivel** —`:idEmpresa`, `:fecha`— que se vinculan solos, sin `DEFINE_PARAMETER`,
igual que los query params.

Un `JSON_VALUE(p_body, '$.idEmpresa')` sobre ese BLOB devuelve NULL en todos los
campos. El paquete compila **VALID** y el mensaje que vuelve es el 400 que uno
mismo escribió, así que todo apunta al frontend. El listado y el `DELETE` siguen
funcionando porque toman los parámetros de la ruta.

`db/categorias.sql` es el patrón correcto, y lo verifica `npm run lint`.

Del lado del cliente: **mandá siempre todas las claves**, con `""` cuando el
valor está vacío. Una clave omitida deja el bind sin definir en vez de en NULL.

### Orden de ejecución

Hay **ocho dependencias reales**; el resto del orden es indistinto.

Todas siguen la misma regla: **un paquete que consulta una tabla necesita que esa
tabla exista al compilarse**, o queda `INVALID`. No alcanza con que el otro
archivo se ejecute después.

1. **`auth.sql` primero, sin excepción.** Todos los demás llaman a
   `PKG_AUTH` —`VALIDAR_TOKEN`, `VALIDAR_TOKEN_ADMIN`, el hasheo de
   contraseñas—, así que sin él ninguno compila. Si sale `INVALID`, frená ahí.
2. **`codigos-equivalentes.sql` antes que `articulos.sql`.** El listado de
   artículos consulta esa tabla en SQL estático para buscar por código
   equivalente; si falta, el paquete queda `INVALID` — o sea que deja de andar el
   módulo entero, no sólo la búsqueda.

   Lo mismo con la tabla **`EXISTENCIAS`**, de donde sale `cantidadStock`: tiene
   que existir antes de ejecutar `articulos.sql` y `dashboard.sql`. El paquete
   `db/existencias.sql` puede ir después — publica su propio endpoint y nadie
   más lo llama.

   > `lotes.sql` estaba acá, antes que `articulos.sql`, porque el stock se
   > sumaba de sus partidas. Ya no existe: ver "El stock, en migración".

3. **`retirar-lotes-inventarios.sql` antes que `inventarios-triggers-ddl.sql`.**

   > El script de limpieza borra **todos** los triggers de `INVENTARIOS` sin
   > mirar el nombre. Corrido después, se lleva puestos los nuevos y la tabla
   > queda otra vez sin ninguna regla. Verificá con:
   >
   > ```sql
   > SELECT TRIGGER_NAME, STATUS FROM USER_TRIGGERS WHERE TABLE_NAME = 'INVENTARIOS';
   > ```

   Los triggers que vinieron con el DDL original ajustaban la columna
   equivocada de `LOTES` y escribían una columna que ya no existe; quedaron
   `INVALID` al desaparecer `LOTES`, y **un trigger `INVALID` bloquea todo
   `INSERT` y `UPDATE` de su tabla**. Los reemplaza
   [db/inventarios-triggers-ddl.sql](db/inventarios-triggers-ddl.sql) — ver
   [Máquina de estados](#máquina-de-estados-inventarios).

   Y **`inventarios-triggers-ddl.sql` antes que `inventarios.sql`**: el paquete
   no repite las reglas, las supone. Con los triggers ausentes compila igual,
   pero un conteo cerrado se puede volver a editar y cerrar no ajusta ninguna
   existencia.

   Entre los dos va **`inventarios-ubicaciones-ddl.sql`**, que crea
   `INVENTARIOS_UBICACIONES`: el paquete la consulta en SQL estático, y sin ella
   compila `INVALID` y todo `/inventarios` da 500.

4. **`iva.sql`, `personas.sql` y `condiciones-pago.sql` antes que
   `facturas-compras.sql`.** El listado de facturas hace JOIN contra las tres.
5. **La tabla `FACTURAS_COMPRA_DET` antes que `iva.sql`**, y
   **`FACTURAS_COMPRAS_CAB` antes que `condiciones-pago.sql`**: los dos paquetes
   cuentan cuántas facturas usan cada fila para poder explicar por qué no se
   puede borrar. Es sólo el DDL de esas tablas, no el paquete.
6. **`cloudinary-ddl.sql` → `cloudinary.sql` antes que `articulos.sql`,
   `reportes-multimedia.sql` y `reportes-actividades.sql`**: los tres llaman a
   `PKG_CLOUDINARY.BORRAR`, y sin él compilan `INVALID`. Después, a mano:
   `PKG_CLOUDINARY.FIJAR_CREDENCIALES('cayve9bx', '<api_key>', '<api_secret>')`
   y `PKG_CLOUDINARY.PROBAR`. Sin credenciales nada falla: los archivos quedan
   en Cloudinary como antes. Y reejecutar `asistente.sql`, que suma
   `CLOUDINARY_CONFIG` a sus tablas privadas.
7. **`vehiculo-partes.sql` antes que `vehiculos.sql`**: el alta del vehículo
   guarda sus líneas con `PKG_VEHICULO_PARTES.GUARDAR_LINEAS`, y sin él
   `PKG_VEHICULOS` compila `INVALID` con `PLS-00201`. Después, reejecutar
   `asistente.sql`: sus instrucciones llevan la regla de empresa de los
   repuestos (la del vehículo, no la columna propia).
8. **`backup-ddl.sql` → `backup.sql` → `backup-panel.sql`**: el panel
   (Configuración → Backup) llama a `PKG_BACKUP_CTELL`, y éste lee la columna
   `CTELL_BACKUP_LOG.DESTINO` que agrega el DDL; en cualquier otro orden alguno
   compila `INVALID`. `backup-ddl.sql` se vuelve a correr cuando suma algo —es
   idempotente—, y reejecutar `backup.sql` **respeta si la copia diaria estaba
   apagada**. Puesta en marcha y operación: [GUIA_BACKUP.md](GUIA_BACKUP.md).

```
1.  db/auth.sql                  13. db/monedas.sql
2.  db/usuarios.sql              14. db/detalle-monedas.sql
3.  db/modulos.sql               15. db/categorias.sql
4.  db/paginas.sql               16. db/unidades-medida.sql
5.  db/usuario-paginas.sql       17. db/ubicaciones.sql
6.  db/paises.sql                18. db/codigos-equivalentes.sql
7.  db/departamentos.sql         19. db/articulos.sql
8.  db/ciudades.sql              20. db/articulos-ubicaciones.sql
9.  db/empresas.sql              21. db/marcas.sql
10. db/sucursales.sql            22. db/personas.sql
11. db/bancos.sql                23. db/iva.sql
12. db/cuentas-bancarias.sql     24. db/condiciones-pago.sql
                                 25. db/condiciones-pago.sql
                                 26. db/talonarios.sql       después del DDL de TALONARIOS
                                 27. db/ventas.sql
                                 28. db/facturas-compras.sql
```

Los tres catálogos globales del final —personas, IVA y condiciones— van juntos
antes de ventas y facturas porque son dependencias de esas operaciones. `TALONARIOS`
debe existir antes de ejecutar `db/talonarios.sql`; y `db/talonarios.sql` antes de
`db/ventas.sql`, porque Ventas consulta y actualiza la numeración fiscal.

Después de cada uno: el paquete tiene que quedar `VALID` y la consulta de
`USER_ERRORS` sin filas. Al terminar, conviene verificar las dos cosas que
dejan el sistema inutilizable si salieron mal:

```sql
-- Ningún paquete inválido.
SELECT OBJECT_NAME, STATUS FROM USER_OBJECTS
 WHERE OBJECT_NAME LIKE 'PKG%' AND STATUS != 'VALID';

-- Al menos un administrador activo, o nadie entra a Administración.
SELECT ID_USUARIO, USUARIO FROM USUARIOS
 WHERE ES_ADMIN = 'S' AND ACTIVO = 'A';
```

Cada archivo se ejecuta **de una sola vez y por separado** en la hoja de trabajo
SQL de APEX, y contiene el paquete PL/SQL, el módulo ORDS con sus endpoints y
las consultas de verificación. Tocar empresas no obliga a reejecutar usuarios.

Los archivos son **idempotentes** (se pueden reejecutar) y **no crean ni alteran
tablas**: el DDL se administra aparte.

### Endpoints publicados

| Método | Ruta                     | Auth  | Devuelve                                                         |
| ------ | ------------------------ | ----- | ---------------------------------------------------------------- |
| `POST` | `/auth/login`            | —     | `token`, `expira`, `usuario`                                     |
| `POST` | `/auth/logout`           | token | `{ ok: true }`                                                   |
| `GET`  | `/auth/me`               | token | `id`, `usuario`, `nombreApellido`, `correo`, `activo`, `esAdmin` |
| `POST` | `/auth/recuperar`        | —     | mensaje neutro (siempre 200) + clave provisoria por mail         |
| `POST` | `/auth/cambiar-password` | token | `{ ok: true }` + revoca **todas** las sesiones                   |

**Backup — `/backup`** (sólo administradores, 403 al resto; ver
[GUIA_BACKUP.md](GUIA_BACKUP.md#7-operación)):

| Método | Ruta              | Qué hace                                                                 |
| ------ | ----------------- | ------------------------------------------------------------------------ |
| `GET`  | `/backup/estado`  | Copia diaria (encendida, próxima), casilla guardada, si corre, últimas 5 |
| `POST` | `/backup/lanzar`  | Body `{ correo }`: copia ahora a **esa** casilla. 409 si ya hay una      |
| `PUT`  | `/backup/job`     | Body `{ activo: 'S' \| 'N' }`: prende o apaga la copia de las 03:00      |

El token se envía como `Authorization: Bearer <token>` y vence a las 8 horas.
El header se parsea con `PKG_AUTH.TOKEN_DE_HEADER`, que acepta el prefijo en
cualquier capitalización (`Bearer`/`bearer`), como pide la RFC.

`/auth/login` responde **401 con un único mensaje** —"Usuario o contrasena
incorrectos"— tanto si el usuario no existe, como si la clave está mal o la
cuenta está inactiva. Distinguir los casos permitiría enumerar cuentas válidas.

Validar un token comprueba tres cosas, no una: que el token esté vigente, que
no haya vencido, y que **la cuenta siga activa**. Por eso inactivar un usuario
le corta el acceso al instante, aunque su token todavía no hubiera expirado.

#### Autenticar no es autorizar

`VALIDAR_TOKEN` responde "¿quién sos?", no "¿podés hacer esto?". Para lo
segundo está **`PKG_AUTH.VALIDAR_TOKEN_ADMIN`**, que además exige
`ES_ADMIN = 'S'` y responde **403** — no 401, que el cliente interpreta como
sesión vencida y deslogueaba a alguien con la sesión sana.

Lo usan los cuatro módulos administrativos: `usuarios`, `modulos`, `paginas` y
`usuario-paginas` (en este último, `ASIGNAR` y `QUITAR`).

> **Esconder la pantalla no es seguridad.** La página de Administración ya
> redirigía a `/home` a quien no fuera admin, y aun así cualquier usuario con
> sesión podía hacer `GET /usuarios/listar` con su propio token y recibir la
> lista completa de cuentas —nombres, correos y quién es administrador—. Peor:
> `POST /usuario-paginas/asignar` le permitía **darse a sí mismo cualquier
> página, incluida Administración**, escalando privilegios con una petición.

**El caso mixto:** `usuario-paginas/listar` alimenta el menú de _todos_ los
usuarios —cada uno pidiendo los suyos— y también el ABM de permisos.
Restringirlo a admins dejaría sin menú a todo el mundo, así que el control va
sobre el parámetro: **cada uno ve los suyos, y sólo un admin ve los de otro**.

#### ABM de usuarios — `db/usuarios.sql`

Todos requieren token.

| Método   | Ruta                      | Qué hace                                    |
| -------- | ------------------------- | ------------------------------------------- |
| `GET`    | `/usuarios/`              | listado paginado                            |
| `POST`   | `/usuarios/`              | alta → 201                                  |
| `GET`    | `/usuarios/:id`           | detalle                                     |
| `PUT`    | `/usuarios/:id`           | modificación                                |
| `DELETE` | `/usuarios/:id`           | baja física                                 |
| `POST`   | `/usuarios/:id/inactivar` | baja lógica + revoca sus sesiones           |
| `POST`   | `/usuarios/:id/activar`   | alta lógica                                 |
| `POST`   | `/usuarios/password/:id`  | el admin ESCRIBE la clave + revoca sesiones |

El listado acepta `?busqueda=`, `?activo=A|I`, `?pagina=` y `?tamanio=`
(25 por defecto, **200 como techo** — sin tope, un `?tamanio=999999` arma un
CLOB enorme y el request muere por timeout).

Tres decisiones que conviene conocer antes de tocarlo:

- **`USUARIO` no se modifica.** Es la identidad con la que se inicia sesión;
  para cambiarla se da de baja y se crea otro. El `PUT` lo ignora.
- **Nadie puede eliminarse ni inactivarse a sí mismo** (400). Se quedaría sin
  sesión a mitad de la operación, y si era el último administrador el sistema
  queda inaccesible.
- **Cambiar la contraseña revoca todas las sesiones**, incluida la propia. Es
  lo que se espera cuando se cambia por sospecha de robo.

### `POST /usuarios/password/:id` — el admin escribe la clave

Body `{ "password": "..." }`. Devuelve `{ ok: true, esPropia: true|false }`,
400 con menos de 8 caracteres, 403 si quien llama no es admin, 404 si no existe.

**Existe porque `/auth/recuperar` no alcanza.** Aquel genera una clave al azar y
la manda por correo, así que no sirve para una cuenta **sin correo cargado** —el
caso real que lo motivó: el usuario `admin` no tenía dirección y ninguna
recuperación podía alcanzarlo— ni para quien llama por teléfono y necesita
entrar ahora. Los dos conviven en la pantalla, con botones distintos.

- **La contracara es que el admin pasa a conocer la clave de otra persona.** Se
  acepta a conciencia; la mejora pendiente es marcar la cuenta como provisoria y
  que el login exija cambiarla en el primer ingreso.
- **Sobre uno mismo está permitido**, y **no pide la contraseña actual** — a
  diferencia de `/auth/cambiar-password`, que sí la exige, y de `ELIMINAR`, que
  se bloquea a sí mismo. Es una decisión explícita: implica que una sesión de
  admin abierta y desatendida alcanza para apropiarse de esa cuenta. Revertirlo
  es rechazar con 400 cuando `l_id = l_sesion`.
- **`esPropia` no es decorativo:** revocar las sesiones incluye la propia cuando
  el admin se la cambia a sí mismo, y sin ese dato el frontend no puede
  distinguir "le cambié la clave a otro, sigo trabajando" de "me cambié la mía,
  mi token ya no sirve" — el segundo caso caería en un 401 que se ve como error
  en vez de como la consecuencia esperada.
- La ruta es `password/:id` y **no** `:id/password`, para seguir el patrón del
  resto del módulo (`actualizar/:id`, `eliminar/:id`).

El alta crea un **administrador inicial** (`admin`) sólo si la tabla está
vacía. La contraseña se genera al azar en cada corrida y se imprime una única
vez por `DBMS_OUTPUT` al ejecutar el script — no queda escrita en el
repositorio. Copiala de ahí y cambiala apenas entres.

> **Hash de contraseñas:** hoy usa `STANDARD_HASH` SHA-256 con salt, porque
> `DBMS_CRYPTO` no está concedido en el workspace. SHA-256 no tiene factor de
> trabajo y es débil frente a fuerza bruta. Si conseguís
> `GRANT EXECUTE ON SYS.DBMS_CRYPTO`, migrá a PBKDF2 — la versión está lista en
> un comentario dentro de `HASH_PASSWORD`. Migrar invalida los hashes
> existentes: hay que resetear las contraseñas.

### Correo: contraseñas por mail

El sistema manda la contraseña por correo en dos momentos, los dos vía
`PKG_AUTH.ENVIAR_PASSWORD_INICIAL` con `APEX_MAIL`:

- **Alta de usuario** (`POST /usuarios/`) — la clave inicial.
- **Recuperar acceso** (`POST /auth/recuperar`) — una clave provisoria que
  reemplaza la anterior y revoca todas las sesiones.

`/auth/recuperar` es **público** —quien lo usa es justamente alguien que no puede
entrar— y **siempre responde 200 con el mismo mensaje**, coincidan o no el
usuario y el correo. Distinguir los casos convertiría el endpoint en un
verificador de qué cuentas existen y con qué dirección, que es exactamente lo
que `/auth/login` evita con su mensaje único.

> **Un handler de ORDS no está parado en ningún workspace**, y `APEX_MAIL`
> necesita saber en cuál corre. Se fija con `APEX_UTIL.SET_SECURITY_GROUP_ID`
> resolviendo el id **por nombre** de workspace — encapsulado en
> `PKG_AUTH.ESTABLECER_WORKSPACE_MAIL`, que todo envío llama primero. Sin eso:
> `ORA-20987` ("el identificador de grupo de seguridad no es válido").
>
> **No sirve `APEX_SESSION.CREATE_SESSION`**: crear sesión exige una aplicación
> APEX y este workspace **no tiene ninguna** (el frontend es React). El código
> llamaba a `CREATE_SESSION` con un `p_app_id => 100` inventado, esa app nunca
> existió, y **ningún correo se envió jamás** — ni en el alta ni en la
> recuperación.

**Un fallo de correo nunca deshace la operación.** Cuando el envío corre, el
usuario ya está creado: `ENVIAR_PASSWORD_INICIAL` no propaga excepciones, avisa
por `p_enviado` (`'A'`/`'I'`). El alta lo aprovecha para devolver
`passwordInicial` en la respuesta **sólo si el correo no salió** — es el único
respaldo, porque nadie más conoce esa clave. Si salió, no viaja en el JSON.

> **Cuando el correo no llega, el sistema es mudo.** Los envíos se tragan el
> error a propósito y lo mandan a `APEX_DEBUG`, que no está activo por defecto:
> el síntoma es siempre "no llegó nada", sin causa visible.
>
> **Antes de sospechar del correo, mirá si hay a quién mandárselo.** Una cuenta
> activa **sin `CORREO` cargado** hace que `/auth/recuperar` salga por su
> `NO_DATA_FOUND` y responda el mismo 200 sin enviar nada — su `SELECT` compara
> el correo tipeado contra `NULL`, y ninguna comparación contra `NULL` da
> verdadero. Es la causa más frecuente y la más invisible, y fue exactamente lo
> que le pasaba a `admin`:
>
> ```sql
> SELECT ID_USUARIO, USUARIO FROM USUARIOS
>  WHERE UPPER(TRIM(ACTIVO)) = 'A' AND (CORREO IS NULL OR TRIM(CORREO) IS NULL);
> ```
>
> Si eso no devuelve nada, recién ahí probá el envío. `PROBAR_CORREO` corre el
> mismo camino que producción pero **devuelve** el error en texto. Va en un
> **bloque anónimo, NUNCA en un `SELECT`**: hace DML —encola, vacía la cola y
> hace `COMMIT`— y Oracle lo prohíbe dentro de una consulta, así que
> `SELECT … FROM DUAL` falla con **`ORA-14551` antes de intentar mandar nada**.
> Ese `SELECT` estuvo documentado acá y en dos lugares más, y nunca pudo haber
> funcionado: el síntoma despista justo cuando se está buscando el problema.
>
> ```sql
> DECLARE
>   l_resultado VARCHAR2(4000);
> BEGIN
>   l_resultado := PKG_AUTH.PROBAR_CORREO('destino@ejemplo.com');
>   DBMS_OUTPUT.PUT_LINE(l_resultado);
> END;
> /
> ```
>
> Si devuelve `OK…` y aun así no llega, el problema es de entrega: revisá
> `APEX_MAIL_QUEUE` y `APEX_MAIL_LOG` **con `SELECT *`** — los nombres de sus
> columnas cambian entre versiones de APEX, y nombrarlos aborta la consulta con
> `ORA-00904`.
>
> El recorrido completo, en orden y ejecutable en la hoja de trabajo de APEX,
> está en [`db/diagnostico-correo.sql`](db/diagnostico-correo.sql).

Dos límites del **APEX free tier** que conviene tener presentes: el remitente lo
resuelve APEX con su parámetro de instancia `EMAIL_FROM` (se pasa
`p_from => NULL`) y sólo acepta como origen el correo de la cuenta; y el envío a
direcciones arbitrarias puede estar restringido. Si mandar claves a correos de
usuarios nuevos falla por eso, el respaldo es `passwordInicial`.

## Empresa activa

El login pide **dos cosas**: credenciales y **a qué empresa conectarse**. El
selector muestra las empresas como botones con su logo, alimentados por
`GET /empresas/publicas` — el **único endpoint del proyecto sin token**, porque
en esa pantalla todavía no hay sesión.

> Ese endpoint devuelve **solo `id` y `nombreEmpresa`** de las empresas activas.
> No reutiliza la consulta de `/empresas/listar` a propósito: si mañana alguien
> agrega una columna allá, no queremos que aparezca sola en una URL abierta a
> internet. RUC, correo, teléfono y dirección siguen detrás del token.

Elegir empresa es **obligatorio**: sin ella el botón de ingresar queda
deshabilitado. La empresa queda disponible en toda la app:

```tsx
import { useEmpresa } from "@/components/ctell/empresa-provider";

const { empresa } = useEmpresa(); // { id, nombreEmpresa, tieneLogo } | null
```

**Ciclo de vida:** vive en `localStorage` para que el login la deje
preseleccionada la próxima vez, pero **se borra al cerrar sesión y ante un
401**. Elegir empresa es parte de iniciar sesión, así que no sobrevive a
cerrarla — si no, el siguiente que entre en esa PC arrancaría conectado a la
empresa del anterior.

Dos detalles que hay que respetar en cada página por empresa:

```tsx
const { data } = useQuery({
  // El id va en la queryKey: al cambiar de empresa, TanStack Query trata el
  // listado como otra consulta en vez de mostrar en caché el de la anterior.
  queryKey: ["monedas", empresa?.id ?? null],
  queryFn: () => api.monedas.listar({ idEmpresa: empresa!.id }),
  // El provider hidrata desde localStorage DESPUÉS de montar: sin esto, la
  // primera petición saldría sin idEmpresa y traería las de todas las empresas.
  enabled: empresa !== null,
});
```

### Sucursal activa

Algunas tablas cuelgan de la empresa **y** de la sucursal (`UBICACIONES` es la
primera). La sucursal tiene su propio provider global:

```tsx
import { useSucursal } from "@/components/ctell/sucursal-provider";

const { sucursal, sucursales, cargando, setSucursal } = useSucursal();
// { id, idEmpresa, nombreSucursal } | null
```

A diferencia de la empresa, **no se elige en el login sino en el home**, y se
elige sola cuando no hay ambigüedad: con una sola sucursal queda esa, con varias
se toma la primera hasta que el usuario cambie. Un desplegable de una sola opción
sugiere que hay algo que decidir cuando no lo hay, así que ahí se muestra un
rótulo.

En una página por empresa y sucursal van **las dos** en la `queryKey` y en el
`enabled`:

```tsx
queryKey: ["ubicaciones", empresa?.id ?? null, sucursal?.id ?? null],
enabled: empresa !== null && sucursal !== null,
```

Y hay un estado que no existe con la empresa: **la empresa puede no tener ninguna
sucursal activa**, y ahí `sucursal` queda en null para siempre. Hay que
distinguirlo de "todavía cargando" (`!cargando && sucursal === null`) o el usuario
ve una tabla vacía que parece un depósito sin cargar.

> **Cambiar de empresa invalida la sucursal.** Se guarda junto a su `idEmpresa` y
> se descarta si no coincide con la empresa activa, o si la sucursal fue borrada o
> inactivada. Se limpia en el logout y ante un 401, igual que la empresa.

### Permisos y menú

`USUARIO_PAGINAS` define qué páginas ve cada usuario **en cada empresa**: el
menú solo muestra las páginas cuyo permiso corresponde a la empresa activa. Sin
permisos en esa empresa, el menú queda vacío, y eso es lo esperado.

**La PK es `(ID_EMPRESA, ID_USUARIO, ID_PAGINA)`.** Los permisos son por empresa
de verdad: el mismo usuario puede ser vendedor en la empresa A y sólo consultar
en la B. La contrapartida es que hay que asignarle las páginas **en cada
empresa**, entrando con esa empresa.

> **Las tres claves viajan en todas las operaciones**, y es el error más fácil
> de cometer acá: `quitar` filtrando sólo por `(idUsuario, idPagina)` borraría
> el permiso **en todas las empresas**, no sólo en la que se está editando. Por
> eso la ruta es `DELETE /usuario-paginas/quitar/:idUsuario/:idPagina/:idEmpresa`.

El ABM de permisos (Configuración → Permisos, sólo administradores) trae dos
atajos para no tildar de a una:

- **Checkbox por módulo**: marca o desmarca todas sus páginas de una vez, con
  estado intermedio cuando hay algunas. Sólo pide las que cambian.
- **Copiar permisos**: replica los accesos de un usuario a otro dentro de la
  empresa activa. **Agrega, no reemplaza** — nadie pierde accesos por un clic.
  El desplegable de destino excluye a quienes ya tienen todo.

#### Una página nueva no aparece sola: dos pasos

Crear `src/routes/_auth.<tabla>.tsx` **no la hace visible**. Hacen falta:

1. **Administración → Páginas**: módulo, nombre, la ruta del desplegable y la
   entrada (`D` definiciones, `O` operaciones, `R` reportes).
2. **Administración → Permisos**: asignarla al usuario **y a la empresa**. Sin la
   empresa el permiso no se ve en ningún menú, como dice el punto anterior.

> **La ruta aparece sola en el desplegable.** Las opciones se derivan del
> `routeTree` que genera el build ([rutas-app.ts](src/lib/rutas-app.ts)), así que
> alcanza con crear el archivo. Antes era una lista escrita a mano que había que
> actualizar en cada tabla nueva, y olvidarla dejaba la página sin ruta válida:
> el ítem aparecía en el menú y no navegaba.

> El nombre de la página también conviene sumarlo a `ICONOS_PAGINA` en
> [menu-iconos.ts](src/components/ctell/menu-iconos.ts), o el ítem sale con el
> ícono genérico.
>
> Y en la página, `<AppLayout active="/la-ruta" title="Nombre">` lleva **la ruta**
> en `active` — con el nombre, el ítem del menú no queda resaltado.

### El estado es `'A'`/`'I'`

Las columnas `ACTIVO` son `VARCHAR2(1)` con `'A'` (activo) o `'I'` (inactivo).
**Ese mismo código viaja en el JSON y lo consume el frontend** —
`Estado = "A" | "I"` en [src/lib/api.ts](src/lib/api.ts) — sin traducirse a
1/0 en ningún punto.

Hubo una versión que sí traducía, y cada conversión de ida y vuelta era una
oportunidad de `ORA-01722`: un `TO_NUMBER` sobre un valor de texto mataba el
listado entero con un 500 sin mensaje. La traducción no aportaba nada.

Para preguntar si algo está activo, usá el helper `esActivo(x.activo)` en vez
de comparar contra el literal.

Esto vale para **todas** las tablas, sin excepciones. `TOKENS.ACTIVO` era
`NUMBER(1,0)` con 1/0 y se unificó: hoy es `VARCHAR2(1)` con `'A'` (vigente) e
`'I'` (revocado), igual que el resto. Tener dos columnas con el mismo nombre y
distinto tipo obligaba a recordar cuál era cuál en cada comparación, y
equivocarse costaba un `ORA-01722`.

> El cambio se aplicó a mano sobre el DDL, vaciando `TOKENS` en el proceso.
> Cuando agregues una tabla con estado, usá `VARCHAR2(1)` con `'A'`/`'I'`.

### Reejecutar un archivo de `db/`

**Frená `npm run dev` antes.** El servidor de desarrollo le pega a ORDS y esa
sesión mantiene tomadas las filas de metadatos que `DELETE_MODULE` necesita:
con el dev levantado, la reejecución muere con `ORA-00060` y el módulo viejo
queda publicado.

Y tenelo presente: **el código corregido en el repo no cambia nada por sí
solo.** ORDS solo conoce lo que se ejecutó en la hoja SQL de APEX. Si el script
falló a mitad, el endpoint viejo sigue sirviendo por más que el archivo esté
bien — revisá siempre el resultado de cada paso.

## Exportar un listado

Un listado que se baja a Excel y a PDF declara sus columnas **una sola vez**
(`ColumnaExport<T>` en [src/lib/exportar.ts](src/lib/exportar.ts)) y de ahí salen
los dos archivos. Declararlas por separado garantiza que tarde o temprano el
Excel tenga una columna que el PDF no.

- **`descargarExcel`** hace un `.xlsx` de verdad, no un CSV renombrado: las
  cantidades entran como número y se pueden sumar en la planilla.
- **`abrirPdf`** abre el PDF en una pestaña nueva. **La pestaña se abre en la
  primera línea, antes de cualquier `await`** — los bloqueadores sólo dejan pasar
  el `window.open` que ocurre dentro del click, así que el handler que la llama
  tampoco puede ser `async`. Por eso `filas` acepta una función: primero la
  pestaña, después los datos. Si igual la bloquean, el archivo se descarga.
- Las dos librerías entran con `import()` dinámico y quedan en su propio chunk:
  no las paga quien nunca exporta.

**El guaraní (`₲`) no existe en las fuentes de fábrica de jsPDF** y sale como un
cuadrito. En un PDF va "Gs." en el título de la columna y el número pelado.

### El logo de la empresa

`abrirPdf` acepta `urlLogo` y lo dibuja arriba a la derecha, **sólo si
`empresa.tieneLogo`** — sin esa guarda se pediría una imagen que ya se sabe que
da 404. Sale de `GET /empresas/logo/:id`, que es público porque lo consume un
`<img>` sin header `Authorization`.

Va a la derecha y no sobre el título porque el bloque de título y subtítulos
tiene **alto variable** —depende de cuántos filtros se hayan aplicado— y así el
logo no empuja nada. Por lo mismo, la tabla arranca debajo de **lo más bajo** del
encabezado: con pocos subtítulos el logo es lo más alto y la primera fila se le
montaría encima.

> **Si el logo falla, el reporte sale igual.** jsPDF necesita los bytes, no una
> URL, así que la imagen se baja con `fetch` y se convierte a data URL; ese
> helper **nunca lanza**. Un reporte sin logo sigue siendo válido — uno que no se
> genera porque una imagen dio 404, no.

El **nombre de la empresa sigue en los subtítulos**: el logo lo acompaña, no lo
reemplaza. Un reporte se fotocopia en blanco y negro y se archiva, y ahí un logo
recortado puede no decir de quién es.

## Temas y colores

El sistema de diseño está anclado al azul del logo
(`#1362c0` → `oklch(0.506 0.164 256.5)`). Todas las variables viven en
[src/styles.css](src/styles.css) y **deben** usar formato oklch.

El usuario puede elegir en Configuración:

- **Modo**: claro, oscuro o seguir el sistema.
- **Acento**: 10 paletas definidas en
  [src/components/ctell/color-themes.ts](src/components/ctell/color-themes.ts).

Ambas preferencias se guardan en `localStorage` y se aplican antes del primer
render mediante un script inline en `<head>`, para evitar el parpadeo.

> Los colores semánticos (`--success`, `--warning`, `--destructive`) son fijos a
> propósito: si cambiaran con el acento, un tema rojo haría que los errores
> dejaran de leerse como errores.

## Despliegue

Automático a **GitHub Pages** en cada push a `main`, sobre el dominio propio:
<https://www.ctell.online>

### Configuración inicial (una sola vez)

1. Repo → _Settings_ → _Pages_ → en **Source** elegí **GitHub Actions**.
2. En esa misma pantalla, **Custom domain** = `www.ctell.online`.
3. Una vez que GitHub emita el certificado (puede tardar hasta 24 h), tildá
   **Enforce HTTPS**.
4. En el DNS de Hostinger, ver [Dominio](#dominio) más abajo.

No hacen falta secrets ni tokens: el workflow publica con el `GITHUB_TOKEN` que
Actions provee solo.

### Dominio

El dominio se declara en [public/CNAME](public/CNAME). Ese archivo **no es
decorativo**: cada deploy reemplaza el sitio entero, y si el CNAME no viaja
dentro del artefacto, Pages pierde el dominio y vuelve a la URL de
`github.io`. Por eso el workflow corta el deploy si el archivo no está.

En el panel DNS de Hostinger:

| Tipo    | Nombre | Valor                      |
| ------- | ------ | -------------------------- |
| `CNAME` | `www`  | `josegalvez1985.github.io` |
| `A`     | `@`    | `185.199.108.153`          |
| `A`     | `@`    | `185.199.109.153`          |
| `A`     | `@`    | `185.199.110.153`          |
| `A`     | `@`    | `185.199.111.153`          |

Los cuatro registros `A` son los que hacen que `ctell.online` sin `www`
redirija al dominio con `www`. Hay que borrar los registros `A` que Hostinger
crea solos apuntando a su propio hosting, o el dominio seguiría resolviendo ahí.

### Cómo funciona

Pages sirve **archivos estáticos**: no puede ejecutar un servidor. Por eso el
build es una SPA y no usa SSR.

- `spa: { enabled: true }` en [vite.config.ts](vite.config.ts) genera
  `dist/client/_shell.html` en vez de un servidor nitro.
- El workflow copia ese shell a `index.html` y a **`404.html`**. Ese 404 es lo
  que hace funcionar el ruteo: Pages lo devuelve ante cualquier URL que no sea
  un archivo, y el router del cliente resuelve la ruta.
- `.nojekyll` evita que Pages ignore los archivos que empiezan con `_`.

Con el dominio propio el sitio vive en la **raíz**, así que `base` es `/` fijo
en [vite.config.ts](vite.config.ts). Si alguna vez volviera a servirse desde un
subdirectorio, hay que cambiar `base` **y** nada más: el router toma su
`basepath` de `import.meta.env.BASE_URL` ([src/router.tsx](src/router.tsx)) y
los assets de `public/` —que no pasan por el bundler— ya llevan ese prefijo a
mano.

> Perder el SSR no cuesta nada acá: el backend es ORDS y los datos van detrás
> de un token que en el servidor no existe, así que el SSR sólo aportaba el
> primer render.

### CORS contra ORDS

Por defecto ORDS **no manda `Access-Control-Allow-Origin`**, así que el
navegador bloquea cualquier llamada directa a `oracleapex.com` desde otro
origen. Este proyecto lo resuelve distinto en cada entorno:

| Entorno       | Cómo evita el bloqueo                                                                                                                                                                                                            |
| ------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `npm run dev` | Proxy de Vite: la app pide a la ruta relativa `/ords/ctell` (mismo origen que la página, sin chequeo de CORS) y Vite reenvía a APEX servidor contra servidor. Configurado en `server.proxy` de [vite.config.ts](vite.config.ts). |
| Producción    | CORS habilitado directo en ORDS: la app pega con URL absoluta a `https://oracleapex.com/ords/ctell`, y es ORDS quien manda `Access-Control-Allow-Origin` para `https://www.ctell.online`.                                        |

[src/lib/api.ts](src/lib/api.ts) elige entre las dos según
`import.meta.env.DEV`: relativa en dev, absoluta en producción.

> **`ORIGINS_ALLOWED` es POR MÓDULO, no a nivel de workspace.** La pantalla de
> APEX —_Administración del Workspace → RESTful Services → orígenes
> permitidos_— sugiere que es un ajuste global, y **no lo es**: habilitarlo en
> `auth` no lo propaga a `usuarios` ni a ningún módulo nuevo.
>
> Cada `db/<tabla>.sql` llama a `ORDS.SET_MODULE_ORIGINS_ALLOWED` dentro de su
> `PUBLICAR_ENDPOINTS`, como sentencia aparte del `DEFINE_MODULE` (pasarlo como
> parámetro de esa llamada falla con `PLS-00306`).
>
> Sin eso, ORDS rechaza la petición cross-origin **antes** de llegar al handler,
> con un "Service Unavailable" genérico que ni el `WHEN OTHERS` con `SQLERRM`
> captura — porque el PL/SQL nunca llega a ejecutarse. Costó varias vueltas
> diagnosticarlo la primera vez.

> **Un 500 se ve como un error de CORS.** Cuando un handler revienta, ORDS
> responde con una página de error que **no lleva** el header
> `Access-Control-Allow-Origin`, y el navegador reporta el bloqueo CORS
> ocultando la causa real. Si en la consola aparecen las dos cosas juntas —500 y
> "blocked by CORS policy"— el problema es el 500, no el CORS.
>
> Para ver el error de verdad hay que ejecutar el procedimiento a mano en APEX:
> el `WHEN OTHERS` manda el `SQLERRM` a `APEX_DEBUG`, que no se ve desde el
> navegador. Cada archivo de `db/` trae el bloque `DECLARE ... BEGIN` listo para
> eso en su encabezado.

> No hay proxy en producción. GitHub Pages sirve archivos estáticos sin
> servidor que reenvíe nada, así que la única forma de esquivar CORS ahí es
> que el propio ORDS lo habilite. Sin ese origen cargado en APEX, el navegador
> bloquea la respuesta igual que bloquearía cualquier otra llamada cross-origin.

> El proyecto usó antes un Worker de Cloudflare como proxy delante del
> dominio, pero requería que `ctell.online` estuviera administrado por
> Cloudflare (nameservers apuntados desde Hostinger) — una dependencia externa
> de más. Se reemplazó por CORS directo en ORDS, que no depende de terceros.

### Workflows

| Archivo                                                | Cuándo corre           | Qué hace                 |
| ------------------------------------------------------ | ---------------------- | ------------------------ |
| [ci.yml](.github/workflows/ci.yml)                     | push y PR a `main`     | typecheck + lint + build |
| [deploy-pages.yml](.github/workflows/deploy-pages.yml) | push a `main` o manual | build SPA + publica      |

También podés desplegar a mano desde la pestaña **Actions** →
_Deploy to GitHub Pages_ → _Run workflow_.

**No hacen falta secrets:** el workflow usa el `GITHUB_TOKEN` que Actions provee
solo. Lo único que se carga a mano son las variables de Cloudinary, y van como
**Variables** —no Secrets—: _Settings → Secrets and variables → Actions →
Variables_, con los mismos nombres que en `.env.local`. Si faltan, el build sale
igual y la pantalla de reportes ofrece pegar la URL a mano.

### Probar el build de Pages en local

```sh
npm run build
npx serve dist/client
```

## Convenciones

Antes de escribir código nuevo, leé la
[Guía de implementación](docs/GUIA-IMPLEMENTACION.md): explica cómo agregar una
tabla nueva de punta a punta — paquete PL/SQL, endpoints ORDS, cliente HTTP,
página y formulario — siguiendo los patrones del proyecto.

> **Claude Code: agentes y skills del repo.** `.claude/agents/` tiene diez
> especialistas (backend, frontend, base de datos, API, UX/UI, QA, seguridad,
> revisión, DevOps, documentación) y `.claude/skills/` los procesos de la casa
> (`modulo-nuevo`, `backend-ords`, `frontend-sitio`, `validar-cambios`,
> `diagnosticar-error`, …). Repiten reglas de este README y de las guías: si una
> regla cambia, se actualizan en el mismo cambio. Cuándo delegar y con qué
> modelo está en la _Política de optimización de consumo_ de
> [CLAUDE.md](CLAUDE.md): por defecto, la sesión principal resuelve directo.

> **Una pantalla nueva también se documenta.** El
> [Manual de uso](docs/MANUAL-DE-USO.md) tiene una ficha por pantalla, ordenada
> con la jerarquía del menú (módulo › sección › pantalla), y **vive en tres
> lugares a la vez**: ese `.md`, la pantalla `/ayuda`
> ([`_auth.ayuda.tsx`](src/routes/_auth.ayuda.tsx), escrita en JSX) y el resumen
> público [`public/manual.html`](public/manual.html) que enlaza el login. Son
> copias deliberadas —renderizar el markdown pediría sumar `react-markdown` al
> bundle, y el HTML suelto no puede importar nada del proyecto—, así que **una
> regla que cambia se actualiza en los tres**. El HTML es un resumen: sólo
> cambia si lo afectado está ahí.

Las que más se olvidan:

**Ninguna consulta cruza empresas.** El `LISTAR` de una tabla por empresa
devuelve **400 si falta `idEmpresa`** —el "si no la mandan, todas" es una fuga
que no da error, sólo filas de más— y en el frontend `empresa.id` va en la
`queryKey` de toda consulta que lo mande, o al cambiar de empresa se sirve la
caché de la anterior. Las tablas de cruce y de detalle **no llevan la columna**:
se filtran con un `JOIN` contra el padre. `npm run lint` chequea las dos formas.
Ver [Aislamiento por empresa](#aislamiento-por-empresa).

**Los totales se derivan, no se guardan.** Ni `VENTAS_CABECERAS` ni
`FACTURAS_COMPRAS_CAB` tienen columnas de monto: total, IVA, cobrado y saldo
salen de sumar el detalle en cada consulta. Guardarlos permitiría que la cabecera
diga 500.000 mientras sus líneas suman 480.000.

**El precio incluye IVA.** Se desglosa (`gravado = neto / 1,1`, `iva = neto −
gravado`), nunca se suma. Sumarlo cobra el impuesto dos veces.
Ver [Columnas calculadas](docs/GUIA-IMPLEMENTACION.md#34-columnas-calculadas-lo-que-no-se-guarda).

**Todo monto pasa por `lib/moneda.ts`.** `<InputMoneda>` para cargar,
`numeroMoneda()` para parsear, `formatearMoneda()` para mostrar. Nunca
`Number(texto)`: `Number("34.200")` da **34,2** y guarda un importe mil veces
menor sin ningún error a la vista.
Ver [Montos](docs/GUIA-FRONTEND.md#721-montos-inputmoneda-y-libmonedats).

**Una FK se puede crear desde el formulario que la usa.** `SelectorModal` acepta
una prop `alta`: un "+" al lado del campo, y un "Crear «…»" cuando la búsqueda
no encuentra nada. Se crea, queda elegida y se sigue cargando. Sin eso, que
falte una marca obliga a descartar el artículo a medio llenar, ir a /marcas y
empezar de nuevo. **Pide un solo campo**, así que sirve para un catálogo simple
—marca, categoría— y no para uno con varios datos obligatorios, que quedaría a
medio llenar.
Ver [Crear la opción que falta](docs/GUIA-FRONTEND.md#crear-la-opción-que-falta-sin-salir-del-formulario).

**Lo que una operación movió, su baja lo revierte — o se rechaza con 409.**
La regla sigue en pie para la plata: una venta con cobros y una compra con pagos
no se borran. Para el stock está **suspendida**, porque hoy ninguna transacción
lo mueve.
Ver [Transacciones que mueven stock o plata](docs/GUIA-IMPLEMENTACION.md#36-transacciones-que-mueven-stock-o-plata).

### Los errores de PL/SQL que ya se cometieron

`PLS-00231` (helper privado del body usado dentro de un `INSERT`/`UPDATE`),
`PLS-00684` (`RETURNING CLOB` en una asignación suelta), `ORA-00932` (una
función aplicada a una columna `LONG`, o un `SELECT DISTINCT` sobre un CLOB),
`ORA-00942` (un nombre de tabla mal escrito, que deja el paquete `INVALID` y da
un 500 mudo) y `ORA-02290` (envolver `ORDS.DEFINE_PARAMETER` en un helper: el
paquete compila y la publicación muere en el primer parámetro, dejando el módulo
**sin ningún endpoint**). Salen del estilo normal del código de acá, así que
conviene reconocerlos:
[Trampas de PL/SQL](docs/GUIA-IMPLEMENTACION.md#37-trampas-de-plsql-que-se-repiten).

### Después de tocar `db/`

**Mirá la salida, no alcanza con ejecutar.** Cada archivo termina con un bloque
de verificación que consulta `USER_OBJECTS` y `USER_ERRORS` para su paquete. Si
dice `INVALID`, el endpoint va a devolver un **500 sin ningún mensaje útil**: el
`WHEN OTHERS` no captura un error de compilación, porque el PL/SQL nunca llega a
ejecutarse.

```sql
SELECT OBJECT_TYPE, STATUS FROM USER_OBJECTS WHERE OBJECT_NAME = 'PKG_IVA';
SELECT LINE, POSITION, TEXT FROM USER_ERRORS WHERE NAME = 'PKG_IVA' ORDER BY SEQUENCE;
```

Así se descubrió que `db/iva.sql` escribía `FACTURAS_COMPRA_DET` en vez de
`FACTURAS_COMPRAS_DET`: el paquete quedó `INVALID` desde que se ejecutó y nadie
miró la salida. Ver
[los errores de PL/SQL](docs/GUIA-IMPLEMENTACION.md#37-trampas-de-plsql-que-se-repiten).
