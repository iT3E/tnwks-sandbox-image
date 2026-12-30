# Changelog

Notable changes to this repository, newest first. Each PR adds a Changie
fragment under `.changes/unreleased/`; merging to `main` releases them.

## v0.5.0 - 2026-12-30

### Changed

* Dependency updates, and a change of the Dockerfile goes to the model review

## v0.4.4 - 2026-12-28

### Fixed

* Dependency updates: fix(python): update pygments to 2.21.1 (#16)

## v0.4.3 - 2026-12-26

### Fixed

* Dependency updates: fix(python): update ruff to 0.17.8 (#13)

## v0.4.2 - 2026-12-26

### Fixed

* Dependency updates: chore(container): update image docker.io/library/python to 8ecf205 (#11)

## v0.4.1 - 2026-12-25

### Fixed

* Dependency updates: fix(python): update pyyaml to 6.0.5 (#12)

## v0.4.0 - 2026-12-21

### Added

* A tier file for the merge check and a CODEOWNERS file with the same owner-only paths, so that the reviewer App can review the agent pull requests here and a review ruleset can require the review of the owner on those paths (design 0011 of tnwks-coe).

## v0.3.2 - 2026-12-19

### Fixed

* Release: the caller passes RELEASE_APP_PRIVATE_KEY by name again, so the release job in the environment release gets its key.

### Security

* The release job takes RELEASE_APP_PRIVATE_KEY from the environment release, which deploys from main only, instead of a repository secret (github-workflows v1.17.0).

## v0.3.1 - 2026-12-18

### Security

* Privacy (PR) also posts "privacy / pr (shadow)" as a check run of the GitHub App tnwks-required-checks (shadow mode, required by no ruleset), with github-workflows v1.16.1.

## v0.3.0 - 2026-12-08

### Changed

* The workflows and Renovate presets move to github-workflows v1.13.1, which runs bin/privacy-check through bash

## v0.2.0 - 2026-12-07

### Changed

* app-repo-template v0.16.0 with privacy_environment: PRIVACY_TERMS comes from the environment privacy (main and v* tags only); a PR is checked on workflow_run by privacy-pr.yaml with main's checker, which posts the status privacy / pr. The workflows move to github-workflows v1.13.0

## v0.1.0 - 2026-12-07

### Added

* The sandbox image, python:3.13-slim with git, pytest, PyYAML, ruff, kustomize and kubeconform for sandboxes with no network. Each pin is a tag and digest or a hashed requirement that Renovate moves by itself.
