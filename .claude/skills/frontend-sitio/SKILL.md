---
name: frontend-sitio
description: Convenciones del front (src/) — TanStack Start/Router, React 19, TanStack Query, Tailwind 4 + shadcn/ui, react-hook-form + zod, empresa/sucursal activas, montos, listados con Excel/PDF, menú y temas. Usar al diseñar, crear, modificar o revisar cualquier pantalla o componente. Reemplaza, para este repo, a react-development/typescript-engineering/responsive-design/modern-ui-ux.
---

# Front: convenciones

Fuente de verdad: `docs/GUIA-FRONTEND.md` y las notas de cada pantalla en `CLAUDE.md`.

## Estructura

| Qué | Dónde |
| --- | --- |
| Pantallas protegidas | `src/routes/_auth.<ruta>.tsx`, con `<AppLayout active="/<ruta>" title="…">` (la **ruta** en `active`) |
| Cliente HTTP y tipos (el contrato) | `src/lib/api.ts` |
| Componentes propios | `src/components/ctell/` · `src/components/ui/` es shadcn: no se edita a mano |
| Empresa / sucursal activas | `useEmpresa()` (`empresa-provider.tsx`), `useSucursal()` (`sucursal-provider.tsx`) |
| Listados | `useTablaListado`, `TableHeadFiltrable`, `TableHeadOrdenable` |
| Elegir de otra tabla | `SelectorModal` (prop `alta` para crear la opción que falta) |
| Montos | `InputMoneda`, `numeroMoneda()`, `formatearMoneda()` (`lib/moneda.ts`) |
| Excel / PDF | `lib/exportar.ts` (`ColumnaExport<T>`, `descargarExcel`, `abrirPdf`) |
| Stock | `invalidarStock(queryClient)` (`lib/stock.ts`) |
| Menú | `menu-iconos.ts` (`ICONOS_PAGINA`); `rutas-app.ts` deriva las rutas del router |
| Temas | `src/styles.css` (oklch), `color-themes.ts` |

`src/routeTree.gen.ts` es generado: no se edita.

## Reglas que más se olvidan

- **`empresa.id` en la `queryKey` y en `enabled`** de toda consulta que mande `idEmpresa` (o se
  sirve la caché de otra empresa). Lo mismo con la sucursal donde aplica.
- **Editar carga con `obtener()`**, nunca con la fila del listado: ahí los textos vienen
  recortados y guardar pisaría el texto entero.
- **Nunca `Number()` sobre un monto**; precargar con `formatearMoneda(n)`, no `String(n)`.
- **Fechas `YYYY-MM-DD` sin `new Date`** (medianoche UTC = día anterior en Asunción).
- **Hijos de `ui/form` dentro de `<FormItem>`** (si no, "This page didn't load"). Nota suelta:
  `<p className="text-[0.8rem] text-muted-foreground">`.
- **Exportar**: columnas declaradas una vez; lo que sale en el archivo es lo que se ve (traer
  todo paginando de a 50); `abrirPdf` abre la pestaña en la primera línea, handler **no async**;
  en PDF "Gs." en el título, no `₲`.
- **Todo filtro de un listado paginado va al servidor**; filtrar en memoria solo cuando se trajo
  todo. Un filtro ofrece lo que tiene datos, no el catálogo entero.
- Estado `'A'`/`'I'` con `esActivo(x.activo)`; el toggle de activo va solo en edición.
- Tras vender, comprar, cerrar conteos o borrarlos: `invalidarStock`.
- Estados: carga, error, vacío que distingue "sin datos" de "sin resultados", éxito (`toast`).
- `Markdown.tsx` no renderiza HTML crudo; nada de `dangerouslySetInnerHTML` con datos.
- Colores semánticos (`--success`, `--warning`, `--destructive`) no siguen al acento.

## Pantalla nueva

1. Archivo en `src/routes/`; una página es una página, no un modal.
2. Nombre en `ICONOS_PAGINA` (`npm run verificar-iconos` impide íconos repetidos).
3. Jose la da de alta en **Administración → Páginas** y le asigna **Permisos** por empresa.
4. Ficha en el manual: `docs/MANUAL-DE-USO.md`, `_auth.ayuda.tsx` y, si aplica,
   `public/manual.html` (el asistente con IA lee el `.md`).

## Accesibilidad mínima

Contraste en claro y oscuro, foco visible, objetivos táctiles ≥ 44px, `label` en cada campo,
íconos solos con `aria-label`. Para dirección estética en un rediseño, ver la skill
`frontend-design:frontend-design`.
