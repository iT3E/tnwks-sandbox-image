# Changelog

Notable changes to this repository, newest first. Each PR adds a Changie
fragment under `.changes/unreleased/`; merging to `main` releases them.

## v0.1.0 - 2026-12-07

### Added

* The sandbox image, python:3.13-slim with git, pytest, PyYAML, ruff, kustomize and kubeconform for sandboxes with no network. Each pin is a tag and digest or a hashed requirement that Renovate moves by itself.
