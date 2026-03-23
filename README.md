# Project Starters

A collection of ready-to-use project starters designed to quickly bootstrap new applications with consistent structure, tooling, and best practices.

## Overview

This repository provides a set of **project starters**, each tailored for a specific stack or use case. Every starter includes everything needed to initialize a new project with minimal setup.

Each starter typically contains:

* A setup or installation script
* A docker environment with SSL support through Traefik
* Predefined dependencies
* Templates and boilerplate code

## Getting Started

1. Browse the available starters in this directory.
2. Choose the one that fits your needs.
3. Follow the instructions provided in the starter's own `README.md`.

Each starter is self-contained and may have its own requirements and setup steps.

## Goals

* Speed up project initialization
* Promote consistency across projects
* Encapsulate best practices per stack
* Reduce repetitive setup work

## Structure

```
project-starters/
  <starter-name>/
    README.md
    ...
```

Each subfolder represents a standalone project starter.

## Usage Philosophy

These starters aim to provide **everything required from development to production** out of the box.

The goal is for developers and teams to focus solely on building features, without having to spend time on initial setup, configuration, or infrastructure decisions.

Each starter should:

* Include a complete and production-ready foundation
* Cover common needs across development, testing, and deployment
* Minimize additional setup after initialization

## Contributing

When adding a new starter:

* Keep naming consistent and descriptive
* Include a clear `README.md` with setup instructions
* Ensure the setup process is simple and reproducible
* Avoid unnecessary complexity

## Repository Requirements

This repository requires **GitHub → Settings → Actions → General → Workflow permissions** to be set to **"Read and write permissions"** for CI workflows to function correctly.

Forks inherit this CI automatically. If you detach your fork into a standalone repository, make sure to apply this setting manually.

## License

This project is licensed under the MIT License. See the [LICENSE](./LICENSE) file for details.

