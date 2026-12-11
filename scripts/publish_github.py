#!/usr/bin/env python3
"""Publish one committed local tree to GitHub through Composio (stdlib only).

Why this exists: only the Composio connected account `github_refind-kalong`
holds the intended GitHub credentials for mofakkharul-29/notice-101. The
machine's normal git/gh credentials belong to another account and must not be
used or changed. This tool never reads, extracts or prints tokens.

Default is a SAFE DRY RUN: local checks + read-only GitHub GETs + a plan.
Writes happen only with --publish:

  1. POST /git/blobs     (base64) for changed binary/large files only
  2. POST /git/trees     full exact file list (no base_tree), changed UTF-8
                         files inline, unchanged files reused by path+sha
  3. POST /git/commits   parent = current remote main, explicit
                         author/committer Mofakkharul Islam
  4. PATCH /git/refs/heads/main  force=false (fast-forward only)
  5. Read back main: branch SHA and tree SHA must match exactly.

The remote commit is created by the API with a different parent than the
local (signed) commit, so no local signature is attached and GitHub will not
mark it "Verified". The tree is byte-identical to the local commit's tree
(checked by SHA). No force push, ref deletion, tag or release is ever made.

Usage:
  python3 scripts/publish_github.py                 # dry run of HEAD
  python3 scripts/publish_github.py --ref <commit>  # dry run of a commit
  python3 scripts/publish_github.py --publish [--message "..."]
  python3 scripts/publish_github.py --local-only    # no network at all
  python3 scripts/publish_github.py --self-test     # offline unit tests
"""

from __future__ import annotations

import argparse
import base64
import json
import re
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path, PurePosixPath
from typing import Any, Callable, Protocol

OWNER = "mofakkharul-29"
REPO = "notice-101"
BRANCH = "main"
EXPECTED_LOGIN = "mofakkharul-29"
COMPOSIO_TOOLKIT = "github"
COMPOSIO_ACCOUNT = "github_refind-kalong"
AUTHOR_NAME = "Mofakkharul Islam"
AUTHOR_EMAIL = "mofakkharulislam29.info@gmail.com"
API = "https://api.github.com"

INLINE_MAX_BYTES = 256 * 1024
GET_ATTEMPTS = 3
DEFAULT_TIMEOUT = 60

ALLOWED_MODES = {"100644", "100755"}
# Tracked paths that must never be uploaded. Any match aborts the run (the
# remote tree must equal the local tree, so silently skipping is not allowed).
FORBIDDEN_DIRS = {".git", "build", ".dart_tool", ".gradle", ".idea", ".fvm"}
FORBIDDEN_NAMES = {
    ".env",
    ".netrc",
    "key.properties",
    "local.properties",
    "google-services.json",
    "GoogleService-Info.plist",
    "credentials.json",
    "service-account.json",
    "settings.local.json",
    "id_rsa",
    "id_ed25519",
}
FORBIDDEN_SUFFIXES = (".jks", ".keystore", ".p12", ".pem", ".key", ".env")

EXIT_OK = 0
EXIT_ERROR = 1
EXIT_USAGE = 2
EXIT_MISMATCH = 3

_SECRETISH = re.compile(
    r"(gh[pousr]_[A-Za-z0-9]{10,}|x-access-token[^\s@]*|"
    r"https?://[^/\s:@]+:[^@\s]+@|[Bb]earer\s+\S+|token\s+\S+)"
)


class PublishError(Exception):
    """Expected failure with a safe, user-facing message."""

    def __init__(self, message: str, code: int = EXIT_ERROR) -> None:
        super().__init__(message)
        self.code = code


def redact(text: str, limit: int = 240) -> str:
    """Never echo anything that could be a credential; keep it short."""
    cleaned = _SECRETISH.sub("[redacted]", text.replace("\n", " ").strip())
    return cleaned[:limit]


# --------------------------------------------------------------------- local


