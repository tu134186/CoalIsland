#!/usr/bin/env python3
"""把 islandpet 工程推到 GitHub（走 api.github.com Git Data API）"""
import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request

TOKEN = os.environ.get("GITHUB_TOKEN", "")
OWNER = os.environ.get("GH_OWNER", "tu134186")
REPO = os.environ.get("GH_REPO", "CoalIsland")
BRANCH = "main"
ROOT = os.environ.get("SRC_ROOT", "/var/minis/workspace/islandpet")

SKIP_DIRS = {".git", "out", "dist", "build", "__pycache__", ".DS_Store"}
SKIP_FILES = {".DS_Store"}


def api(path, method="GET", data=None, raw=False):
    url = "https://api.github.com" + path
    body = json.dumps(data).encode() if data is not None else None
    req = urllib.request.Request(url, data=body, method=method)
    req.add_header("Authorization", "token " + TOKEN)
    req.add_header("Accept", "application/vnd.github+json")
    req.add_header("User-Agent", "minis-push")
    if body:
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=90) as r:
            txt = r.read().decode()
            return json.loads(txt) if txt else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode()[:400]
        try:
            detail = json.loads(detail).get("message", detail)
        except Exception:
            pass
        return {"__error__": e.code, "message": detail}


def collect():
    files = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for name in filenames:
            if name in SKIP_FILES:
                continue
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, ROOT).replace("\\", "/")
            if rel.startswith(".") and not rel.startswith(".github") and not rel.startswith(".gitignore"):
                continue
            files.append((rel, full))
    return sorted(files)


def main():
    if not TOKEN:
        print("缺少 GITHUB_TOKEN")
        return 1

    # 1. 仓库
    info = api("/repos/%s/%s" % (OWNER, REPO))
    if "__error__" in info:
        if info["__error__"] == 404:
            print("仓库不存在，创建中…")
            created = api("/user/repos", "POST", {
                "name": REPO,
                "private": False,
                "description": "煤球岛 · 灵动岛养宠物",
                "auto_init": False,
            })
            if "__error__" in created:
                print("创建失败:", created)
                return 1
            print("已创建:", created["full_name"])
            time.sleep(2)
        else:
            print("查询仓库失败:", info)
            return 1
    else:
        print("仓库已存在:", info["full_name"], "private=", info["private"])
        if info["private"]:
            print("改公开（macOS runner 免费）…")
            api("/repos/%s/%s" % (OWNER, REPO), "PATCH", {"private": False})

    # 2. 当前 ref
    ref = api("/repos/%s/%s/git/ref/heads/%s" % (OWNER, REPO, BRANCH))
    base_sha = None
    if "__error__" not in ref:
        base_sha = ref["object"]["sha"]
        print("当前 HEAD:", base_sha[:10])
    else:
        print("分支为空，首次提交")

    # 3. 收集 + blob
    files = collect()
    print("文件数:", len(files))
    tree = []
    for rel, full in files:
        with open(full, "rb") as f:
            content = base64.b64encode(f.read()).decode()
        blob = api("/repos/%s/%s/git/blobs" % (OWNER, REPO), "POST",
                   {"content": content, "encoding": "base64"})
        if "__error__" in blob:
            print("blob 失败", rel, blob)
            return 1
        tree.append({"path": rel, "mode": "100644", "type": "blob", "sha": blob["sha"]})
        print("  +", rel)

    # 4. tree
    tree_payload = {"tree": tree}
    if base_sha:
        tree_payload["base_tree"] = base_sha
    new_tree = api("/repos/%s/%s/git/trees" % (OWNER, REPO), "POST", tree_payload)
    if "__error__" in new_tree:
        print("tree 失败:", new_tree)
        return 1

    # 5. commit
    commit = api("/repos/%s/%s/git/commits" % (OWNER, REPO), "POST", {
        "message": "煤球岛 v3.3 · 多饰品同时戴(部位互斥) + 待机小动作 + 双击转圈",
        "tree": new_tree["sha"],
        "parents": [base_sha] if base_sha else [],
    })
    if "__error__" in commit:
        print("commit 失败:", commit)
        return 1
    print("commit:", commit["sha"][:10])

    # 6. ref
    if base_sha:
        upd = api("/repos/%s/%s/git/refs/heads/%s" % (OWNER, REPO, BRANCH),
                  "PATCH", {"sha": commit["sha"], "force": True})
    else:
        upd = api("/repos/%s/%s/git/refs" % (OWNER, REPO), "POST",
                  {"ref": "refs/heads/" + BRANCH, "sha": commit["sha"]})
    if "__error__" in upd:
        print("ref 更新失败:", upd)
        return 1
    print("已推送 → https://github.com/%s/%s" % (OWNER, REPO))
    return 0


if __name__ == "__main__":
    sys.exit(main())
