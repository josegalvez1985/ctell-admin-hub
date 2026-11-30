# Manual de uso — Ctell Admin Hub

Guía para quien **usa** el sistema, no para quien lo programa.

Está ordenada con **la misma jerarquía que el menú**, en tres niveles:

```
Módulo          →  Ventas
  Sección       →    Operaciones
    Pantalla    →      Cobros
```

Así, quien busca ayuda de una pantalla la encuentra donde la abre. Las tres
secciones son siempre las mismas:

| Sección          | Qué agrupa                                                          |
| ---------------- | ------------------------------------------------------------------- |
| **Definiciones** | Lo que se carga una vez y después se elige desde otras pantallas.   |
| **Operaciones**  | El trabajo de todos los días: lo que se registra a medida que pasa. |
| **Reportes**     | Consultas que no modifican nada. Se miran y se exportan.            |

Si buscás cómo agregar una tabla o una pantalla nueva, eso está en
[GUIA-IMPLEMENTACION.md](GUIA-IMPLEMENTACION.md) y [GUIA-FRONTEND.md](GUIA-FRONTEND.md).

**Dirección del sistema:** https://www.ctell.online

> ### ⚠️ Este contenido vive en tres lugares
>
> | Dónde                                                         | Qué es                        | Quién lo ve                    |
> | ------------------------------------------------------------- | ----------------------------- | ------------------------------ |
> | Este archivo                                                  | La fuente completa            | Quien mantiene el sistema      |
> | [`src/routes/_auth.ayuda.tsx`](../src/routes/_auth.ayuda.tsx) | La pantalla **Ayuda**, en JSX | Cualquier usuario con sesión   |
> | [`public/manual.html`](../public/manual.html)                 | Versión pública **resumida**  | Cualquiera, sin iniciar sesión |
>
> Son copias deliberadas: renderizar este markdown en la app pediría sumar
> `react-markdown` al bundle para una pantalla que se abre poco, y el HTML
> suelto no puede importar nada del proyecto.
>
> **Si cambia una regla del sistema, hay que actualizar los tres.** El HTML
> público es un resumen, así que sólo cambia si lo afectado está ahí.
>
> **El asistente con IA lee este mismo archivo** (`src/lib/asistente.ts`, desde
> "Primeros pasos" hasta antes del anexo), así que lo que se documente acá lo
> sabe con el deploy. Por eso, fuera del anexo, **ni nombres de tablas ni de
> archivos**: el asistente tiene prohibido contarlos, y tenerlos a mano sólo le
> complica cumplirlo.

> **El menú de cada persona depende de sus permisos.** Este manual describe
> todas las pantallas; puede que un usuario no vea algunas.

---

## Índice

**Generales**

