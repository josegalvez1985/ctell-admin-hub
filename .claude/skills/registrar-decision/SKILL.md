---
name: registrar-decision
description: Dejar por escrito una decisión de Jose o una regla nueva y mantener sincronizados CLAUDE.md, README.md, docs/ y los agentes y skills de .claude/ que la repiten. Usar cuando Jose elige entre alternativas, acepta una excepción a una regla, pide algo "a partir de ahora", o un error revela una regla que hay que respetar.
---

# Registrar una decisión

1. **Redactarla** en una o dos oraciones con el porqué, al estilo del repo. Si hay una alternativa
   que alguien podría "arreglar" sin querer, decir por qué se descartó.
2. **Ubicarla**:
   - Regla de un módulo o pantalla → su sección en `CLAUDE.md` (*Endpoints publicados* / *Rutas*)
     y en `README.md`.
   - Patrón de backend o trampa de PL/SQL → `docs/GUIA-IMPLEMENTACION.md`; de front →
     `docs/GUIA-FRONTEND.md`.
   - Regla general que no se puede romper → `CLAUDE.md` → *Puntos clave* (corta, con enlace).
   - Si se puede chequear por texto, proponer sumarla a `scripts/verificar-convenciones.mjs`.
3. **Si contradice una regla existente**, reemplazarla y dejar la anterior como historia
   ("Antes…, y eso hacía que…"); no dejar las dos vigentes.
4. **Sincronizar en el mismo cambio**:
   `grep -rn "<palabra clave>" CLAUDE.md README.md docs .claude/agents .claude/skills` y corregir
   cada agente o skill que diga otra cosa. Si nace de un error, sumar la fila al mapa de
   `diagnosticar-error`. Si cambia cómo se usa una pantalla, actualizar el manual (tres lugares).
5. **Mostrarle a Jose** el texto agregado y la lista de archivos tocados.

`CLAUDE.md` prevalece sobre agentes y skills cuando no coinciden.
