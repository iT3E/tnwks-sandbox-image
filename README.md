# tnwks-sandbox-image

The workload image of the OpenShell sandboxes of the tnwks agents. It is
`python:3.13-slim` plus git and the test tools of our repositories, so an
agent can run the checks of a repository in its sandbox before it pushes.

CI builds it as `ghcr.io/it3e/tnwks-sandbox-image` (public). A release tag
pushes `:<version>` and `:sha-<short>`; `main` builds without a push.

## What is in it

| Tool | Version | From |
| --- | --- | --- |
| Python | 3.13 (the base) | `docker.io/library/python:3.13-slim`, pinned by digest |
| git | Debian package of the base | apt, `--no-install-recommends` |
| pytest | 9.2.0 | PyPI wheel, `requirements.txt` |
| PyYAML | 6.0.4 | PyPI wheel, `requirements.txt` |
| ruff | 0.17.6 | PyPI wheel, `requirements.txt` |
| kustomize | v5.8.3 | `registry.k8s.io/kustomize/kustomize`, pinned by digest |
| kubeconform | v0.8.0 | `ghcr.io/yannh/kubeconform`, pinned by digest |

pytest brings iniconfig, packaging, pluggy and pygments, pinned in
`requirements.txt` too. There is no Node and no gh.

## The image contract

- **No network at run time.** A sandbox cannot reach PyPI, GitHub or a
  package mirror. Each tool is in the image. A check that needs anything else
  needs a new version of this image first.
- **Each version is pinned and checked.** The base, kustomize and
  kubeconform by tag and digest (the two tools are copied from the images of
  their projects); each Python package by version and the sha256 of its
  wheels (`pip --require-hashes`).
- **Nothing of an agent is in the image:** no config, no workspace, no state
  and no credential. OpenShell mounts the workspace at `/sandbox`; the image
  puts nothing there.
- **User and command are the base's.** The image sets no `USER`, no
  `WORKDIR` and no command.
- **linux/amd64 only**, the platform of the nodes.

## How versions move

Renovate opens the PRs, and each one moves a pin completely. No pin needs a
hand edit.

- **The images:** the tag and the digest of `python:3.13-slim`, of
  `registry.k8s.io/kustomize/kustomize` and of `ghcr.io/yannh/kubeconform`
  (the FROM lines of the Dockerfile, the dockerfile manager).
- **The Python packages:** each pin of `requirements.txt` (the
  pip_requirements manager). Renovate rewrites the hashes of the new version
  itself (hashin), with one line for each wheel.

Patch and digest updates automerge when CI is green; majors, 0.x minors and
image minors wait for a review (the presets of iT3E/github-workflows).
`bin/image-test` checks that each tool reports the pinned version.

## Develop

```sh
task precommit:init   # the hooks, once per clone
task test             # docker build, then bin/image-test
```

`AGENTS.md` has the change workflow (PRs, Changie fragments, releases).
