[English](README.md) | [Español](README.es.md)

# ai-eval -- Pruebas de regresión para los agentes de IA del mundo.

[![Licencia: AGPL-3.0](https://img.shields.io/badge/Licencia-AGPL-3.0-lightblue.svg)](LICENSE)
[![GitHub Actions](https://github.com/MihaiGabrielLaudoiu/harness/actions/workflows/ci.yml/badge.svg)](https://github.com/MihaiGabrielLaudoiu/harness/actions/workflows/ci.yml)

---

## Inicio Rápido

```bash
# Instalar
make install

# Ejecutar todas las comprobaciones (salida 0 = saludable)
ai-eval

# Salida JSON con detalles
ai-eval --json

# Modo verbose: mostrar cada comprobación que se ejecuta
ai-eval --verbose

# Registrar baseline para comparaciones futuras
ai-eval --baseline

# Configurar mediante variables de entorno
AI_EVAL_EVALS=~/.agents/evals AI_EVAL_MEMDIR=~/.claude/projects/*/memory ai-eval --json
```

## Banderas CLI

| Bandera | Atajo | Descripción |
|---------|-------|-------------|
| `--help` | `-h` | Mostrar esta ayuda y salir |
| `--version` | `-v` | Mostrar versión y salir |
| `--json` | — | Salida JSON estructurada con resumen, fallos, advertencias y comprobaciones |
| `--summary` | — | Mostrar resumen de una sola línea incluso en éxito (predeterminado: silencioso en salida 0) |
| `--verbose` | — | Mostrar todas las comprobaciones mientras se ejecutan (incluye `--summary`) |
| `--server` | — | Ejecutar intents `@server` vía SSH |
| `--transcripts` | — | Ver tasa de correcciones de usuario en transcripts recientes |
| `--baseline` | — | Registrar baseline actual de scaffolding y salir |
| `--config <path>` | — | Cargar configuración desde archivo (predeterminado: `~/.config/ai-eval/config.env`) |

## Variables de Entorno

Todas las configuraciones pueden sobrescribirse mediante variables de entorno `AI_EVAL_*`:

- `AI_EVAL_EVALS` — Directorio para `intents.txt` y `baseline.env`
- `AI_EVAL_MEMDIR` — directorios de memoria del agente (patrón glob)
- `AI_EVAL_SHARED_MEM` — Memoria compartida entre agentes cross-agent
- `AI_EVAL_SKILLS_SRC` — Directorio source-of-truth de skills
- `AI_EVAL_SKILL_DIRS` — Lista espacio-separada de directorios de skills por agente
- `AI_EVAL_INSTRUCTION_FILES` — Lista espacio-separada de archivos de instrucciones
- `AI_EVAL_SERVER` — objetivo SSH para intents `@server`
- `AI_EVAL_TRANSCRIPTS` — directorio de transcripts de sesión
- `AI_EVAL_CORRECTION_RGX` — Regex para patrones de corrección de usuario
- `AI_EVAL_CONFIG` — ruta de config file (sobrescribe `~/.config/ai-eval/config.env`)

Formato de archivo de configuración (`~/.config/ai-eval/config.env`):
```
AI_EVAL_EVALS=~/.agents/evals
AI_EVAL_MEMDIR=~/.claude/projects/*/memory
```

## Salida JSON

Cuando se invoca con `--json`, ai-eval devuelve un objeto JSON estructurado:

```json
{
  "version": "1.0.0",
  "exit_code": 0,
  "summary": "healthy",
  "counts": {"fails": 0, "warns": 2, "checks": 7},
  "fails": [],
  "warns": ["no intents.txt found at ~/.agents/evals/intents.txt"],
  "checks": ["no orphaned tmp files...", "skills in sync..."]
}
```

- `exit_code`: `0` = saludable, `1` = fallos presentes
- `summary`: Resumen en una línea de salud
- `counts`: Totales de fallos, advertencias y comprobaciones
- `fails`: Array de mensajes de fallo
- `warns`: Array de mensajes de advertencia
- `checks`: Array de resultados de comprobaciones (formato status|message)

## Ejecutando Pruebas

```bash
# Ejecutar la suite de pruebas
make test

# Ejecutar shellcheck lint
make lint

# Ver una demostración
make demo
```

![ai-eval demo](docs/screenshots/demo.png)

## Arquitectura

```mermaid
graph TD
    A[Modelo Mundo] <--> B[Realidad]
    A --> C[Intenciones]
    C --> D[Scaffolding]
    D --> E[Transcripts]
    style A fill:#f9f,stroke:#333,stroke-width:2px
    style B fill:#bbf,stroke:#333,stroke-width:2px
    style C fill:#cfb,stroke:#333,stroke-width:2px
    style D fill:#9fb,stroke:#333,stroke-width:2px
    style E fill:#bf9,stroke:#333,stroke-width:2px
    F[ Hook de arranque] -->|systemd delayed| G[ai-eval]
    H[Servidor SSH] -->|intents @server| G
```

## Capas

1. **Modelo Mundo vs Realidad** (Capa A): Comprueba el índice MEMORY.md, ficheros tmp huérfanos, rutas absolutas, memorias obsoletas
2. **Intenciones** (Capa B): Valida comandos pass/fail/@server en `intents.txt`
3. **Salud del andamiaje** (Capa C): Comprueba symlinks rotos, drift de skills vs baseline, crecimiento de mandates
4. **Transcripts** (Capa D): Cuenta correcciones de usuario en transcripts de sesión recientes

## Licencia

AGPL-3.0 © MihaiGabrielLaudoiu
