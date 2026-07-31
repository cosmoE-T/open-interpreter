# AGENTS.md

## Cursor Cloud specific instructions

Open Interpreter is a single Python product (CLI `interpreter`/`i`, a Python library
`from interpreter import interpreter`, and an optional FastAPI/WebSocket server). Python `3.12`.

### Environment
- Dependencies live in a virtualenv at `.venv` (created by the update script). Activate with
  `source .venv/bin/activate`, or call binaries directly (`.venv/bin/interpreter`, `.venv/bin/pytest`).
- Install uses **pip editable install** (`pip install -e ".[server]"`), matching the `Dockerfile`/
  `.devcontainer`. Do **not** use `poetry install`: the committed `poetry.lock` is stale relative to
  `pyproject.toml`, so Poetry aborts with "pyproject.toml changed significantly since poetry.lock was
  last generated". pip resolves fine.
- Dev/lint tools (`black`, `isort`, `pytest`) are not part of the extras; they are installed pinned to
  the repo versions (`black==23.10.1`, `isort==5.12.0`) per `.pre-commit-config.yaml`.

### Lint
- `black --check interpreter scripts tests` and `isort --check-only interpreter scripts tests`.
- Gotcha: a full-tree check reports pre-existing diffs in several committed files — the pre-commit hooks
  only run on *staged* files, so the committed tree is not fully black/isort clean. Treat only files you
  changed as your responsibility; don't reformat unrelated files.

### Tests
- `pytest tests/`.
- Most tests in `tests/` make **real LLM calls** and need a provider key (e.g. `OPENAI_API_KEY`); they
  fail/hang without one.
- `tests/test_interpreter.py::test_hallucinations` runs fully offline — it exercises the in-process
  Jupyter/ipykernel code-execution engine (the core mechanism that runs model-generated code).

### Run
- CLI: `interpreter` (defaults to OpenAI GPT-4o, prompts for `OPENAI_API_KEY`).
- Server: `interpreter --server` → FastAPI/uvicorn on `127.0.0.1:8000`; `GET /` and `GET /heartbeat`
  return `200`.
- Without an API key you can point at any OpenAI-compatible endpoint:
  `interpreter --model openai/<name> --api_base <url> --api_key <key> -y`.
- Local models via Ollama (install it in the VM, then `ollama serve` + `ollama pull <model>`):
  `interpreter --model ollama/<model> --api_base http://127.0.0.1:11434 -y --no-llm_supports_functions`.
  The `--no-llm_supports_functions` flag is required for models without native OpenAI function
  calling (e.g. `llama3.2`); otherwise OI defaults to function mode and just prints the model's raw
  JSON tool call instead of executing it. For scripted/reliable runs, drive it via the Python API and
  set `interpreter.llm.supports_functions = False` (see the flag `--no-llm_supports_functions` /
  attribute `interpreter.llm.supports_functions`). Small (~3B) models can ramble under OI's default
  system prompt; a concise task prompt works best.
- Gotcha: the chat run loop re-queries the LLM after every code execution and only stops when the
  assistant returns a turn with **no** code block. A stub/mock LLM that always returns code will loop
  forever — make a mock return a plain-text final answer once it sees execution output.