@dataclass(frozen=True)
class TreeEntry:
    mode: str
    sha: str
    path: str


def run_git(root: Path, *args: str, timeout: int = DEFAULT_TIMEOUT) -> bytes:
    try:
        result = subprocess.run(
            ["git", *args],
            cwd=root,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired as error:
        raise PublishError(f"git {args[0]} timed out") from error
    if result.returncode != 0:
        detail = redact(result.stderr.decode("utf-8", "replace"))
        raise PublishError(f"git {args[0]} failed: {detail}")
    return result.stdout


def git_text(root: Path, *args: str) -> str:
    return run_git(root, *args).decode("utf-8").strip()


def parse_ls_tree(raw: bytes) -> list[TreeEntry]:
    """Parses `git ls-tree -r -z --full-tree` output."""
    entries: list[TreeEntry] = []
    for record in raw.split(b"\0"):
        if not record:
            continue
        meta, _, path = record.partition(b"\t")
        mode, kind, sha = meta.decode("ascii").split(" ")
        path_text = path.decode("utf-8")
        if kind != "blob":
            raise PublishError(
                f"Refusing non-blob entry ({kind}) at {path_text!r}; "
                "submodules are not supported."
            )
        entries.append(TreeEntry(mode=mode, sha=sha, path=path_text))
    return entries


def validate_entries(entries: list[TreeEntry]) -> None:
    problems: list[str] = []
    for entry in entries:
        parts = PurePosixPath(entry.path).parts
        name = parts[-1]
        if entry.mode == "120000":
            problems.append(f"symlink not allowed: {entry.path}")
        elif entry.mode not in ALLOWED_MODES:
            problems.append(f"unsupported mode {entry.mode}: {entry.path}")
        if entry.path.startswith("/") or ".." in parts:
            problems.append(f"unsafe path: {entry.path}")
        if any(part in FORBIDDEN_DIRS for part in parts[:-1]):
            problems.append(f"forbidden directory: {entry.path}")
        if name in FORBIDDEN_NAMES or name.endswith(FORBIDDEN_SUFFIXES):
            problems.append(f"secret-like file: {entry.path}")
    if problems:
        raise PublishError(
            "Tracked files rejected:\n  " + "\n  ".join(sorted(problems))
        )


def verify_local_repo(root: Path) -> None:
    top = Path(git_text(root, "rev-parse", "--show-toplevel")).resolve()
    if top != root.resolve():
        raise PublishError(f"Run from the repository root ({top}).")
    if git_text(root, "rev-parse", "--show-object-format") != "sha1":
        raise PublishError("Only SHA-1 repositories are supported.")
    url = git_text(root, "remote", "get-url", "origin")
    match = re.search(r"github\.com[:/]([^/]+)/([^/]+?)(?:\.git)?/?$", url)
    if not match or (match.group(1), match.group(2)) != (OWNER, REPO):
        raise PublishError(
            f"origin must be github.com/{OWNER}/{REPO} (refusing other remotes)."
        )


@dataclass(frozen=True)
class LocalCommit:
    sha: str
    tree: str
    message: str
    author_date: str
    committer_date: str
    entries: list[TreeEntry]


def read_local_commit(root: Path, ref: str) -> LocalCommit:
    sha = git_text(root, "rev-parse", "--verify", f"{ref}^{{commit}}")
    tree = git_text(root, "rev-parse", f"{sha}^{{tree}}")
    message = run_git(root, "log", "-1", "--format=%B", sha).decode("utf-8")
    author_date = git_text(root, "log", "-1", "--format=%aI", sha)
    committer_date = git_text(root, "log", "-1", "--format=%cI", sha)
    entries = parse_ls_tree(run_git(root, "ls-tree", "-r", "-z", "--full-tree", sha))
    validate_entries(entries)
    return LocalCommit(
        sha=sha,
        tree=tree,
        message=message.strip() + "\n",
        author_date=author_date,
        committer_date=committer_date,
        entries=entries,
    )


def read_blob(root: Path, sha: str) -> bytes:
    return run_git(root, "cat-file", "blob", sha)


def as_inline_text(data: bytes) -> str | None:
    """UTF-8 text that round-trips exactly can be sent inline."""
    if len(data) > INLINE_MAX_BYTES or b"\0" in data:
        return None
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        return None
    return text if text.encode("utf-8") == data else None


# ------------------------------------------------------------------- remote


class Transport(Protocol):
    def get(self, path: str) -> Any: ...

    def write(self, method: str, path: str, payload: dict[str, Any]) -> Any: ...


class ComposioTransport:
    """GitHub REST via `composio proxy` with the fixed connected account.

    GETs are retried on transport failure; writes are attempted once.
    Responses are parsed and never printed raw.
    """

    def __init__(self, timeout: int = DEFAULT_TIMEOUT) -> None:
        self.timeout = timeout

    def _command(self, method: str, path: str) -> list[str]:
        return [
            "composio",
            "proxy",
            f"{API}{path}",
            "--toolkit",
            COMPOSIO_TOOLKIT,
            "--account",
            COMPOSIO_ACCOUNT,
            "-X",
            method,
            "-H",
            "Accept: application/vnd.github+json",
            "-H",
            "X-GitHub-Api-Version: 2022-11-28",
        ]

    def _parse(self, method: str, path: str, result: subprocess.CompletedProcess[bytes]) -> Any:
        if result.returncode != 0:
            detail = redact(result.stderr.decode("utf-8", "replace"))
            raise _TransportFailure(f"{method} {path}: composio exit {result.returncode} {detail}")
        try:
            return json.loads(result.stdout.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as error:
            raise _TransportFailure(
                f"{method} {path}: non-JSON response ({len(result.stdout)} bytes)"
            ) from error

    def get(self, path: str) -> Any:
        last: Exception | None = None
        for attempt in range(1, GET_ATTEMPTS + 1):
            try:
                result = subprocess.run(
                    self._command("GET", path),
                    stdin=subprocess.DEVNULL,  # inherited stdin can hang
                    capture_output=True,
                    timeout=self.timeout,
                    check=False,
                )
                return self._parse("GET", path, result)
            except (subprocess.TimeoutExpired, _TransportFailure) as error:
                last = error
                if attempt < GET_ATTEMPTS:
                    time.sleep(2 ** (attempt - 1))
        raise PublishError(f"GET {path} failed after {GET_ATTEMPTS} attempts: {redact(str(last))}")

    def write(self, method: str, path: str, payload: dict[str, Any]) -> Any:
        command = self._command(method, path) + [
            "-H",
            "Content-Type: application/json",
            "-d",
            "-",
        ]
        try:
            result = subprocess.run(
                command,
                input=json.dumps(payload).encode("utf-8"),
                capture_output=True,
                timeout=self.timeout,
                check=False,
            )
        except subprocess.TimeoutExpired as error:
            raise PublishError(
                f"{method} {path} timed out; NOT retried. Inspect GitHub state "
                "before running again."
            ) from error
        try:
            return self._parse(method, path, result)
        except _TransportFailure as error:
            raise PublishError(f"{redact(str(error))}; NOT retried.") from error


class _TransportFailure(Exception):
    pass


def require(response: Any, *keys: str, what: str) -> dict[str, Any]:
    """Returns the response if it has [keys]; otherwise a safe error."""
    if isinstance(response, dict) and all(k in response for k in keys):
        return response
    message = ""
    if isinstance(response, dict):
        message = redact(str(response.get("message", "")), 160)
        status = response.get("status")
        if status:
            message = f"{status} {message}"
    raise PublishError(f"Unexpected GitHub response for {what}: {message or 'missing fields'}")


@dataclass(frozen=True)
class RemoteState:
    head_sha: str
    head_tree: str
    blobs_by_path: dict[str, str]
    tree_truncated: bool


def verify_remote(transport: Transport) -> None:
    user = require(transport.get("/user"), "login", what="authenticated user")
    print(f"github login: {user['login']}")
    if user["login"] != EXPECTED_LOGIN:
        raise PublishError(f"Authenticated as {user['login']!r}, expected {EXPECTED_LOGIN!r}.")
    repo = require(
        transport.get(f"/repos/{OWNER}/{REPO}"),
        "full_name",
        "private",
        "owner",
        what="repository",
    )
    print(f"repository: {repo['full_name']} private={repo['private']}")
    owner_login = repo["owner"].get("login") if isinstance(repo["owner"], dict) else None
    if repo["full_name"] != f"{OWNER}/{REPO}" or owner_login != OWNER:
        raise PublishError("Repository owner/name mismatch.")
    if repo["private"] is not True:
        raise PublishError("Repository is not private; refusing to publish.")


def read_remote_state(transport: Transport) -> RemoteState:
    ref = require(
        transport.get(f"/repos/{OWNER}/{REPO}/git/ref/heads/{BRANCH}"),
        "object",
        what=f"refs/heads/{BRANCH}",
    )
    head_sha = ref["object"]["sha"]
    commit = require(
        transport.get(f"/repos/{OWNER}/{REPO}/git/commits/{head_sha}"),
        "tree",
        what="remote head commit",
    )
    head_tree = commit["tree"]["sha"]
    tree = require(
        transport.get(f"/repos/{OWNER}/{REPO}/git/trees/{head_tree}?recursive=1"),
        "tree",
        what="remote tree",
    )
    blobs = {
        item["path"]: item["sha"]
        for item in tree["tree"]
        if item.get("type") == "blob" and "path" in item and "sha" in item
    }
    return RemoteState(
        head_sha=head_sha,
        head_tree=head_tree,
        blobs_by_path=blobs,
        tree_truncated=bool(tree.get("truncated")),
    )


# --------------------------------------------------------------------- plan


@dataclass
class Plan:
    tree_items: list[dict[str, Any]]
    reused: list[str]
    inline: list[str]
    uploads: list[TreeEntry]


def build_plan(
    entries: list[TreeEntry],
    remote_blobs: dict[str, str],
    read: Callable[[str], bytes],
) -> Plan:
    """Builds the exact tree payload. Upload items get their sha later."""
    plan = Plan(tree_items=[], reused=[], inline=[], uploads=[])
    for entry in sorted(entries, key=lambda e: e.path):
        item: dict[str, Any] = {"path": entry.path, "mode": entry.mode, "type": "blob"}
        if remote_blobs.get(entry.path) == entry.sha:
            item["sha"] = entry.sha
            plan.reused.append(entry.path)
        else:
            text = as_inline_text(read(entry.sha))
            if text is not None:
                item["content"] = text
                plan.inline.append(entry.path)
            else:
                # Uploaded as a base64 blob first; sha verified equal.
                item["sha"] = entry.sha
                plan.uploads.append(entry)
        plan.tree_items.append(item)
    return plan


def commit_payload(local: LocalCommit, tree_sha: str, parent: str, message: str) -> dict[str, Any]:
    return {
        "message": message,
        "tree": tree_sha,
        "parents": [parent],
        "author": {"name": AUTHOR_NAME, "email": AUTHOR_EMAIL, "date": local.author_date},
        "committer": {
            "name": AUTHOR_NAME,
            "email": AUTHOR_EMAIL,
            "date": local.committer_date,
        },
    }


# ------------------------------------------------------------------ publish


def publish(
    root: Path,
    transport: Transport,
    local: LocalCommit,
    remote: RemoteState,
    plan: Plan,
    message: str,
) -> int:
    base = f"/repos/{OWNER}/{REPO}"

    for entry in plan.uploads:
        data = read_blob(root, entry.sha)
        blob = require(
            transport.write(
                "POST",
                f"{base}/git/blobs",
                {"content": base64.b64encode(data).decode("ascii"), "encoding": "base64"},
            ),
            "sha",
            what=f"blob {entry.path}",
        )
        if blob["sha"] != entry.sha:
            raise PublishError(f"Blob sha mismatch for {entry.path}; stopping.", EXIT_MISMATCH)
        print(f"uploaded blob: {entry.path} {entry.sha[:12]}")

    tree = require(
        transport.write("POST", f"{base}/git/trees", {"tree": plan.tree_items}),
        "sha",
        what="tree",
    )
    print(f"remote tree: {tree['sha']}")
    if tree["sha"] != local.tree:
        raise PublishError(
            f"Remote tree {tree['sha']} != local tree {local.tree}; nothing was "
            "committed or moved.",
            EXIT_MISMATCH,
        )

    commit = require(
        transport.write(
            "POST",
            f"{base}/git/commits",
            commit_payload(local, tree["sha"], remote.head_sha, message),
        ),
        "sha",
        "tree",
        what="commit",
    )
    print(f"remote commit: {commit['sha']} (parent {remote.head_sha})")
    if commit["tree"]["sha"] != local.tree:
        raise PublishError("Created commit has the wrong tree; ref NOT moved.", EXIT_MISMATCH)

    ref = require(
        transport.write(
            "PATCH",
            f"{base}/git/refs/heads/{BRANCH}",
            {"sha": commit["sha"], "force": False},
        ),
        "object",
        what="ref update",
    )
    print(f"ref update response: {ref['object'].get('sha')}")

    # Readback (GET only). On failure, report; never repeat the writes.
    try:
        after = read_remote_state(transport)
    except PublishError as error:
        raise PublishError(
            f"Readback failed ({error}). Writes were NOT repeated; inspect "
            f"refs/heads/{BRANCH} manually before any rerun.",
            EXIT_MISMATCH,
        ) from error
    print(f"readback {BRANCH}: {after.head_sha} tree {after.head_tree}")
    if after.head_sha != commit["sha"] or after.head_tree != local.tree:
        print("MISMATCH: remote branch does not equal the published commit/tree.")
        return EXIT_MISMATCH
    print("OK: remote main matches the published commit and local tree exactly.")
    return EXIT_OK


# --------------------------------------------------------------------- main


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--ref", default="HEAD", help="local commit to publish (default HEAD)")
    parser.add_argument("--message", help="remote commit message (default: local message)")
    parser.add_argument("--publish", action="store_true", help="perform writes (default: dry run)")
    parser.add_argument("--local-only", action="store_true", help="skip all network calls")
    parser.add_argument("--timeout", type=int, default=DEFAULT_TIMEOUT, help="seconds per call")
    parser.add_argument("--self-test", action="store_true", help="run offline unit tests")
    args = parser.parse_args(argv)

    if args.self_test:
        return _self_test()
    if args.publish and args.local_only:
        parser.error("--publish cannot be combined with --local-only")
    if args.message is not None and not args.message.strip():
        parser.error("--message must not be empty")

    root = Path(__file__).resolve().parent.parent
    try:
        verify_local_repo(root)
        local = read_local_commit(root, args.ref)
        message = (args.message.strip() + "\n") if args.message else local.message
        print(f"mode: {'PUBLISH' if args.publish else 'dry run'}")
        print(f"local commit: {local.sha} tree {local.tree} files {len(local.entries)}")

        if args.local_only:
            plan = build_plan(local.entries, {}, lambda sha: read_blob(root, sha))
            _print_plan(plan)
            print("local-only: no GitHub calls made.")
            return EXIT_OK

        transport = ComposioTransport(timeout=args.timeout)
        verify_remote(transport)
        remote = read_remote_state(transport)
        print(f"remote {BRANCH}: {remote.head_sha} tree {remote.head_tree}")
        if remote.head_tree == local.tree:
            print("Remote main already has this exact tree; nothing to publish.")
            return EXIT_OK
        reusable = {} if remote.tree_truncated else remote.blobs_by_path
        plan = build_plan(local.entries, reusable, lambda sha: read_blob(root, sha))
        _print_plan(plan)
        if not args.publish:
            print("dry run: no writes made. Re-run with --publish to apply.")
            return EXIT_OK
        return publish(root, transport, local, remote, plan, message)
    except PublishError as error:
        print(f"error: {error}", file=sys.stderr)
        return error.code
    except KeyboardInterrupt:
        print("interrupted", file=sys.stderr)
        return EXIT_ERROR


def _print_plan(plan: Plan) -> None:
    print(
        f"plan: {len(plan.tree_items)} files, {len(plan.reused)} reused, "
        f"{len(plan.inline)} inline text, {len(plan.uploads)} binary blob uploads"
    )
    for entry in plan.uploads:
        print(f"  upload: {entry.path}")


# ---------------------------------------------------------------- self-test


def _self_test() -> int:
    import tempfile
    import unittest

    class FakeTransport:
        def __init__(self, responses: dict[str, Any]) -> None:
            self.responses = responses
            self.writes: list[tuple[str, str, dict[str, Any]]] = []

        def get(self, path: str) -> Any:
            return self.responses[path]

        def write(self, method: str, path: str, payload: dict[str, Any]) -> Any:
            self.writes.append((method, path, payload))
            return {}

    def git(cwd: Path, *args: str) -> str:
        return subprocess.run(
            ["git", *args],
            cwd=cwd,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            check=True,
        ).stdout.decode().strip()

    class Tests(unittest.TestCase):
        def setUp(self) -> None:
            self.tmp = tempfile.TemporaryDirectory()
            self.root = Path(self.tmp.name)
            git(self.root, "init", "-q")
            git(self.root, "config", "user.name", "Test")
            git(self.root, "config", "user.email", "test@example.invalid")
            git(self.root, "config", "commit.gpgsign", "false")
            (self.root / "lib").mkdir()
            (self.root / "lib/a.dart").write_text("// a\n", encoding="utf-8")
            (self.root / "bn.json").write_text('{"t":"নোটিশ"}\n', encoding="utf-8")
            (self.root / "font.ttf").write_bytes(b"\x00\x01binary\xff")
            (self.root / "run.sh").write_text("#!/bin/sh\n", encoding="utf-8")
            (self.root / "run.sh").chmod(0o755)
            (self.root / "untracked.txt").write_text("nope", encoding="utf-8")
            git(self.root, "add", "lib/a.dart", "bn.json", "font.ttf", "run.sh")
            git(self.root, "commit", "-q", "-m", "init")

        def tearDown(self) -> None:
            self.tmp.cleanup()

        def local(self) -> LocalCommit:
            return read_local_commit(self.root, "HEAD")

        def test_ls_tree_only_tracked_with_modes(self) -> None:
            local = self.local()
            paths = {e.path: e.mode for e in local.entries}
            self.assertEqual(
                paths,
                {
                    "bn.json": "100644",
                    "font.ttf": "100644",
                    "lib/a.dart": "100644",
                    "run.sh": "100755",
                },
            )

        def test_plan_inline_text_upload_binary_reuse_unchanged(self) -> None:
            local = self.local()
            by_path = {e.path: e.sha for e in local.entries}
            plan = build_plan(
                local.entries,
                {"lib/a.dart": by_path["lib/a.dart"], "bn.json": "0" * 40},
                lambda sha: read_blob(self.root, sha),
            )
            self.assertEqual(plan.reused, ["lib/a.dart"])
            self.assertEqual(plan.inline, ["bn.json", "run.sh"])
            self.assertEqual([e.path for e in plan.uploads], ["font.ttf"])
            items = {i["path"]: i for i in plan.tree_items}
            self.assertEqual(items["bn.json"]["content"], '{"t":"নোটিশ"}\n')
            self.assertEqual(items["font.ttf"]["sha"], by_path["font.ttf"])
            self.assertEqual(items["run.sh"]["mode"], "100755")
            self.assertNotIn("untracked.txt", items)

        def test_symlink_refused(self) -> None:
            (self.root / "link").symlink_to("bn.json")
            git(self.root, "add", "link")
            git(self.root, "commit", "-q", "-m", "link")
            with self.assertRaisesRegex(PublishError, "symlink"):
                self.local()

        def test_secret_and_build_paths_refused(self) -> None:
            for name in ("android/key.properties", "build/out.txt", "x/.env"):
                path = self.root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("x", encoding="utf-8")
                git(self.root, "add", "-f", name)
            git(self.root, "commit", "-q", "-m", "bad")
            with self.assertRaises(PublishError) as caught:
                self.local()
            message = str(caught.exception)
            self.assertIn("key.properties", message)
            self.assertIn("build/out.txt", message)
            self.assertIn("x/.env", message)

        def test_commit_payload_identity_and_parent(self) -> None:
            local = self.local()
            payload = commit_payload(local, local.tree, "p" * 40, "msg\n")
            self.assertEqual(payload["parents"], ["p" * 40])
            self.assertEqual(payload["tree"], local.tree)
            for role in ("author", "committer"):
                self.assertEqual(payload[role]["name"], AUTHOR_NAME)
                self.assertEqual(payload[role]["email"], AUTHOR_EMAIL)
            self.assertNotIn("signature", payload)

        def test_remote_checks_reject_wrong_login_and_public_repo(self) -> None:
            base = f"/repos/{OWNER}/{REPO}"
            ok_repo = {"full_name": f"{OWNER}/{REPO}", "private": True, "owner": {"login": OWNER}}
            with self.assertRaisesRegex(PublishError, "expected"):
                verify_remote(FakeTransport({"/user": {"login": "rjarman"}, base: ok_repo}))
            public = dict(ok_repo, private=False)
            with self.assertRaisesRegex(PublishError, "not private"):
                verify_remote(FakeTransport({"/user": {"login": EXPECTED_LOGIN}, base: public}))
            verify_remote(FakeTransport({"/user": {"login": EXPECTED_LOGIN}, base: ok_repo}))

        def test_error_response_is_summarized_not_dumped(self) -> None:
            with self.assertRaises(PublishError) as caught:
                require(
                    {"message": "Not Found token ghp_abcdefghijklmnop", "status": "404"},
                    "sha",
                    what="x",
                )
            text = str(caught.exception)
            self.assertIn("404", text)
            self.assertNotIn("ghp_abcdefghijklmnop", text)

        def test_tree_mismatch_stops_before_commit_and_ref(self) -> None:
            local = self.local()
            transport = FakeTransport({})
            transport.write = lambda m, p, b: (  # type: ignore[method-assign]
                transport.writes.append((m, p, b)) or {"sha": "f" * 40}
            )
            plan = build_plan(local.entries, {}, lambda sha: read_blob(self.root, sha))
            plan.uploads = []
            remote = RemoteState("a" * 40, "b" * 40, {}, False)
            with self.assertRaises(PublishError) as caught:
                publish(self.root, transport, local, remote, plan, "m\n")
            self.assertEqual(caught.exception.code, EXIT_MISMATCH)
            self.assertEqual([w[1].rsplit("/", 1)[-1] for w in transport.writes], ["trees"])

    suite = unittest.defaultTestLoader.loadTestsFromTestCase(Tests)
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    return EXIT_OK if result.wasSuccessful() else EXIT_ERROR


if __name__ == "__main__":
    sys.exit(main())
