# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

# The workload image of the OpenShell sandboxes of the tnwks agents: Python
# 3.13 slim, git, and the test tools of our repositories. An agent clones a
# repository in its sandbox and runs the checks of that repository before it
# pushes. The sandbox has no network at run time, so each tool is in the
# image. Nothing of an agent is in it: no config, no workspace, no state and
# no credential. README.md has the image contract.
#
# Each pin here is a tag and its digest, and Renovate moves both in one PR.

# kustomize, from the image of the kustomize project at one release and its
# digest. The project publishes it for linux/amd64 only, as one manifest.
# The binary is /app/kustomize (the entrypoint of that image).
FROM registry.k8s.io/kustomize/kustomize:v5.8.3@sha256:429eda4a1c76a7de458d0c4ca3ded9b5d764899ff6bdaeccc1d98b1b6ee873e4 AS kustomize

# kubeconform, from the image of the kubeconform project at one release and
# its digest (the index of its platforms). That image is FROM scratch with the
# static binary at /kubeconform.
FROM ghcr.io/yannh/kubeconform:v0.8.0@sha256:faffaf43f95aa6425306e1ab8d6fcad72acb9049158f38e574c085ea1ec0f64e AS kubeconform

# The base, at one tag and its digest: the image that the sandboxes ran before
# this one.
FROM docker.io/library/python:3.13-slim@sha256:e48f59cdba69a3cbd9ed2cf0f348d90d45a8d350d98134cf1070bc106ee9ed90

# git, so that an agent can clone, diff and commit in its workspace. The base
# has ca-certificates already; the install keeps them if it ever drops them.
RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends git ca-certificates; \
    rm -rf /var/lib/apt/lists/*

# The Python test tools: pytest, PyYAML and ruff, each at one version and the
# sha256 of its wheels (requirements.txt). With --require-hashes pip installs
# nothing that the file does not list, and no file with another hash.
COPY requirements.txt /tmp/requirements.txt
RUN set -eu; \
    pip install --no-cache-dir --disable-pip-version-check --root-user-action=ignore \
      --require-hashes --only-binary :all: -r /tmp/requirements.txt; \
    pip check; \
    rm /tmp/requirements.txt

# The static tools. The build runs each once, so a binary that does not run
# on this base fails the build, and the build log shows each version.
# tests/test_image.py checks that each reports the version of its tag.
COPY --from=kustomize /app/kustomize /usr/local/bin/kustomize
COPY --from=kubeconform /kubeconform /usr/local/bin/kubeconform
RUN set -eu; \
    echo "kustomize $(kustomize version)"; \
    echo "kubeconform $(kubeconform -v)"

# No USER and no WORKDIR: the base sets neither, and OpenShell mounts the
# workspace at /sandbox at run time. The image puts nothing there.
