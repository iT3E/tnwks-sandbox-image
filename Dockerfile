# syntax=docker/dockerfile:1

# The workload image of the OpenShell sandboxes of the tnwks agents: Python
# 3.13 slim, git, and the test tools of our repositories. An agent clones a
# repository in its sandbox and runs the checks of that repository before it
# pushes. The sandbox has no network at run time, so each tool is in the
# image. Nothing of an agent is in it: no config, no workspace, no state and
# no credential. README.md has the image contract.

# The base, at one tag and its digest: the image that the sandboxes ran before
# this one. Renovate moves the digest.
FROM docker.io/library/python:3.13-slim@sha256:e48f59cdba69a3cbd9ed2cf0f348d90d45a8d350d98134cf1070bc106ee9ed90 AS base

# ---- the static tools ----
# kustomize and kubeconform, each the static linux amd64 build from its GitHub
# release, checked against the sha256 that the checksum file of that release
# lists. The base has no curl, so Python fetches the files. Renovate moves a
# version (the comment above it), but not the sha256: take the new line from
# the checksum file of the release in the same PR, or sha256sum -c fails the
# build. Each binary must report the pinned version.
FROM base AS tools
# renovate: datasource=github-releases depName=kubernetes-sigs/kustomize
ARG KUSTOMIZE_VERSION=v5.8.3
ARG KUSTOMIZE_SHA256=cb9e31198d3f63b44848bd0afc4c8efc56e6cfef9c93a4a39a211940e6decd61
# renovate: datasource=github-releases depName=yannh/kubeconform
ARG KUBECONFORM_VERSION=v0.8.0
ARG KUBECONFORM_SHA256=9bc2bffbf71f261128533edaf912153948b7ff238f9a531ae6d34466ec287883
RUN set -eu; \
    fetch() { python3 -c 'import sys, urllib.request; urllib.request.urlretrieve(sys.argv[1], sys.argv[2])' "$1" "$2"; }; \
    mkdir -p /tmp/tools /out; \
    cd /tmp/tools; \
    fetch "https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2F${KUSTOMIZE_VERSION}/kustomize_${KUSTOMIZE_VERSION}_linux_amd64.tar.gz" kustomize.tar.gz; \
    echo "${KUSTOMIZE_SHA256}  kustomize.tar.gz" | sha256sum -c -; \
    tar -xzf kustomize.tar.gz -C /out kustomize; \
    fetch "https://github.com/yannh/kubeconform/releases/download/${KUBECONFORM_VERSION}/kubeconform-linux-amd64.tar.gz" kubeconform.tar.gz; \
    echo "${KUBECONFORM_SHA256}  kubeconform.tar.gz" | sha256sum -c -; \
    tar -xzf kubeconform.tar.gz -C /out kubeconform; \
    chmod 0755 /out/kustomize /out/kubeconform; \
    chown root:root /out/kustomize /out/kubeconform; \
    test "$(/out/kustomize version | sed 's/^v//')" = "${KUSTOMIZE_VERSION#v}"; \
    test "$(/out/kubeconform -v | sed 's/^v//')" = "${KUBECONFORM_VERSION#v}"

# ---- the image ----
FROM base

# git, so that an agent can clone, diff and commit in its workspace. The base
# has ca-certificates already; the install keeps them if it ever drops them.
RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends git ca-certificates; \
    rm -rf /var/lib/apt/lists/*

# The Python test tools: pytest, PyYAML and ruff, each at one version and the
# sha256 of its wheel (requirements.txt). With --require-hashes pip installs
# nothing that the file does not list, and no file with another hash.
COPY requirements.txt /tmp/requirements.txt
RUN set -eu; \
    pip install --no-cache-dir --disable-pip-version-check --root-user-action=ignore \
      --require-hashes --only-binary :all: -r /tmp/requirements.txt; \
    pip check; \
    rm /tmp/requirements.txt

COPY --from=tools /out/kustomize /out/kubeconform /usr/local/bin/

# No USER and no WORKDIR: the base sets neither, and OpenShell mounts the
# workspace at /sandbox at run time. The image puts nothing there.
