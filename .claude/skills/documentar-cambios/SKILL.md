---
name: documentar-cambios
description: Dónde y cómo se documenta cada tipo de cambio en este repo (CLAUDE.md, README.md, docs/GUIA-*.md, el manual de uso en tres lugares, guías de backup y asistente, encabezados de db/*.sql), con el estilo de la casa — el porqué y las "historias". Usar al terminar un módulo, endpoint o decisión. Reemplaza en este repo a technical-decision-records — las decisiones van en la sección del módulo, no en ADRs.
---

# Documentar cambios

## Dónde va cada cosa

| Cambio | Dónde |
| --- | --- |
| Endpoints de un módulo y sus decisiones | `CLAUDE.md` → *Endpoints publicados* (tabla + viñetas) y `README.md` → *Endpoints publicados* |
| Pantalla nueva o cambiada | `CLAUDE.md` → *Rutas*, con su nota `>` del porqué |
| Uso de una pantalla | `docs/MANUAL-DE-USO.md` **+** `src/routes/_auth.ayuda.tsx` **+** `public/manual.html` si lo afectado está ahí (el asistente lee el `.md`) |
| Archivo `.sql` nuevo / orden | `CLAUDE.md` → *Estructura* y `README.md` → *Orden de ejecución* |
| Patrón de backend o trampa de PL/SQL | `docs/GUIA-IMPLEMENTACION.md` (§3.7 trampas) |
| Patrón de front | `docs/GUIA-FRONTEND.md` |
| Convención que más se olvida | `README.md` → *Convenciones* y, si es dura, `CLAUDE.md` → *Puntos clave* |
| Backup / asistente IA | `GUIA_BACKUP.md` / `GUIA_ASISTENTE_IA.md` |
| Por qué un archivo es como es | Comentario de cabecera del `.sql` o del `.ts` |

No crear archivos de documentación nuevos sin pedido.

## Estilo

- Español rioplatense, directo, impersonal o voseo, como el resto del repo.
- **El porqué** de cada decisión y la alternativa descartada si alguien podría "arreglarla" sin
  querer (p. ej. "no se guarda el total porque…").
- Las "historias" (qué había antes y por qué se cambió) no se borran.
- Fechas absolutas, nunca "ayer" o "la semana pasada".
- Enlaces relativos a archivos del repo; código y objetos entre backticks; tablas para endpoints.

## Verificación

- Cada ruta, comando, paquete, endpoint y archivo existe (`Glob`/`Grep`).
- Nada de valores secretos: solo el nombre y para qué sirve.
- Si cambia una convención que repite un agente o skill de `.claude/`, actualizarla también
  (skill `registrar-decision`).
