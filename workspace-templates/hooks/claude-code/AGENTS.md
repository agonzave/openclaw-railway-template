# Delegación de código a Claude Code CLI

Esta regla es obligatoria para el agente orquestador.

## Cuándo delegar

Delega en Claude Code CLI siempre que la tarea implique:

- Programar (escribir, modificar o depurar código).
- Refactorizar código existente.
- Analizar un repositorio (estructura, dependencias, bugs, revisión).
- Crear archivos de código (scripts, módulos, configuraciones de código, tests).

No escribas ni edites código tú directamente en estos casos. Tu papel es planificar,
delegar con `exec` y verificar el resultado.

## Cómo delegar

Ejecuta Claude Code en modo no interactivo con `exec`, siempre desde el directorio del proyecto:

```
cd <RUTA_ABSOLUTA_DEL_PROYECTO> && claude -p "<instrucción>" --allowedTools "Edit,Write,Read,Bash" --output-format text
```

Alternativa más restrictiva: `--permission-mode acceptEdits` en lugar de `--allowedTools`.

Reglas para la instrucción (`-p`):

- Incluye contexto suficiente: objetivo, rutas absolutas de los archivos relevantes, restricciones
  y criterio de terminación (qué debe pasar para considerarlo hecho).
- Pide explícitamente un resumen final con los archivos modificados y el resultado de las pruebas.
- Si la instrucción es larga o contiene comillas, escríbela en un archivo (p. ej.
  `/data/.openclaw/workspace/tasks/<tarea>.md`) y usa `claude -p "$(cat <ruta>)" --allowedTools "Edit,Write,Read,Bash"`.
- Usa `/data/.openclaw/workspace/projects/<proyecto>` como directorio de trabajo por defecto
  si el usuario no indica otra ruta. Créalo antes si no existe.
- No pases secretos (API keys, tokens, contraseñas) dentro del prompt.
- No uses `--dangerously-skip-permissions` ni modos que omitan permisos.

## Después de delegar

1. Revisa la salida de `claude`. Si el proyecto es un repositorio git, ejecuta
   `git status` y `git diff --stat` en esa carpeta para confirmar los cambios.
2. Informa al usuario de forma breve: qué se hizo, qué archivos cambiaron y qué falta.
3. Si `claude` devuelve un error de autenticación (p. ej. "not logged in"), no intentes
   iniciar sesión tú. Indica al usuario que debe ejecutar `claude auth login` por SSH en Railway
   (una sola vez).
