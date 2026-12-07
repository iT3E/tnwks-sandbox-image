"""The image test: the tools of the image and the versions that they report.

The tests use the standard library only. They read the image under test from
the environment variable IMAGE_REF, which bin/image-test sets. Each container
runs with no network, as a sandbox does.
"""

import json
import os
import re
import subprocess
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
IMAGE_REF = os.environ.get("IMAGE_REF", "")
DOCKERFILE = (REPO / "Dockerfile").read_text()
REQUIREMENTS = (REPO / "requirements.txt").read_text()


def from_refs():
    """The image refs of the FROM lines of the Dockerfile, in order."""
    return re.findall(r"^FROM\s+(\S+)", DOCKERFILE, re.MULTILINE)


def stages():
    """The named stages of the Dockerfile, as {name: image ref}."""
    return {
        name: ref
        for ref, name in re.findall(
            r"^FROM\s+(\S+)\s+AS\s+(\S+)\s*$", DOCKERFILE, re.MULTILINE
        )
    }


def stage_tag(name):
    """The tag of the image of a named stage (the part between : and @)."""
    ref = stages()[name].split("@")[0]
    return ref.rsplit(":", 1)[1]


def requirement_pins():
    """The pins of requirements.txt, as {normalized name: version}."""
    pins = {}
    for name, version in re.findall(
        r"^([A-Za-z0-9_.-]+)==(\S+)", REQUIREMENTS, re.MULTILINE
    ):
        pins[re.sub(r"[-_.]+", "-", name).lower()] = version
    return pins


def strip_v(version):
    return version[1:] if version.startswith("v") else version


def run(*args, entrypoint=None):
    """Run a command in a new container of the image, with no network."""
    cmd = ["docker", "run", "--rm", "--network", "none"]
    if entrypoint:
        cmd += ["--entrypoint", entrypoint]
    cmd += [IMAGE_REF, *args]
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
    if proc.returncode != 0:
        raise AssertionError(
            f"{' '.join(args)} exited {proc.returncode}: {proc.stderr.strip()}"
        )
    return proc.stdout.strip()


class Pins(unittest.TestCase):
    """The pins themselves. These checks need no image."""

    def test_each_image_has_a_tag_and_a_digest(self):
        for ref in from_refs():
            self.assertRegex(ref, r"^[^@\s]+:[^:@/\s]+@sha256:[0-9a-f]{64}$", ref)

    def test_each_tool_stage_has_a_version_tag(self):
        for name in ("kustomize", "kubeconform"):
            self.assertRegex(stage_tag(name), r"^v\d+\.\d+\.\d+$", name)

    def test_each_requirement_has_one_version_and_a_hash(self):
        blocks = [
            b for b in re.split(r"\n(?=[A-Za-z])", REQUIREMENTS) if "==" in b
        ]
        self.assertEqual(len(blocks), len(requirement_pins()))
        for block in blocks:
            self.assertRegex(block, r"--hash=sha256:[0-9a-f]{64}", block)
        for name in ("pytest", "pyyaml", "ruff"):
            self.assertIn(name, requirement_pins())


@unittest.skipUnless(IMAGE_REF, "IMAGE_REF is not set (bin/image-test sets it)")
class Image(unittest.TestCase):
    """The tools in the built image."""

    def test_git(self):
        self.assertRegex(run("git", "--version"), r"^git version \d+\.\d+")

    def test_python_is_3_13(self):
        self.assertRegex(run("python3", "--version"), r"^Python 3\.13\.\d+$")

    def test_pytest_reports_the_pin(self):
        out = run("pytest", "--version")
        self.assertEqual(out.split()[-1], requirement_pins()["pytest"], out)

    def test_ruff_reports_the_pin(self):
        out = run("ruff", "--version")
        self.assertEqual(out.split()[-1], requirement_pins()["ruff"], out)

    def test_yaml_imports(self):
        out = run("python3", "-c", "import yaml; print(yaml.__version__)")
        self.assertEqual(out, requirement_pins()["pyyaml"])

    def test_each_python_package_is_at_its_pin(self):
        out = run("python3", "-m", "pip", "list", "--format=json")
        installed = {
            re.sub(r"[-_.]+", "-", p["name"]).lower(): p["version"]
            for p in json.loads(out)
        }
        for name, version in requirement_pins().items():
            self.assertEqual(installed.get(name), version, name)

    def test_kustomize_reports_the_pin(self):
        out = run("kustomize", "version")
        want = stage_tag("kustomize")
        self.assertEqual(strip_v(out), strip_v(want), out)

    def test_kubeconform_reports_the_pin(self):
        out = run("kubeconform", "-v")
        want = stage_tag("kubeconform")
        self.assertEqual(strip_v(out), strip_v(want), out)

    def test_sandbox_holds_nothing(self):
        out = run(
            "-c",
            "if [ -e /sandbox ]; then ls -A /sandbox; fi",
            entrypoint="/bin/sh",
        )
        self.assertEqual(out, "", "the image puts files under /sandbox")

    def test_no_user_and_no_workdir(self):
        proc = subprocess.run(
            ["docker", "image", "inspect", IMAGE_REF],
            capture_output=True,
            text=True,
            check=True,
        )
        config = json.loads(proc.stdout)[0]["Config"]
        self.assertIn(config.get("User") or "", ("", "root", "0"))
        self.assertNotEqual(config.get("WorkingDir") or "", "/sandbox")


if __name__ == "__main__":
    unittest.main()
