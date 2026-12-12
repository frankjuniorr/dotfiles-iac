# Changelog

## 1.3.1 - 2026-12-12

### Build and CI

- **release:** pass OpenRouter key to shared release workflow (#3) (c75b0d4)

## 1.3.0 - 2026-12-12

### Features

- **omarchy:** add Omarchy OS as a supported VM target (4e5115e)
- **tooling:** add beautiful_output callback plugin and pre-commit hook (1c8d713)
- **justfile:** overhaul recipes with granular VM lifecycle shortcuts (766bdca)
- **post-install:** make post-install idempotent with graceful shutdown (0a6dd15)
- **bootstrap:** add bootstrap role for guest setup (434260e)
- **justfile:** add interactive prompts and bootstrap/shutdown recipes (7539532)

### Bug fixes

- **roles:** improve idempotency, VM state handling, and task hygiene (db9d0b5)
- **create:** update Ubuntu discovery and VM CPU settings (c93df52)

### Refactoring

- **create:** move ISO URL resolution to shell scripts (c5f7c82)

### Documentation

- update README to reflect current stack and fix Proxmox host IP (4d94ad0)
- update CLAUDE.md and README.md for current setup (5393da0)

### Build and CI

- **release:** adopt shared release workflow (#2) (c5f2ca1)

### Chores

- remove Docker infrastructure (c339147)
- add .gitignore, CLAUDE.md, and replace CI workflow (b422c5a)

## 1.2 - 2025-05-03

### Other changes

- Improve Ubuntu download iso (7f3876d)

## 1.1 - 2025-03-03

### Other changes

- first commit (e2f5abc)
- Publish Docker image (ed1361c)
- Improve donwload iso files (8adb93f)

