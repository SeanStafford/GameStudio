# GameStudio

Prototyping space for interactive experiences, games, and simulations.

## Setup

```bash
make venv
source .venv/bin/activate
make install
cp .env.example .env
```

## Usage

```bash
make help              # View all commands
make run GAME=name     # Run a game script
make format            # Auto-format code
make lint              # Check code style
```

## Structure

- `mygames/` - Main Python package
- `scripts/` - Runnable game scripts
- `notebooks/` - Jupyter notebooks for prototyping
- `data/` - Assets and working data (gitignored)
- `outs/` - Generated outputs (gitignored)