- [Primeros pasos](#primeros-pasos)
- [Preguntas frecuentes](#preguntas-frecuentes)

**Módulos**

| Módulo                                       | Definiciones                                                                                                         | Operaciones                                                               | Reportes                                                      |
| -------------------------------------------- | -------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- | ------------------------------------------------------------- |
| [Ventas](#módulo-ventas)                     | —                                                                                                                    | Punto de venta · Ventas · Cobros                                          | —                                                             |
| [Compras](#módulo-compras)                   | —                                                                                                                    | Facturas de compras · Pagos                                               | —                                                             |
| [Stock](#módulo-stock)                       | Artículos · Ubicaciones de artículos · Ubicaciones · Vehículos · Repuestos por vehículo                              | Inventarios · Cierre de inventarios                                       | Existencias · Reporte de inventarios · Reporte de ubicaciones |
| [Tesorería](#módulo-tesorería)               | Bancos · Cuentas bancarias · Canales de pago · Condiciones de pago · Monedas · Listas de descuentos                  | —                                                                         | —                                                             |
| [Recursos humanos](#módulo-recursos-humanos) | Profesores · Instituciones · Manuales                                                                                | Reportes de actividades · Justificaciones de ausencia · Ficha de traspaso | Asistencias                                                   |
| [Base](#módulo-base)                         | Empresas · Sucursales · Personas · Categorías · Marcas · Unidades · IVA · Talonarios · Países · Códigos equivalentes | —                                                                         | —                                                             |
| [Administración](#módulo-administración)     | Usuarios · Módulos y Páginas · Permisos                                                                              | Notificaciones                                                            | —                                                             |
| [Configuración](#módulo-configuración)       | Configuración · Ayuda                                                                                                | —                                                                         | Dashboard                                                     |

---

## Primeros pasos

### Entrar al sistema

Se entra con **usuario y contraseña**, y además hay que **elegir la empresa** con
la que se va a trabajar. La empresa es obligatoria: casi todo lo que se ve
después depende de ella.

Si los datos están mal, el sistema dice sólo _"Usuario o contraseña
incorrectos"_, sin aclarar cuál de los dos falló. Es a propósito: si dijera "ese
usuario no existe", cualquiera podría ir probando nombres para averiguar qué
cuentas son válidas.

> **La sesión dura 8 horas.** Pasado ese tiempo el sistema te devuelve al login,
> aunque estés trabajando. No es un error: guardá antes de irte a almorzar.

### Si olvidaste tu contraseña

En el login hay un enlace de recuperación. Pide **tu usuario y tu correo**, y los
dos tienen que coincidir con los cargados en tu cuenta. Si coinciden, te llega
una contraseña provisoria por mail: entrá con ella y cambiala enseguida.

> **El sistema siempre responde lo mismo**, coincidan o no los datos. No te
> confirma si acertaste — es la misma protección que en el login.
>
> Por eso, **si no te llega nada**, puede ser por cuatro motivos que se ven
> igual: escribiste mal el usuario, escribiste mal el correo, tu cuenta no tiene
> correo cargado, o está inactiva. En cualquiera de esos casos, pedile a un
> administrador que te **establezca** una contraseña.

### Empresa y sucursal activas

Arriba, en la barra superior. No son un adorno: **filtran todo lo que ves**. La
empresa se cambia desde la barra; la sucursal importa sobre todo en stock.

> **Si una pantalla aparece vacía y no debería**, esto es lo primero a revisar.
> El caso típico: cargaste algo en la sucursal Central y lo estás buscando parado
> en Depósito.

### Instalar como aplicación

El sistema se puede instalar en el celular o la computadora y queda con su ícono,
como cualquier app. Al entrar aparece solo el aviso que lo ofrece.

### El asistente

El botón redondo con destellos, abajo a la derecha, abre un chat que explica cómo
se usa el sistema y responde preguntas sobre los datos de la empresa activa.

**Si el botón te tapa algo, arrastralo** —con el mouse o con el dedo— a cualquier
lugar de la pantalla. Queda donde lo dejaste, también al cambiar de pantalla, en
ese celular o esa computadora. Tocarlo sin arrastrar lo abre como siempre.

---

# Módulo: Ventas

La caja, los comprobantes emitidos y la plata que entra.

## Operaciones

_El trabajo de todos los días: lo que se registra a medida que pasa._

### Punto de venta

`/punto-venta` — la caja: se arma el carrito y se cobra.

**Cómo se usa.** Se buscan los artículos, se arma el carrito y se guarda. Al
guardar se abre el modal de cobro, donde se registra cómo paga el cliente.

> **El precio que cargás ya incluye el IVA**, como se factura en Paraguay. Si la
> etiqueta dice 11.000, ponés 11.000 — no 10.000 más impuesto. El sistema
> desglosa solo cuánto es gravado y cuánto es IVA.

**Detalles:**

- **La lista de descuentos es opcional.** Sin lista se usa el precio de etiqueta
  y 0% de descuento.
- Según el **canal de pago**, se pide la cuenta bancaria receptora. Eso depende
  de cómo esté configurado el canal, no de su nombre.
- La venta se registra en la **sucursal activa**.

> **Hoy se puede vender sin existencia.** El sistema no te frena si el artículo
> está en cero. Ver [Stock](#módulo-stock).

### Ventas

`/ventas` — los comprobantes ya emitidos: se consultan y se eliminan.

**Cómo se usa.** Se consulta el detalle de cada venta emitida y, si hace falta,
se elimina. **No se edita**: una venta emitida no se corrige. Si está mal, se
elimina y se hace de nuevo.

> **Una venta con cobros registrados no se puede borrar.** Primero hay que
> eliminar sus cobros. El sistema lo avisa en vez de dejar plata cobrada contra
> una venta que ya no existe.

> **Borrar una venta no repone stock.** Ver [Stock](#módulo-stock).

### Cobros

`/cobros` — la plata que entra por cada venta, con su historial.

**Cómo se usa.** Se elige la venta, se registra el cobro y queda el historial. Se
puede cobrar en varias veces.

**Reglas:**

- **El monto se valida contra el saldo:** no se puede cobrar más de lo que se
  debe.
- Según el canal de pago, el sistema **pide la cuenta receptora**. Un canal sin
  el indicador de banco se trata como efectivo.
- **Borrar un cobro devuelve el saldo** a la venta.

---

---

# Módulo: Compras

Las facturas de proveedores y lo que se les paga.

## Operaciones

_El trabajo de todos los días: lo que se registra a medida que pasa._

### Facturas de compras

`/facturas-compras` — las facturas que emiten los proveedores.

**Cómo se usa.** Se carga la factura con su detalle de artículos. Funciona igual
que una venta, pero al revés: el IVA se desglosa del mismo modo y los totales se
calculan del detalle.

> **Una factura con pagos no se elimina.** Primero hay que borrar sus pagos.

> **Hoy una compra no ingresa stock.** Ver [Stock](#módulo-stock).

### Pagos

`/pagos` — lo que se le paga a cada proveedor. Espejo de Cobros.

**Cómo se usa.** Es el espejo exacto de Cobros, con la plata saliendo: se elige
la factura, se registra el pago y queda el historial.

**Reglas:**

- El monto se valida contra el saldo pendiente.
- Según el canal, se pide la cuenta desde la que sale la plata.
- Borrar un pago devuelve el saldo a la factura.

---

---

# Módulo: Stock

Qué hay en cada depósito, y el conteo físico que lo corrige.

> **Cómo se mueve la existencia.** Hay **una sola cantidad por artículo y
> sucursal**. Vender la descuenta, comprar la suma, y borrar una venta o una
> compra lo revierte. El **cierre de un conteo físico** la corrige contra lo que
> se encontró en los estantes.

## Definiciones

_Lo que se carga una vez y después se elige desde otras pantallas._

### Artículos

`/articulos` — el catálogo de productos.

**Cómo se usa.** Alta, edición y baja de los productos, con su precio, categoría,
marca y unidad.

**Filtrar.** Categoría y marca se filtran desde el **encabezado de su columna**.
La ubicación no, y hay una razón: un artículo puede estar en varios estantes a la
vez, así que no hay una columna que la muestre. Se filtra con el selector que
está al lado del buscador.

> **El selector de ubicación sólo ofrece estantes con artículos**, y de la
> sucursal activa. En un depósito con la grilla entera cargada la mayoría están
> vacíos, y ofrecerlos sería ofrecer búsquedas que ya se sabe que no devuelven
> nada.

**La foto.** Se carga desde la ficha del artículo (al editarlo). Desde el
celular, **Sacar foto** abre la cámara directo; **Elegir** busca una que ya
esté en el teléfono o la computadora. La foto se achica sola antes de subirse,
así que no importa que sea pesada. **Tocando la foto se ve en grande.**
**Quitar** la deja sin imagen.

> **Cambiar o quitar la foto borra la anterior del servidor de imágenes**, y
> eliminar el artículo se lleva la suya. No se puede deshacer.

### Ubicaciones de artículos

`/articulos-ubicaciones` — en qué estante está cada artículo.

Es un cruce entre artículos y estantes: **un artículo puede estar en varios
lugares** a la vez, y por eso no es un campo de la ficha del artículo sino una
pantalla propia.

### Ubicaciones

`/ubicaciones` — los estantes del depósito.

Alta y baja de los estantes o lugares del depósito. Son los que después se
asignan a los artículos y los que ofrece el filtro por estante al contar.

### Vehículos

`/vehiculos` — cada vehículo con los repuestos que lleva.

**Cómo se usa.** **Nuevo vehículo** pide el nombre, el **nro. de chasis**
(opcional: el código corto del modelo, como `NZZ`, que se guarda en mayúsculas) y,
si se quiere, sus repuestos: **Agregar línea** suma una fila con el código y la descripción. Las
líneas sin código no se cargan. También se puede crear sólo el nombre y cargar
los repuestos después.

El botón de la llave de cada fila abre sus repuestos, y al lado de cada código
dice **con qué artículo del catálogo coincide**: es la forma de saber qué de lo
que lleva ese vehículo tenemos.

**Los dos filtros.**

- **El buscador** mira el nombre, el chasis y también los códigos de sus repuestos, a medias:
  escribir `W-71` trae los vehículos con el W-712, el W-713…
- **"Lleva el repuesto"** deja sólo los vehículos que llevan **ese código
  exacto**. Es lo que contesta "este repuesto, ¿a qué vehículos va?".

Desde los repuestos de un vehículo, el **auto** de cada fila hace el camino
inverso: cierra la ventana y deja la lista filtrada por ese código, con todos los
vehículos que lo llevan.

> **Editar un vehículo cambia el nombre y el chasis** (dejar el chasis vacío lo
> borra). Los repuestos se agregan, se
> corrigen y se borran de a uno desde el botón de repuestos.

> **No puede haber dos vehículos con el mismo nombre** en la empresa, sin
> importar mayúsculas: los repuestos quedarían repartidos entre los dos y no se
> sabría en cuál buscar. Si ya existe, se le agregan los repuestos a ése.

> **Un código repetido en el alta frena el alta entera**, y el aviso dice en qué
> líneas está. No se crea el vehículo a medias.

> **"Sin repuestos" no es un error**: es un vehículo creado sólo con el nombre.
> Se marca porque suele ser una carga que quedó a medias.

Eliminar un vehículo se lleva sus repuestos. Los artículos del catálogo no se
tocan.

### Repuestos por vehículo

`/vehiculo-partes` — los repuestos de todos los vehículos juntos, con los dos
sentidos de la relación como filtros.

**Cómo se usa.** Arriba hay dos filtros:

- **Vehículo → sus repuestos**: se elige un vehículo y se ven los repuestos que
  lleva.
- **Repuesto → los vehículos que lo llevan**: se escribe el código exacto y se
  ven todos los vehículos que lo tienen, uno por fila.

Y se salta de uno al otro desde la fila: el **auto** muestra los vehículos que
llevan ese código, y la **llave** muestra todo lo que lleva ese vehículo. Cada
salto limpia el otro filtro. Sin ningún filtro, el buscador mira código,
descripción y vehículo a la vez.

Desde acá también se agregan, se corrigen y se borran repuestos, de a uno.

**La columna "En el catálogo".** Cruza el código contra los **códigos
equivalentes** y el **código del fabricante** de los artículos:

- el nombre del artículo, si coincide con uno;
- "N artículos", si coincide con varios — el mismo código puede estar en dos
  artículos a propósito, y elegir cuál es del vendedor;
- **Sin artículo**, si no coincide con ninguno.

> **"Sin artículo" no siempre es que no lo vendemos.** Puede ser que el artículo
> exista pero no tenga cargado ese código: se agrega en sus códigos
> equivalentes (desde la ficha del artículo) y el repuesto pasa a encontrarlo.

> **El código se guarda en mayúsculas.** `w-712` y `W-712` son el mismo
> repuesto: así se cruza contra los artículos, y así encuentra el filtro por
> código lo que se escribió en minúscula. Un código que ya está en ese vehículo
> se rechaza.

> **Un repuesto no se cambia de vehículo.** Si quedó en el equivocado, se borra
> y se carga en el correcto.

---

## Operaciones

_El trabajo de todos los días: lo que se registra a medida que pasa._

### Inventarios

`/inventarios` — la carga del conteo físico de la sucursal activa.

**Cómo se usa.** Se cuenta lo que hay en el depósito y se anota, artículo por
artículo. El diálogo de alta ofrece completar la ficha del artículo si le falta
marca o categoría, y hay un filtro por estante para contar mientras se recorre el
depósito.

**Se cuenta por ubicación.** Un artículo puede estar en varios estantes, y en
cada uno se anota cuánto había. Al elegir el artículo aparecen sus ubicaciones
de esta sucursal, cada una con la cantidad en blanco; se pueden agregar otras con
**Agregar ubicación**, o crear un estante nuevo desde el mismo selector. Lo
contado es **la suma** de todas, y es lo que se compara con el sistema.

- **Hace falta al menos una ubicación.** Un número sin el lugar donde se lo
  encontró no sirve para ir a buscarlo después.
- **Una cantidad en blanco es un estante que todavía no se contó**, no un cero.
  El conteo se puede guardar así, pero no cerrar. Si el estante estaba vacío,
  cargá **0**.
- **Si lo contaste en un estante donde no estaba asignado, queda asignado** ahí
  al guardar.
- **Si un estante asignado dio 0, la asignación no se borra**: puede ser su lugar
  cuando se reponga. Si ya no va ahí, se quita desde **Ubicaciones de
  artículos**.

> **Esto no lleva el stock por estante.** La existencia sigue siendo una por
> artículo y sucursal: una venta no dice de qué estante sale. Lo que queda
> guardado es dónde estaban las unidades **el día del conteo**.
>
> Los conteos cargados antes de este cambio no tienen ubicaciones. Si alguno
> sigue abierto, aparece marcado **"Falta la ubicación"**: hay que editarlo y
> elegir el estante antes de poder cerrarlo.

**Los estados:**

| Estado      | Qué se puede hacer                   |
| ----------- | ------------------------------------ |
| **Abierto** | Editarlo, anularlo o eliminarlo      |
| **Cerrado** | Sólo mirarlo — ya se aplicó al stock |
| **Anulado** | Sólo mirarlo — se descartó           |

> **Desde esta pantalla no se cierra un conteo, y es a propósito.** Contar y
> aplicar son dos actos distintos: el conteo se corrige las veces que haga falta,
> pero **aplicarlo cambia el stock y no se deshace**. Se cierra desde
> [Cierre de inventarios](#cierre-de-inventarios). Anular sí está acá, porque no
> toca el stock.

**Eliminar y anular no son lo mismo:**

- **Eliminar** es para el borrador que se cargó por error.
- **Anular** es para el conteo que se hizo de verdad y se decide no aplicar. Deja
  la constancia de que alguien fue al depósito.

> **Cargá el conteo parado frente al estante**, desde el celular. Al guardar las
> cantidades, el sistema anota cuánto decía la existencia en ese momento, y el
> cierre ajusta contra ese número. Si se anota en papel y se carga horas
> después, lo que se vendió en el medio queda mezclado en la diferencia.

### Cierre de inventarios

`/inventarios-cierre` — aplica los conteos abiertos de la sucursal activa a su
existencia.

**Cómo se usa.** La pantalla muestra los conteos abiertos. Se tildan los que se
quieren aplicar (o todos los visibles, con el tilde del encabezado) y se toca
**Cerrar**. Antes de aplicar, una confirmación repite cuántos son y cuántas
unidades entran y salen. **No se puede deshacer**: para corregir un conteo
cerrado hay que cargar otro.

**Las columnas:**

| Columna               | Qué es                                                                |
| --------------------- | --------------------------------------------------------------------- |
| **Contado**           | La suma de lo contado en todas las ubicaciones                        |
| **Sistema al contar** | Lo que decía la existencia cuando se guardó el conteo                 |
| **Diferencia**        | Contado menos sistema: lo que el cierre va a sumar o restar           |
| **Queda en**          | La existencia de ahora más la diferencia: lo que va a decir al cerrar |

> **"Queda en" no siempre es igual a lo contado, y está bien.** Si desde que se
> contó se vendieron 3 unidades, el cierre las respeta: se aplica la diferencia
> que encontró el conteo, no se pisa la existencia con el número contado. La
> fila lo avisa debajo ("−3 desde el conteo").

**Filtros:** Listos (los que se pueden cerrar), Listos con diferencia,
Incompletos y Todos, más el buscador.

- **Un conteo incompleto no se puede tildar.** Es uno sin ubicación cargada o con
  algún estante en blanco. Se completa en [Inventarios](#inventarios) y vuelve
  a aparecer como listo.
- **Si alguno no se pudo cerrar** —por ejemplo, porque otra persona lo anuló
  mientras tanto—, los demás se cierran igual y un aviso dice cuántos quedaron
  sin cerrar. Esos siguen en la lista.
- **Es una página aparte para poder darle acceso sólo a quien corresponda**
  desde Permisos: quien cuenta no tiene por qué ser quien aplica.

## Reportes

_Consultas que no modifican nada. Se miran y se exportan._

### Existencias

`/existencias` — cuánto hay de cada artículo, por sucursal. Sólo consulta.

**Cómo se usa.** Es una **consulta**: no se da de alta ni se edita nada. Se
exporta a Excel y PDF, y lo que sale en el archivo es exactamente lo que ves en
pantalla — trae el catálogo entero, no sólo la página visible.

### Reporte de inventarios

`/inventarios-reporte` — los conteos por período, con exportación. Sólo consulta.

**Cómo se usa.** Los conteos de la sucursal activa por período. No da de alta, no
edita, no cierra.

**Filtros:** fechas (desde/hasta, con atajos), estado y diferencia (con o sin).

Se exporta a Excel y PDF, con exactamente lo que se ve en pantalla.

### Reporte de ubicaciones

`/articulos-ubicaciones-reporte` — qué hay en cada estante, y qué no tiene
ninguno. Sólo consulta.

**Cómo se usa.** Los artículos de cada ubicación de la **sucursal activa**, en el
orden en que se recorre el depósito (zona, estante, nivel), y al final los que no
tienen ninguna. Arriba se elige qué mostrar: **Todos**, **Con ubicación** o
**Sin ubicación**.

- Un artículo que está en varios estantes sale **una vez por cada uno**.
- Los números de arriba (ubicaciones ocupadas, artículos ubicados, sin ubicación)
  son de la sucursal entera, no de lo filtrado. Tocar **Sin ubicación** muestra
  esos artículos.
- Zona, categoría y marca se filtran desde el encabezado de su columna.

> **Qué cuenta como "sin ubicación":** sólo los artículos **activos** que no son
> **gasto**. Un flete o un honorario no van en un estante, y un artículo dado de
> baja no se va a ubicar. Los que sí tienen ubicación salen siempre, aunque estén
> inactivos.

Se exporta a Excel y PDF, con exactamente lo que se ve en pantalla.

---

# Módulo: Tesorería

Dónde entra y sale la plata, y con qué medios.

## Definiciones

_Lo que se carga una vez y después se elige desde otras pantallas._

### Bancos

`/bancos` — los bancos con los que se opera.

Alta y baja de los bancos. Son los que después se eligen al crear una cuenta
bancaria.

### Cuentas bancarias

`/cuentas-bancarias` — las cuentas donde entra y sale la plata.

Las cuentas de la empresa, con su banco y su moneda. Son las que el sistema
ofrece al cobrar o pagar con un canal que requiere banco.

> **Los montos se escriben con separador de miles.** El campo lo va formateando
> mientras escribís: no hace falta poner los puntos.

### Canales de pago

`/canales-pagos` — efectivo, transferencia, tarjeta…

Los medios con los que se cobra y se paga.

> **El indicador de banco es el que decide si se pide la cuenta.** Al cobrar con
> un canal que lo tenga marcado, el sistema pide la cuenta receptora. Un canal
> **sin** ese indicador se trata como efectivo. No depende del nombre del canal:
> hay que marcarlo.

### Condiciones de pago

`/condiciones-pago` — contado, crédito a 30 días…

Las formas de pago acordadas, que después se eligen en una venta o compra.

### Monedas

`/monedas` — las monedas y su detalle de billetes.

Las monedas con las que se opera. Cada una lleva su detalle de billetes y
monedas, que se carga desde la misma fila.

### Listas de descuentos

`/listas-descuentos` — listas de precios con descuento.

Las listas que se pueden elegir en el punto de venta. Son opcionales: sin lista,
se usa el precio de etiqueta y 0% de descuento.

---

---

# Módulo: Recursos humanos

Profesores, sus marcaciones, sus reportes de clase y sus ausencias.

> **Este módulo trabaja junto con la app del profesor**, que es un sistema
> aparte. Algunas cosas se cargan allá y acá sólo se resuelven.

## Definiciones

_Lo que se carga una vez y después se elige desde otras pantallas._

### Profesores

`/profesores` — el padrón de profesores, con su foto.

Alta, edición y baja de los profesores. Cada uno lleva su foto y su cédula.

**La foto** se carga tocando el cuadro de la izquierda de cada profesor: se
elige de la galería o se saca con la cámara. Desde ese mismo lugar se cambia, o
se borra con **Quitar foto**. Una foto quitada no se recupera: hay que volver a
subirla.

> **La cédula es única en todo el sistema.** Un profesor pertenece a una sola
> empresa, y eso es lo que define en qué empresa se ven sus marcaciones y sus
> ausencias.

### Instituciones

`/instituciones` — los colegios donde dan clase.

Alta y baja de las instituciones, con sus datos de contacto.

### Manuales

`/manuales` — los manuales en PDF, por institución y grado.

**Cómo se usa.** **El alta no lleva el PDF.** Primero se crea la fila con su
institución y grado, y después se sube el archivo desde la misma fila.

> **Un manual sin archivo es un estado normal, no un error.** La fila lo muestra
> con su cartel y un aviso arriba cuenta cuántos hay pendientes. El enlace al PDF
> aparece **sólo si el archivo está subido**: mandarte a una pestaña con un error
> sería peor que no ofrecerlo.

**Detalles:**

- **No hay baja lógica:** se elimina o no existe. Y al eliminarlo **se va también
  el PDF**.
- Sólo se aceptan archivos PDF, de hasta 20 MB.
- El PDF se abre en el visor del navegador, desde donde se imprime.

---

## Operaciones

_El trabajo de todos los días: lo que se registra a medida que pasa._

### Reportes de actividades

`/reportes-actividades` — la bitácora de clases: qué se hizo cada día, con fotos.

**Cómo se usa.** Se ve como una **línea de tiempo por mes**, no como una tabla.
Cada día con clase muestra su reporte, y se le cargan fotos.

> **Un reporte se escribe sobre una marcación.** No se elige profesor,
> institución ni fecha: salen de la marcación. Por eso **no se puede reportar un
> día que no se marcó** — si falta la marcación, primero se carga en Asistencias.
>
> Los días marcados **sin reporte** aparecen en la misma línea de tiempo, como
> tarjetas punteadas, con el botón para escribirlo. Así el hueco se ve donde
> está.

**Las fotos:**

- El **pie de foto se escribe en el visor**, con la foto a la vista — se pueden
  subir cinco de una y describirlas después.
- Cada foto se descarga con un **nombre que la explica** (fecha, hora, profesor,
  institución y posición), porque fuera del sistema una `IMG_0001.jpg` en
  Descargas no le dice nada a nadie.
- El combo de institución **depende del profesor elegido**: ofrece sólo donde ese
  profesor marcó ese mes.

> **Borrar una foto la borra también del servidor de imágenes**, y no se puede
> deshacer. Lo mismo al borrar un reporte entero: se lleva todas sus fotos.

### Justificaciones de ausencia

`/justificaciones-ausencia` — la bandeja de solicitudes que mandaron los
profesores.

> **Acá no se dan de alta ni se borran, y no es un olvido.** Las cargan los
> profesores desde su app. Una justificación es un documento que mandó una
> persona: poder crearla acá dejaría cargar una ausencia a nombre de quien nunca
> la pidió, y poder borrarla eliminaría la única constancia de una que sí.

**Cómo se usa.** Lo que se hace acá es **resolverlas**: poner el estado, asignar
un suplente y dejar observaciones. Arriba hay un aviso con cuántas quedan
pendientes, con un botón que deja el filtro puesto.

**Detalles:**

- **Todos los filtros son del servidor** —estado, profesor, institución, fechas y
  búsqueda— y por eso están en un panel, no en cada columna.
- **Quién recibió la solicitud no se carga:** lo registra el sistema con el
  usuario que la gestionó, la primera vez. Después no se pisa — corregir una
  observación seis meses más tarde no mueve esa fecha.
- El **archivo adjunto** se ofrece sólo si es un enlace seguro. Si adjuntó algo
  que no se puede abrir, se avisa en vez de esconderlo.

### Ficha de traspaso de clase

**Se abre desde la justificación de ausencia**, con su botón. No tiene pantalla
propia ni entrada en el menú: una ficha existe por y para una ausencia concreta,
así que se entra por la solicitud que la motivó. Al cerrarla volvés a resolver la
solicitud, que es lo que estabas haciendo.

**Qué lleva.** Lo que necesita el suplente: por dónde entra, con quién se
presenta, qué materiales lleva, y grado por grado qué tema toca y a qué hora.

**Reglas:**

- Hay **una ficha por ausencia**. Una de varios días lleva una sola, fechada el
  primer día.
- Se puede guardar **sin los grados cargados**, para completar los horarios
  después. El sistema avisa que así todavía no le sirve al suplente.
- Se puede preparar **sin suplente asignado** — se avisa, pero no se impide.
- **Imprimir se ofrece sólo con la ficha guardada:** imprimir un formulario a
  medio llenar sacaría un papel que no es el que se va a entregar.

## Reportes

_Consultas que no modifican nada. Se miran y se exportan._

### Asistencias

`/asistencias` — las marcaciones de entrada y salida, con su planilla para
firmar.

**Las dos vistas:**

- **Planilla** — la que se imprime y se firma.
- **Detalle** — para revisar y corregir.

Tocando un día se abre el detalle de sus marcaciones, donde se editan, se borran
o se agrega una a mano. Los combos de año y mes ofrecen sólo períodos con datos.

> **Una planilla es de UNA persona.** Si en la institución marcaron tres
> profesores, vas a ver tres grillas apiladas, no una sola mezclada. En un papel
> que se firma, un día con dos entradas no puede dejar la duda de si fue alguien
> que entró y salió dos veces o dos personas distintas.

**La hora cátedra y el precio** se cargan **por profesor**, en el encabezado de
cada planilla: no todos dan cátedras de la misma duración —45 minutos en un
colegio, 60 en otro— ni cobran lo mismo. **Estos valores no se guardan**: se
escriben cada vez que se genera la planilla.

Al pie va **Actividad extra**, en blanco para completar a mano, y el resumen con
el desglose del IVA. Con varios profesores hay un cuadro consolidado al final.

> **Se exporta sólo a Excel.** El PDF se retiró.

---

# Módulo: Base

Los catálogos que alimentan al resto del sistema.

## Definiciones

_Lo que se carga una vez y después se elige desde otras pantallas._

### Empresas

`/empresas` — las empresas del sistema, con su logo.

La que está activa se elige al iniciar sesión y se cambia desde la barra
superior. El **logo** se sube desde la fila y aparece en los PDF que se exportan.

### Sucursales

`/sucursales` — las sucursales de la empresa activa.

La sucursal elegida en la barra superior es la que filtra el stock, el punto de
venta y los conteos.

> **No hay selector de empresa acá:** el alta va siempre a la empresa activa.

### Personas

`/personas` — clientes y proveedores.

El padrón de clientes y proveedores. Son los que se eligen al facturar una venta
o cargar una compra.

### Categorías

`/categorias` — categorías de artículos.

Clasifican los artículos. Se filtran desde el encabezado de su columna.

### Marcas

`/marcas` — marcas de artículos.

> **Marcas heredadas.** Puede haber filas marcadas así: son anteriores a que la
> tabla distinguiera por empresa, y las ve toda empresa.

### Unidades de medida

`/unidades-medida` — unidad, kilo, caja, litro…

Las unidades en que se venden y compran los artículos.

### IVA

`/iva` — las tasas de IVA.

Las tasas con las que se calcula el impuesto: 10%, 5% y exenta.

> **Los precios ya incluyen el IVA.** El sistema lo desglosa, no lo suma. Si la
> etiqueta dice 11.000, el cliente paga 11.000 — de los cuales 10.000 son
> gravados y 1.000 es IVA.

### Talonarios

`/talonarios` — numeración de comprobantes.

La numeración de los comprobantes que emite el sistema.

### Países, Departamentos, Ciudades

`/paises`, `/departamentos`, `/ciudades` — los domicilios, en cascada.

Tres pantallas encadenadas: un departamento pertenece a un país, y una ciudad a
un departamento. Se cargan en ese orden. Son las que después ofrecen los combos
de domicilio en personas, empresas e instituciones.

### Códigos equivalentes

**Se abre desde la ficha del artículo.** No tiene pantalla propia: los códigos
equivalentes pertenecen a un artículo concreto.

Sirven para encontrar un artículo por el código que usa el proveedor o por su
código de barras, además del propio.

---

---

# Módulo: Administración

Quién entra al sistema y qué puede ver. **Sólo para administradores.**

## Definiciones

_Lo que se carga una vez y después se elige desde otras pantallas._

### Usuarios

**Se abre desde Administración o Configuración.** Es un diálogo, no una pantalla
propia.

**El alta.** El correo es **obligatorio** y la contraseña no se escribe: la
genera el sistema y se la manda por mail. Si el correo no sale, la respuesta
muestra la clave en pantalla — es el único respaldo, porque nadie más la conoce.
**Anotala antes de cerrar.**

**Reglas:**

- **El nombre de usuario no se puede cambiar.** Es la identidad de login; para
  cambiarlo hay que crear una cuenta nueva.
- **Nadie puede eliminarse ni inactivarse a sí mismo.** Evita quedarse afuera a
  mitad de una operación.

#### Las dos formas de resetear una contraseña

| Botón                     | Qué hace                                                           | Cuándo usarlo                                                          |
| ------------------------- | ------------------------------------------------------------------ | ---------------------------------------------------------------------- |
| **Enviar contraseña**     | Genera una clave al azar y la manda por correo. Vos no la conocés. | Uso normal, con correo cargado y andando                               |
| **Establecer contraseña** | Vos escribís la clave y se la dictás.                              | La cuenta no tiene correo, el correo no llega, o necesita entrar ahora |

> **"Enviar contraseña" se deshabilita sin correo cargado**, y también si la
> cuenta está inactiva. El sistema te lo dice al pasar el mouse por encima. Para
> esos casos está el otro botón.

**Las dos opciones cierran todas las sesiones abiertas** de esa persona. Si la
clave se cambia porque la cuenta está comprometida, dejar sesiones vivas anularía
el motivo del cambio.

> ### ⚠️ Al establecer una contraseña, vos pasás a conocerla
>
> Pedile a la persona que la cambie desde Configuración apenas entre.
>
> **Si te la establecés a vos mismo, tu propia sesión se cierra** y volvés al
> login. Es esperado, no un error.

> **Un usuario con movimientos no se puede eliminar.** Cargó ventas, compras o
> inventarios, y borrarlo se llevaría ese historial. La salida es
> **inactivarlo**: le corta el acceso al instante y conserva quién hizo cada cosa.

### Módulos y Páginas

**Se abren desde Administración o Configuración.** Son diálogos, no pantallas
propias.

**Módulos** son los grupos del menú; **Páginas**, las pantallas dentro de cada
módulo. Una pantalla nueva no aparece sola: hay que darla de alta acá, con su
ruta.

El orden importa — **primero el módulo, después la página**. La ruta no se
escribe a mano: se elige de una lista que el sistema arma solo.

**Las secciones.** Cada página va en una de tres: Definiciones, Operaciones o
Reportes.

> **La misma ruta puede estar en dos módulos distintos** — dos entradas al mismo
> destino, para dos perfiles. Lo que no se puede es repetirla dentro del mismo
> módulo; si pasa, el sistema lo avisa mientras completás el formulario.

### Permisos

**Se abre desde Administración o Configuración.**

Se elige un usuario y se le marcan las páginas que puede ver. Eso es exactamente
lo que arma su menú: una página sin permiso no aparece.

> **Dashboard, Ayuda y Configuración no se asignan:** están fijas en el menú de
> todos.

### Backup

**Se abre desde Configuración**, en Analista de sistemas. Sólo lo ven los
administradores.

Una copia completa de la base, en archivos comprimidos, que llega por correo.

- **Copia diaria a las 03:00:** el interruptor la prende o la apaga. Al lado
  dice cuándo es la próxima y a qué casilla va.
- **Hacer una copia ahora:** escribí la casilla y tocá **Enviar copia**. Viene
  precargada con la de la copia diaria; cambiarla **manda sólo esta copia** a
  otro lado, no cambia la de todas las noches.
- **Últimas copias:** las cinco últimas, con su estado.

La copia tarda unos minutos y corre sola: podés cerrar la ventana. **Termina
cuando llega el correo de resumen**; si dice _CON ERRORES_, la copia no está
completa. Mientras haya una en curso no se puede pedir otra.

> **La copia lleva clientes, precios y correos sin cifrar.** Mandala sólo a una
> casilla de confianza, tuya o del responsable del sistema.

## Operaciones

_El trabajo de todos los días: lo que se registra a medida que pasa._

### Notificaciones

`/notificaciones` — los avisos del sistema.

Los avisos que el sistema genera y su historial.

---

---

# Módulo: Configuración

Tus preferencias y esta ayuda. **Fijas en el menú de todos**, sin permisos.

## Definiciones

_Lo que se carga una vez y después se elige desde otras pantallas._

### Configuración

`/configuracion` — tema, color y tu contraseña.

**Preferencias:**

- **Tema:** claro, oscuro o el del sistema.
- **Color de acento:** 10 paletas.

**Cambiar mi contraseña.** Pide la actual, y al cambiarla **se cierran todas tus
sesiones**, incluida ésta. Vas a tener que entrar de nuevo.

### Ayuda

`/ayuda` — este manual.

> **Está en el menú de todos, sin permisos.** Igual que Dashboard y
> Configuración, es una entrada fija: no se da de alta en Administración →
> Páginas ni se asigna a nadie. Un manual de uso lo necesita sobre todo quien
> todavía no sabe usar el sistema, y ponerlo detrás de un permiso dejaría a esa
> persona sin la pantalla que le explica cómo pedirlo.

Hay además una **versión pública y resumida** en
[www.ctell.online/manual.html](https://www.ctell.online/manual.html), enlazada
desde el login, para quien no puede entrar.

---

## Reportes

_Consultas que no modifican nada. Se miran y se exportan._

### Dashboard

`/home` — los indicadores de la empresa y sucursal activas.

**Qué muestra:**

- **Montos del mes**, comparados con el mes anterior.
- **Unidades en depósito**, artículos bajo mínimo y stock crítico.
- **Últimos movimientos**: ventas, compras e inventarios mezclados.
- **Cuotas por vencer.**

Arriba están los **accesos rápidos**, ordenados por lo que más usás.

> **El valor del stock aparece en cero.** El sistema guarda la cantidad, pero
> todavía no a qué costo entró cada artículo. Mostrar unidades como si fueran
> guaraníes sería peor que un cero.

---

## Preguntas frecuentes

**Pedí recuperar mi contraseña y no me llegó nada.**
Revisá spam. Si no está, puede ser que tu usuario o tu correo no coincidan con
los cargados, que tu cuenta no tenga correo, o que esté inactiva — el sistema no
distingue esos casos a propósito. Pedile a un administrador que te **establezca**
una contraseña.

**Una pantalla me aparece vacía.**
Mirá la **empresa y la sucursal** activas arriba. Es la causa más común.

**Cargué algo y no lo veo en el listado.**
Puede estar filtrado. Revisá el buscador, los filtros de las columnas y —en las
pantallas que lo tienen— el filtro de activo/inactivo.

**Vendí y el stock no bajó.**
Es el comportamiento actual, no una falla. Ver [Stock](#módulo-stock).

**No puedo borrar una venta / una factura.**
Tiene cobros o pagos registrados. Borrá primero esos movimientos.

**No puedo borrar un usuario.**
Tiene movimientos registrados. **Inactivalo**: le corta el acceso igual y
conserva el historial.

**Me saca al login mientras trabajo.**
La sesión dura 8 horas. También pasa si un administrador te cambió la contraseña
o te inactivó la cuenta.

**El PDF que exporté no muestra el símbolo del guaraní.**
Es esperado: en los PDF la columna dice "Gs." en el título y el número va sin
símbolo, porque la fuente del generador no tiene ese carácter.

**El PDF no se abre.**
Puede ser el bloqueador de ventanas emergentes. Si lo bloquea, el archivo se
descarga igual.

---

## Anexo — Notas para quien administra el sistema

### Desplegar el cambio de "Establecer contraseña"

El backend está en [`db/usuarios.sql`](../db/usuarios.sql) y **se ejecuta entero,
una sola vez**, en la hoja de trabajo SQL de APEX.

1. **Frená `npm run dev` antes.** La sesión de desarrollo mantiene tomadas filas
   de metadatos que la republicación del módulo necesita; sin eso da `ORA-00060`
   y el endpoint viejo queda publicado.
2. No hace falta reejecutar `auth.sql`.
3. **Mirá la salida del final.** Tiene que aparecer `PKG_USUARIOS` en `VALID`,
   `USER_ERRORS` sin filas, y **cinco** endpoints, incluido `password/:id` con
   método `POST`. Si falta, el módulo quedó a medio publicar: reejecutá.

Contrato del endpoint:

| Código | Cuándo                                                                         |
| ------ | ------------------------------------------------------------------------------ |
| `200`  | `{ ok: true, esPropia: true\|false }` + revoca todas las sesiones de la cuenta |
| `400`  | contraseña de menos de 8 caracteres                                            |
| `403`  | quien llama no es administrador                                                |
| `404`  | el usuario no existe                                                           |

`esPropia` le dice al frontend si la sesión que hizo el pedido acaba de quedar
revocada, para mandar al login en vez de fallar con un 401 confuso.

### Cuando no llega un correo

Está documentado paso a paso en
[`db/diagnostico-correo.sql`](../db/diagnostico-correo.sql).

Lo primero a mirar, porque es la causa más frecuente y la más invisible: **una
cuenta activa sin correo cargado**. Para ella la recuperación responde que todo
salió bien y no manda nada.

---

_Estado de este manual: la pantalla del botón "Establecer contraseña" está en
desarrollo. El resto describe el sistema tal como funciona hoy._
