--------------------------------------------------------------------------------
-- CTELL · BACKUP — panel de Configuración
--
-- PKG_BACKUP_PANEL: los endpoints con los que un ADMINISTRADOR maneja la copia desde
-- Configuración → Backup. La copia en sí sigue en PKG_BACKUP_CTELL (db/backup.sql), que
-- es interno: este paquete sólo valida el token, traduce los errores y lo llama.
--
--   1. ESTADO     GET  /backup/estado   el job, la casilla guardada y las últimas corridas
--   2. LANZAR     POST /backup/lanzar   Body { correo }: una copia ahora, a ESA casilla
--   3. JOB        PUT  /backup/job      Body { activo: 'S' | 'N' }: prende o apaga las 03:00
--
-- ORDEN: auth.sql -> backup-ddl.sql -> backup.sql -> backup-panel.sql. Ejecutar completo
-- en SQL Workshop -> SQL Scripts, con `npm run dev` frenado. Idempotente.
--
-- POR QUÉ UN ARCHIVO APARTE Y NO DENTRO DE backup.sql
--
--   Reejecutar backup.sql reemplaza el paquete que usa una copia en curso (el script se
--   queda esperando) y vuelve a crear el job. Este archivo no toca ninguna de las dos
--   cosas: se puede reejecutar en cualquier momento.
--
-- SÓLO ADMINISTRADORES (VALIDAR_TOKEN_ADMIN -> 403). La copia lleva clientes, precios y
-- correos de usuarios sin cifrar: mandarla a una casilla cualquiera es sacar la base
-- entera del sistema. Que el botón esté sólo en la pantalla de administración no alcanza.
--
-- LA CASILLA ES DE ESA CORRIDA. No reemplaza la guardada (fijar_destino), que sigue
-- siendo la de las 03:00: queda en CTELL_BACKUP_LOG.DESTINO y los tramos siguientes la
-- leen de ahí. La pantalla la precarga con la guardada.
--
-- Base de los endpoints: https://oracleapex.com/ords/ctell/backup/
--------------------------------------------------------------------------------

SET DEFINE OFF
SET SERVEROUTPUT ON

CREATE OR REPLACE PACKAGE PKG_BACKUP_PANEL AS

  PROCEDURE ESTADO (
    p_authorization IN  VARCHAR2,
    p_status_code   OUT NUMBER,
    p_resultado     OUT CLOB
  );

  PROCEDURE LANZAR (
    p_authorization IN  VARCHAR2,
    p_correo        IN  VARCHAR2,
    p_status_code   OUT NUMBER,
    p_resultado     OUT CLOB
  );

  PROCEDURE JOB (
    p_authorization IN  VARCHAR2,
    p_activo        IN  VARCHAR2,
    p_status_code   OUT NUMBER,
    p_resultado     OUT CLOB
  );

  PROCEDURE PUBLICAR_ENDPOINTS;

END PKG_BACKUP_PANEL;
/

