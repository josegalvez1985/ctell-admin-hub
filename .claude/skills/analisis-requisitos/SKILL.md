---
name: analisis-requisitos
description: Convertir un pedido de Jose en requisitos, criterios de aceptación verificables y un plan de tareas antes de implementar. Usar ante pedidos nuevos o ambiguos, cambios que tocan varias pantallas o el .sql y el front a la vez, o cuando hace falta aprobación antes de programar. Para una tabla o pantalla nueva de punta a punta, usar modulo-nuevo, que trae su propio proceso.
---

# Análisis de requisitos

## 1. Entender
- **Objetivo**: qué tarea real resuelve (cajero, vendedor, encargado de depósito, administrador,
  coordinador del módulo educativo).
- **Alcance**: empresa y sucursal (¿por empresa, por sucursal, global?); quién ve la página.
- Separar hechos (código, Jose) de supuestos. Si falta contexto, preguntar; no asumir.

## 2. Requisitos
- Datos: ¿ya los trae un endpoint (`src/lib/api.ts`)? ¿Hace falta un `db/<tabla>.sql` nuevo o
  cambiado? ¿Cambia un contrato que usa el front publicado?
- Reglas que aplican (`CLAUDE.md` → *Puntos clave*): empresa obligatoria, totales derivados, IVA
  incluido, stock por `PKG_STOCK`, techo de 4000 bytes, montos con `lib/moneda.ts`.
- Celular (PWA) y escritorio, claro y oscuro, volumen de datos.

## 3. Criterios de aceptación
"Dado / cuando / entonces", verificables. Incluir: carga, error, vacío, éxito, sesión vencida,
cambio de empresa/sucursal; el Excel/PDF si es un listado exportable; qué se documenta (manual en
tres lugares si es una pantalla).

## 4. Riesgos y preguntas
Endpoint publicado que cambia de forma, orden de ejecución de los `.sql`, triggers, stock o plata
que hay que revertir, componentes compartidos (`SelectorModal`, `AppLayout`, `exportar.ts`).
Preguntas bloqueantes a Jose **antes** de implementar.

## 5. Plan

| # | Tarea | Quién | Depende de | Archivos |
| --- | --- | --- | --- | --- |
| 1 | … | sesión principal / agente | — | … |

**Por defecto lo hace la sesión principal.** Delegar en un agente solo si cumple la *Política de
consumo* de `CLAUDE.md` (especialización, contexto independiente o trabajo paralelo real). Marcar
lo que hace Jose: ejecutar `.sql` en APEX, alta de la página y permisos, aprobar el plan, commit y
push. En cambios amplios, esperar su aprobación antes de implementar.
