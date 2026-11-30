---
name: deploy-web
description: Cómo se publica el sitio (push a main → GitHub Actions → GitHub Pages en www.ctell.online), el orden respecto de los db/*.sql, cómo verificar que un deploy llegó y cómo volver atrás. Usar al preparar un despliegue, cuando algo "no se ve" en producción o al tocar deploy-pages.yml, ci.yml, vite.config.ts o public/CNAME.
---

# Despliegue del sitio

Fuente de verdad: `README.md` → *Despliegue* y `CLAUDE.md` → *Deploy* y *CORS*.

## Lo esencial

- **Push a `main` = producción** (`deploy-pages.yml`); `ci.yml` valida typecheck + lint + build.
- **Commits y pushes los hace Jose a mano.** Claude no hace commit ni push.
- El backend no se despliega con el push: los `db/*.sql` se ejecutan en APEX. Si el cambio toca
  los dos, **primero el SQL, después el push**.
- `public/CNAME` es crítico; CORS en producción es `SET_MODULE_ORIGINS_ALLOWED` en cada módulo.

## Antes de que Jose pushee

- [ ] Validación verde (skill `validar-cambios`).
- [ ] Los `.sql` que el front necesita ya ejecutados en APEX, con su salida `VALID`.
- [ ] Páginas nuevas: dadas de alta en Administración → Páginas y con permisos por empresa.
- [ ] `git status` sin archivos ajenos a la tarea ni `.env.local`.
- [ ] Resumen para Jose: qué cambia, qué `.sql` va antes y en qué orden, riesgos.

## Verificar que llegó

1. Antes de diagnosticar "no funciona", confirmar que el código está desplegado:
   `gh run list --limit 5` (y `gh run view <id> --log-failed` si falló).
2. Abrir https://www.ctell.online/ con recarga forzada (la PWA puede servir la versión anterior).

## Volver atrás

`git revert <commit>` + push (lo hace Jose) o re-ejecutar el deploy de un commit anterior desde
Actions. Un `.sql` no se revierte con git: hay que reejecutar la versión anterior del archivo.

## Prohibido sin aprobación explícita

Commit, push, `gh workflow run`, `gh run rerun`, cambiar Settings de GitHub, las Variables del repo
o el DNS de Hostinger.