CREATE OR REPLACE PACKAGE BODY PKG_BACKUP_PANEL AS

  c_job CONSTANT VARCHAR2(30) := 'JOB_BACKUP_CTELL';

  PROCEDURE BORRAR_MODULO IS
    C_INTENTOS CONSTANT PLS_INTEGER := 3;
    l_existe   PLS_INTEGER;
  BEGIN
    FOR i IN 1 .. C_INTENTOS LOOP
      BEGIN
        SELECT COUNT(*) INTO l_existe FROM USER_ORDS_MODULES WHERE NAME = 'backup';
        IF l_existe = 0 THEN
          RETURN;
        END IF;
        ORDS.DELETE_MODULE(p_module_name => 'backup');
        COMMIT;
        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          IF SQLCODE IN (-60, -4020) AND i < C_INTENTOS THEN
            ROLLBACK;
            DBMS_SESSION.SLEEP(2);
          ELSE
            RAISE;
          END IF;
      END;
    END LOOP;
  END BORRAR_MODULO;

  -- 403 con un solo mensaje, como los demás módulos de administración.
  FUNCTION ES_ADMIN (
    p_authorization IN  VARCHAR2,
    p_status_code   OUT NUMBER,
    p_resultado     OUT CLOB
  ) RETURN BOOLEAN IS
  BEGIN
    IF PKG_AUTH.VALIDAR_TOKEN_ADMIN(PKG_AUTH.TOKEN_DE_HEADER(p_authorization)) IS NULL THEN
      p_status_code := 403;
      p_resultado := '{"error":"Se requieren permisos de administrador"}';
      RETURN FALSE;
    END IF;
    RETURN TRUE;
  END ES_ADMIN;

  ------------------------------------------------------------------------------
  -- GET /backup/estado
  --
  -- Las corridas son las últimas 5 y sin DETALLE (hasta 4000 caracteres por fila: no
  -- entra en el bind de ORDS). El detalle completo llega en el correo de resumen.
  -- "corriendo" mira los jobs y no el ESTADO del log: 'EN CURSO' no prueba que siga
  -- viva (ver OPERACIÓN en db/backup.sql).
  ------------------------------------------------------------------------------
  PROCEDURE ESTADO (
    p_authorization IN  VARCHAR2,
    p_status_code   OUT NUMBER,
    p_resultado     OUT CLOB
  ) IS
    l_existe    VARCHAR2(1) := 'N';
    l_activo    VARCHAR2(1) := 'N';
    l_proxima   VARCHAR2(19);
    l_destino   VARCHAR2(400);
    l_corriendo PLS_INTEGER;
    l_corridas  CLOB;
  BEGIN
    IF NOT ES_ADMIN(p_authorization, p_status_code, p_resultado) THEN
      RETURN;
    END IF;

    BEGIN
      SELECT 'S',
             CASE WHEN enabled = 'TRUE' THEN 'S' ELSE 'N' END,
             TO_CHAR(next_run_date AT TIME ZONE '-03:00', 'YYYY-MM-DD"T"HH24:MI:SS')
        INTO l_existe, l_activo, l_proxima
        FROM user_scheduler_jobs
       WHERE job_name = c_job;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN NULL;
    END;

    BEGIN
      SELECT TRIM(valor) INTO l_destino FROM ctell_backup_config WHERE clave = 'DESTINO';
    EXCEPTION
      WHEN NO_DATA_FOUND THEN NULL;
    END;

    -- El mismo criterio que PKG_BACKUP_CTELL.lanzar para rechazar una segunda copia.
    SELECT COUNT(*) INTO l_corriendo FROM user_scheduler_jobs
     WHERE (state IN ('SCHEDULED', 'RUNNING')
            AND (job_name LIKE 'BACKUP\_MANUAL%' ESCAPE '\' OR job_name LIKE 'BACKUP\_TRAMO%' ESCAPE '\'))
        OR (job_name = c_job AND state = 'RUNNING');

    SELECT JSON_ARRAYAGG(
             JSON_OBJECT(
               'id'      VALUE id,
               'inicio'  VALUE TO_CHAR(inicio, 'YYYY-MM-DD"T"HH24:MI:SS'),
               'fin'     VALUE TO_CHAR(fin, 'YYYY-MM-DD"T"HH24:MI:SS'),
               'estado'  VALUE estado,
               'enviado' VALUE enviado,
               'destino' VALUE destino,
               'partes'  VALUE partes,
               'errores' VALUE errores,
               'paso'    VALUE paso
             )
             ORDER BY id DESC RETURNING CLOB)
      INTO l_corridas
      FROM (SELECT * FROM ctell_backup_log ORDER BY id DESC FETCH FIRST 5 ROWS ONLY);

    SELECT JSON_OBJECT(
             'jobExiste'      VALUE l_existe,
             'jobActivo'      VALUE l_activo,
             'proximaCorrida' VALUE l_proxima,
             'destino'        VALUE l_destino,
             'corriendo'      VALUE CASE WHEN l_corriendo > 0 THEN 'S' ELSE 'N' END,
             'corridas'       VALUE NVL(l_corridas, TO_CLOB('[]')) FORMAT JSON
             RETURNING CLOB)
      INTO p_resultado
      FROM DUAL;

    p_status_code := 200;
  EXCEPTION
    WHEN OTHERS THEN
      p_status_code := 500;
      APEX_DEBUG.ERROR('PKG_BACKUP_PANEL.ESTADO: [' || SQLCODE || '] ' || SQLERRM || ' | ' ||
                       DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
      p_resultado := '{"error":"No se pudo leer el estado del backup"}';
  END ESTADO;

  ------------------------------------------------------------------------------
  -- POST /backup/lanzar   Body: { correo }
  --
  -- Arranca en segundo plano y responde enseguida: la copia tarda minutos y corre en
  -- tramos. Que llegó se sabe por el correo de resumen, o mirando /estado.
  ------------------------------------------------------------------------------
  PROCEDURE LANZAR (
    p_authorization IN  VARCHAR2,
    p_correo        IN  VARCHAR2,
    p_status_code   OUT NUMBER,
    p_resultado     OUT CLOB
  ) IS
    l_correo VARCHAR2(400) := NULLIF(TRIM(p_correo), '');
  BEGIN
    IF NOT ES_ADMIN(p_authorization, p_status_code, p_resultado) THEN
      RETURN;
    END IF;

    IF l_correo IS NULL THEN
      p_status_code := 400;
      p_resultado := '{"error":"Escribí la casilla a la que se manda la copia"}';
      RETURN;
    END IF;

    IF PKG_BACKUP_CTELL.casilla_valida(l_correo) = 'N' THEN
      p_status_code := 400;
      p_resultado := '{"error":"Esa casilla no parece valida"}';
      RETURN;
    END IF;

    PKG_BACKUP_CTELL.lanzar(p_enviar => TRUE, p_destino => l_correo);

    p_status_code := 200;
    p_resultado := '{"ok":true}';
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20004 THEN
        p_status_code := 409;
        p_resultado := '{"error":"Ya hay una copia en curso. Espera a que llegue su resumen"}';
      ELSIF SQLCODE = -20003 THEN
        p_status_code := 400;
        p_resultado := '{"error":"Esa casilla no parece valida"}';
      ELSE
        p_status_code := 500;
        APEX_DEBUG.ERROR('PKG_BACKUP_PANEL.LANZAR: [' || SQLCODE || '] ' || SQLERRM || ' | ' ||
                         DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
        p_resultado := '{"error":"No se pudo iniciar la copia"}';
      END IF;
  END LANZAR;

  ------------------------------------------------------------------------------
  -- PUT /backup/job   Body: { activo: 'S' | 'N' }
  --
  -- force => TRUE: apagarlo mientras corre no corta la copia en curso, sólo las que
  -- vienen. Para cortar una, STOP_JOB a mano (GUIA_BACKUP.md).
  ------------------------------------------------------------------------------
  PROCEDURE JOB (
    p_authorization IN  VARCHAR2,
    p_activo        IN  VARCHAR2,
    p_status_code   OUT NUMBER,
    p_resultado     OUT CLOB
  ) IS
    l_activo VARCHAR2(1) := UPPER(NULLIF(TRIM(p_activo), ''));
    l_existe PLS_INTEGER;
  BEGIN
    IF NOT ES_ADMIN(p_authorization, p_status_code, p_resultado) THEN
      RETURN;
    END IF;

    IF l_activo IS NULL OR l_activo NOT IN ('S', 'N') THEN
      p_status_code := 400;
      p_resultado := '{"error":"activo tiene que ser S o N"}';
      RETURN;
    END IF;

    SELECT COUNT(*) INTO l_existe FROM user_scheduler_jobs WHERE job_name = c_job;
    IF l_existe = 0 THEN
      p_status_code := 404;
      p_resultado := '{"error":"No existe la copia diaria: hay que ejecutar db/backup.sql"}';
      RETURN;
    END IF;

    IF l_activo = 'S' THEN
      DBMS_SCHEDULER.ENABLE(c_job);
    ELSE
      DBMS_SCHEDULER.DISABLE(c_job, force => TRUE);
    END IF;

    p_status_code := 200;
    p_resultado := '{"ok":true}';
  EXCEPTION
    WHEN OTHERS THEN
      p_status_code := 500;
      APEX_DEBUG.ERROR('PKG_BACKUP_PANEL.JOB: [' || SQLCODE || '] ' || SQLERRM || ' | ' ||
                       DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
      p_resultado := '{"error":"No se pudo cambiar la copia diaria"}';
  END JOB;

  ------------------------------------------------------------------------------
  -- Publicación. Cada DEFINE_PARAMETER va escrito literal: envuelto en un helper,
  -- ORDS rechaza el primero con ORA-02290 y el módulo queda sin endpoints.
  ------------------------------------------------------------------------------
  PROCEDURE PUBLICAR_ENDPOINTS IS
  BEGIN
    BORRAR_MODULO;

    ORDS.DEFINE_MODULE(
      p_module_name    => 'backup',
      p_base_path      => '/backup/',
      p_items_per_page => 0,
      p_status         => 'PUBLISHED',
      p_comments       => 'Backup por correo: estado, copia a pedido y copia diaria'
    );

    ORDS.SET_MODULE_ORIGINS_ALLOWED(
      p_module_name     => 'backup',
      p_origins_allowed => 'https://www.ctell.online,http://localhost:8080'
    );

    -- GET /backup/estado
    ORDS.DEFINE_TEMPLATE(p_module_name => 'backup', p_pattern => 'estado');

    ORDS.DEFINE_HANDLER(
      p_module_name => 'backup',
      p_pattern     => 'estado',
      p_method      => 'GET',
      p_source_type => ORDS.source_type_plsql,
      p_source      => 'BEGIN PKG_BACKUP_PANEL.ESTADO(:authorization, :status_code, :resultado); END;'
    );

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'estado', p_method => 'GET',
      p_name => 'authorization', p_bind_variable_name => 'authorization',
      p_source_type => 'HEADER', p_param_type => 'STRING', p_access_method => 'IN');

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'estado', p_method => 'GET',
      p_name => 'resultado', p_bind_variable_name => 'resultado',
      p_source_type => 'RESPONSE', p_param_type => 'STRING', p_access_method => 'OUT');

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'estado', p_method => 'GET',
      p_name => 'X-APEX-STATUS-CODE', p_bind_variable_name => 'status_code',
      p_source_type => 'HEADER', p_param_type => 'INT', p_access_method => 'OUT');

    -- POST /backup/lanzar   Body: { correo }
    ORDS.DEFINE_TEMPLATE(p_module_name => 'backup', p_pattern => 'lanzar');

    ORDS.DEFINE_HANDLER(
      p_module_name => 'backup',
      p_pattern     => 'lanzar',
      p_method      => 'POST',
      p_source_type => ORDS.source_type_plsql,
      p_source      => 'BEGIN PKG_BACKUP_PANEL.LANZAR(:authorization, :correo, :status_code, :resultado); END;'
    );

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'lanzar', p_method => 'POST',
      p_name => 'authorization', p_bind_variable_name => 'authorization',
      p_source_type => 'HEADER', p_param_type => 'STRING', p_access_method => 'IN');

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'lanzar', p_method => 'POST',
      p_name => 'resultado', p_bind_variable_name => 'resultado',
      p_source_type => 'RESPONSE', p_param_type => 'STRING', p_access_method => 'OUT');

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'lanzar', p_method => 'POST',
      p_name => 'X-APEX-STATUS-CODE', p_bind_variable_name => 'status_code',
      p_source_type => 'HEADER', p_param_type => 'INT', p_access_method => 'OUT');

    -- PUT /backup/job   Body: { activo }
    ORDS.DEFINE_TEMPLATE(p_module_name => 'backup', p_pattern => 'job');

    ORDS.DEFINE_HANDLER(
      p_module_name => 'backup',
      p_pattern     => 'job',
      p_method      => 'PUT',
      p_source_type => ORDS.source_type_plsql,
      p_source      => 'BEGIN PKG_BACKUP_PANEL.JOB(:authorization, :activo, :status_code, :resultado); END;'
    );

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'job', p_method => 'PUT',
      p_name => 'authorization', p_bind_variable_name => 'authorization',
      p_source_type => 'HEADER', p_param_type => 'STRING', p_access_method => 'IN');

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'job', p_method => 'PUT',
      p_name => 'resultado', p_bind_variable_name => 'resultado',
      p_source_type => 'RESPONSE', p_param_type => 'STRING', p_access_method => 'OUT');

    ORDS.DEFINE_PARAMETER(
      p_module_name => 'backup', p_pattern => 'job', p_method => 'PUT',
      p_name => 'X-APEX-STATUS-CODE', p_bind_variable_name => 'status_code',
      p_source_type => 'HEADER', p_param_type => 'INT', p_access_method => 'OUT');

    COMMIT;
  END PUBLICAR_ENDPOINTS;

END PKG_BACKUP_PANEL;
/

BEGIN
  PKG_BACKUP_PANEL.PUBLICAR_ENDPOINTS;
END;
/

--------------------------------------------------------------------------------
-- Verificación
--------------------------------------------------------------------------------

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME IN ('PKG_BACKUP_PANEL', 'PKG_BACKUP_CTELL')
 ORDER BY OBJECT_NAME, OBJECT_TYPE;

SELECT NAME, LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'PKG_BACKUP_PANEL'
 ORDER BY SEQUENCE;

SELECT NAME, STATUS, ORIGINS_ALLOWED
  FROM USER_ORDS_MODULES
 WHERE NAME = 'backup';

SELECT t.URI_TEMPLATE, h.METHOD
  FROM USER_ORDS_TEMPLATES t
  JOIN USER_ORDS_HANDLERS  h ON h.TEMPLATE_ID = t.ID
  JOIN USER_ORDS_MODULES   m ON m.ID = t.MODULE_ID
 WHERE m.NAME = 'backup'
 ORDER BY t.URI_TEMPLATE, h.METHOD;
