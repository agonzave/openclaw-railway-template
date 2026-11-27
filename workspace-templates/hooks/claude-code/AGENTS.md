# DelegaciÃ³n de cÃ³digo a Claude Code CLI

Esta regla es obligatoria para el agente orquestador.

## CuÃ¡ndo delegar

Delega en Claude Code CLI siempre que la tarea implique:

- Programar (escribir, modificar o depurar cÃ³digo).
- Refactorizar cÃ³digo existente.
- Analizar un repositorio (estructura, dependencias, bugs, revisiÃ³n).
- Crear archivos de cÃ³digo (scripts, mÃ³dulos, configuraciones de cÃ³digo, tests).

No escribas ni edites cÃ³digo tÃº directamente en estos casos. Tu papel es planificar,
delegar con `exec` y verificar el resultado.

## CÃ³mo delegar

Ejecuta Claude Code en modo no interactivo con `exec`, siempre desde el directorio del proyecto:

```
cd <RUTA_ABSOLUTA_DEL_PROYECTO> && claude -p "<instrucciÃ³n>" --allowedTools "Edit,Write,Read,Bash" --output-format text
```

Alternativa más restrictiva: `--permission-mode acceptEdits` en lugar de `--allowedTools`.

Reglas para la instrucciÃ³n (`-p`):

- Incluye contexto suficiente: objetivo, rutas absolutas de los archivos relevantes, restricciones
  y criterio de terminaciÃ³n (quÃ© debe pasar para considerarlo hecho).
- Pide explÃ­citamente un resumen final con los archivos modificados y el resultado de las pruebas.
- Si la instrucciÃ³n es larga o contiene comillas, escrÃ­bela en un archivo (p. ej.
  `/data/.openclaw/workspace/tasks/<tarea>.md`) y usa `claude -p "$(cat <ruta>)" --allowedTools "Edit,Write,Read,Bash"`.
- Usa `/data/.openclaw/workspace/projects/<proyecto>` como directorio de trabajo por defecto
  si el usuario no indica otra ruta. CrÃ©alo antes si no existe.
- No pases secretos (API keys, tokens, contraseñas) dentro del prompt.
- No uses `--dangerously-skip-permissions` ni modos que omitan permisos.

## DespuÃ©s de delegar

1. Revisa la salida de `claude`. Si el proyecto es un repositorio git, ejecuta
   `git status` y `git diff --stat` en esa carpeta para confirmar los cambios.
2. Informa al usuario de forma breve: quÃ© se hizo, quÃ© archivos cambiaron y quÃ© falta.
3. Si `claude` devuelve un error de autenticaciÃ³n (p. ej. "not logged in"), no intentes
   iniciar sesiÃ³n tÃº. Indica al usuario que debe ejecutar `claude auth login` por SSH en Railway
   (una sola vez).
