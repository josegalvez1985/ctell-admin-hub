---
name: diagnosticar-error
description: Diagnóstico sistemático de un error en este sistema — ubicar si está en el despliegue, la caché, el front, CORS, ORDS o el paquete PL/SQL — antes de corregir. Usar cuando Jose diga "no funciona", "da error", "no se ve", "no guarda", "me saca del login" o pegue un mensaje ORA-/HTTP. Versión de este repo de debugging-systematic.
---

# Diagnosticar un error

Primero ubicar la capa; después corregir. Sin evidencia de la causa, no se propone arreglo.

## 0. ¿Está ejecutado/desplegado lo que creemos?

- Front: `git log origin/main --oneline -5` y `gh run list --limit 5`.
- Backend: ¿se ejecutó el `.sql` en APEX y su verificación dio `VALID`? (Solo Jose lo sabe.)
  El código corregido en el repo **no cambia nada por sí solo**.

## 1. Reproducir

Pantalla, empresa y sucursal activas, usuario, datos, pasos, celular/escritorio. Pedir mensaje
exacto, status HTTP y, si se puede, la pestaña Red.

## 2. Mapa de síntomas

| Síntoma | Causa probable | Dónde mirar |
| --- | --- | --- |
| 500 sin mensaje en un endpoint | Paquete `INVALID` (`PLS-00201` por orden, `ORA-00942` tabla mal escrita) | `USER_ERRORS` del paquete |
| 500 con página grande / texto largo | Techo de 4000 bytes | Bajar `tamanio`; recortar en `LISTAR` |
| "Service Unavailable" solo en producción | Falta `SET_MODULE_ORIGINS_ALLOWED` en ese módulo | `db/<tabla>.sql` |
| Módulo sin ningún endpoint tras reejecutar | `ORA-02290`: `DEFINE_PARAMETER` en un helper | Escribirlos literales |
| `ORA-00060` al reejecutar, endpoint viejo sigue | `npm run dev` levantado | Frenarlo y reejecutar |
| 400 "obligatorios" con el body bien | `JSON_VALUE(:body)` o clave omitida en el cliente | Binds sueltos; mandar `""` |
| Filas de otra empresa | Filtro opcional, subconsulta sin empresa o `ID_EMPRESA` copiada | `npm run verificar-convenciones` |
| Al cambiar de empresa siguen los datos de la anterior | `queryKey` sin `empresa.id` | La consulta en la ruta |
| Existencia no cambia tras vender/comprar | Falta `invalidarStock` | `lib/stock.ts` |
| 409 al vender | Sin existencia en esa sucursal | `EXISTENCIAS`; cargar compra o conteo |
| "This page didn't load" al abrir un formulario | `ui/form` fuera de `<FormItem>` | El formulario |
| Monto guardado mil veces menor | `Number("34.200")` | `numeroMoneda()` |
| Fecha corrida un día | `new Date("YYYY-MM-DD")` | Formatear sin `Date` |
| Texto largo cortado tras guardar | Edición cargada desde el listado recortado | Usar `obtener()` |
| `ORA-01536` en cualquier `INSERT` | Cuota de 25 MB llena por BLOB | `SHRINK SPACE`, pasar a Cloudinary |
| Correo no sale / `ORA-20987` | Workspace no fijado | `PKG_AUTH.PROBAR_CORREO` |
| PDF de Cloudinary abre 401 | Entrega de PDF bloqueada en el plan | Cloudinary → Security |
| Foto de un reporte muestra la de otro | `public_id` repetido | Lo manda la app, no el preset |
| Página no aparece en el menú | Falta alta en Páginas o permiso en esa empresa | Administración |
| Ítem del menú no resaltado | `active` con el nombre y no la ruta | `AppLayout` |
| Pestaña nueva desconectada | 401 sin token vigente tratado como vencido | `recuperarSesion` en `api.ts` |

## 3. Hipótesis y evidencia

Hipótesis ordenadas por probabilidad, con evidencia a favor y en contra y qué prueba de solo
lectura la descarta. Leer las dos puntas: la función en `src/lib/api.ts` y el handler + paquete en
`db/<tabla>.sql`.

## 4. Entregar

Causa raíz (o la más probable, marcada así), evidencia, corrección mínima a la causa, quién la hace
(front, backend, Jose en APEX) y cómo verificarla. **Si la falla es nueva, sumar su fila al mapa.**
