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
| kustomize | v5.8.3 | static linux amd64 build of the GitHub release |
| kubeconform | v0.8.0 | static linux amd64 build of the GitHub release |

pytest brings iniconfig, packaging, pluggy and pygments, pinned in
`requirements.txt` too. There is no Node and no gh.

## The image contract

- **No network at run time.** A sandbox cannot reach PyPI, GitHub or a
  package mirror. Each tool is in the image. A check that needs anything else
  needs a new version of this image first.
- **Each version is pinned and checked.** The base by digest; each Python
  package by version and the sha256 of its wheel (`pip --require-hashes`);
  kustomize and kubeconform by version and the sha256 from the checksum file
  of their release (`sha256sum -c` in the build).
- **Nothing of an agent is in the image:** no config, no workspace, no state
  and no credential. OpenShell mounts the workspace at `/sandbox`; the image
  puts nothing there.
- **User and command are the base's.** The image sets no `USER`, no
  `WORKDIR` and no command.
- **linux/amd64 only**, the platform of the nodes.

## How versions move

Renovate opens the PRs:

- **The base:** the digest of `python:3.13-slim` (the Dockerfile manager).
- **The Python packages:** each pin of `requirements.txt`. If a PR leaves
  the hash of the old wheel, pip refuses the install and the build fails: set
  the sha256 of the new wheel for CPython 3.13 on manylinux x86_64 (or the
  py3-none wheel) from PyPI in the same PR.
- **kustomize and kubeconform:** the `# renovate:` comment above each
  `ARG <TOOL>_VERSION` in the Dockerfile. Renovate cannot move the sha256:
  take the line of `kustomize_<version>_linux_amd64.tar.gz` from
  `checksums.txt` of the kustomize release, or of
  `kubeconform-linux-amd64.tar.gz` from `CHECKSUMS` of the kubeconform
  release, into the `ARG <TOOL>_SHA256` of the same PR. These PRs never merge
  by themselves.

`bin/image-test` checks that each tool reports the pinned version.

## Develop

```sh
task precommit:init   # the hooks, once per clone
task test             # docker build, then bin/image-test
```

`AGENTS.md` has the change workflow (PRs, Changie fragments, releases).
