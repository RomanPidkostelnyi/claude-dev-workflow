import json
import os
import subprocess
import tempfile

BIN = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bin") + "/"
PASSED, FAILED = [], []


def expect(name, wanted, got):
    (PASSED if wanted == got else FAILED).append(name)
    print(("ok   " if wanted == got else "FAIL ") + name + ("" if wanted == got else ": wanted %r, got %r" % (wanted, got)))


def make_specs_repo():
    folder = tempfile.mkdtemp()
    page = os.path.join(folder, "Cases", "Messages")
    os.makedirs(page)
    with open(os.path.join(page, "Conversation list.md"), "w") as target:
        target.write("# Conversation list\n")
    with open(os.path.join(page, "Coversation list.yaml"), "w") as target:
        target.write(
            "List:\n"
            "  - C106720: the list shows the newest room first\n"
            "    platforms: web, ios, android\n"
            "  - C106724: an empty room stays hidden\n"
            "    e2e: candidate\n"
            "  - C108378: a swipe opens the room menu\n"
            "    platforms: ios, android\n"
        )
    for command in (["init", "-q", "-b", "develop"], ["add", "."], ["commit", "-q", "-m", "cases"],
                    ["update-ref", "refs/remotes/origin/develop", "HEAD"]):
        subprocess.run(["git", "-C", folder, "-c", "user.name=t", "-c", "user.email=t@t"] + command, check=True)
    return folder


def make_root(specs):
    root = tempfile.mkdtemp()
    with open(os.path.join(root, "config.env"), "w") as target:
        target.write(
            'GITHUB_LOGIN="me"\n'
            'APP_GITHUB="example/app"\n'
            'BACKEND_GITHUB="example/api"\n'
            'OTHER_PR_REPOS="backend specs"\n'
            'BRANCH_PREFIX="me"\n'
            'TICKET_PREFIX="ABC"\n'
            'BASE_BRANCH="develop"\n'
            'QA_BOT_LOGIN="qa-bot"\n'
            'QA_BOT_STATUS_HEADING="### Bot status"\n'
            'SPECS_DIR="%s"\n'
            'SPECS_CASES_DIR="Cases"\n'
            'SPECS_GITHUB="example/specs"\n' % specs
        )
    return root


SPECS = make_specs_repo()


def call(args, root=None):
    env = dict(os.environ, WF_ROOT=root or make_root(SPECS))
    return subprocess.run(args, capture_output=True, text=True, env=env).stdout.strip()


def write(content):
    handle = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
    json.dump(content, handle)
    handle.close()
    return handle.name


def pr(number, title, branch, body="", author="me"):
    return {"number": number, "title": title, "headRefName": branch, "body": body, "author": {"login": author}, "isDraft": False}


prs = write([
    pr(1, "ABC-2968, 2970, 4168: save searches", "me/ABC-2968"),
    pr(2, "ABC-1559: roles", "me/ABC-1559", "**Already fixed.** ABC-3971 only needs a re-verify."),
    pr(3, "Trim docs", "me/ABC-9384-10620-9226"),
    pr(4, "ABC-9614: pages", "me/ABC-9614", "Fixes [ABC-9614](x).\nPart of [ABC-7000](x)."),
    pr(5, "ABC-8000: other", "qa-bot/ABC-8000-x", "", "somebody-else"),
    pr(6, "ABC-8100: bot fix", "qa-bot/ABC-8100", "", "qa-bot"),
    dict(pr(7, "fix(api): add the field (ABC-8200)", "me/ABC-8200-field"), repo="api"),
])


def match(key, *options):
    return call([BIN + "match-prs", key, "--prs-file", prs] + list(options)).split("open_pr=")[1].split(" ")[0]


expect("batch title finds the second ticket", "#1", match("ABC-4168"))
expect("a mention is not ownership", "none", match("ABC-3971"))
expect("batch branch finds each ticket", "#3", match("ABC-10620"))
expect("part of line is ownership", "#4", match("ABC-7000"))
expect("longer key does not match", "none", match("ABC-296"))
expect("other author is found by default", "#5", match("ABC-8000"))
expect("other author is left out on request", "none", match("ABC-8000", "--authors", "me-bot"))
expect("the bot counts as an author on request", "#6", match("ABC-8100", "--authors", "me-bot"))
expect("the bot is left out for me only", "none", match("ABC-8100", "--authors", "me"))
expect("a PR of another repository has its name", "api#7", match("ABC-8200", "--repos", "all"))


def node(url, author, created, body="text"):
    return {"url": url, "createdAt": created, "body": body, "author": {"login": author}}


def watch_data(general, threads=(), mergeable="MERGEABLE", draft=False, head="h1", repo="app"):
    return write({"viewer": {"login": "me"}, "search": {"nodes": [{
        "number": 10, "isDraft": draft, "headRefName": "b", "headRefOid": head, "mergeable": mergeable,
        "repository": {"name": repo},
        "commits": {"nodes": []}, "reviews": {"nodes": []}, "comments": {"nodes": list(general)},
        "reviewThreads": {"nodes": [{"id": t["url"], "isResolved": False, "comments": {"nodes": [t]}} for t in threads]},
    }]}})


def action(root, path):
    out = call([BIN + "watch-prs", "once", "--data-file", path], root)
    return out.split("\t")[1] if "\t" in out else out


def ack(root, path):
    call([BIN + "watch-prs", "ack", "10", "--data-file", path], root)


root = make_root(SPECS)
old = node("c0", "qa-bot", "2026-01-01")
reply = node("r0", "me", "2026-01-02")
first = watch_data([old, reply])
expect("answered comment is not new", "nothing new", action(root, first))
one = watch_data([old, reply, node("c1", "qa-bot", "2026-01-03")])
expect("new bot comment runs", "run", action(root, one))
ack(root, one)
expect("handled comment is remembered", "nothing new", action(root, one))
two = watch_data([old, reply, node("c1", "qa-bot", "2026-01-03"), node("c2", "qa-bot", "2026-01-04")])
expect("second bot round runs", "run", action(root, two))
ack(root, two)
bots = [old, reply, node("c1", "qa-bot", "2026-01-03"), node("c2", "qa-bot", "2026-01-04"), node("c3", "qa-bot", "2026-01-05")]
expect("third bot round is only listed", "list", action(root, watch_data(bots)))
ack(root, watch_data(bots))
person = bots + [node("p1", "reviewer", "2026-01-06")]
expect("a person always runs", "run", action(root, watch_data(person)))
ack(root, watch_data(person))
more = person + [node("c4", "qa-bot", "2026-01-07")]
expect("a person resets the bot rounds", "run", action(root, watch_data(more)))
late = watch_data(person + [node("r1", "me", "2026-02-01"), node("p0", "reviewer", "2026-01-31")])
expect("my later reply does not hide an unseen comment", "run", action(root, late))

root = make_root(SPECS)
status = watch_data([node("s1", "qa-bot", "2026-01-03", "### Bot status\nall good")])
expect("a bot status comment is not new", "nothing new", action(root, status))

root = make_root(SPECS)
during = watch_data([node("a1", "reviewer", "2026-01-03T10:00:00Z"), node("a2", "reviewer", "2026-01-03T11:00:00Z")])
call([BIN + "watch-prs", "ack", "10", "--until", "2026-01-03T10:30:00Z", "--data-file", during], root)
expect("a comment that came during the run is still new", "run", action(root, during))
call([BIN + "watch-prs", "ack", "10", "--until", "2026-01-03T11:30:00Z", "--data-file", during], root)
expect("then it is handled", "nothing new", action(root, during))

root = make_root(SPECS)
draft = watch_data([node("c1", "reviewer", "2026-01-03")], draft=True)
expect("comments on a draft are left alone", "nothing new", action(root, draft))
conflict = watch_data([], mergeable="CONFLICTING", draft=True)
expect("conflict on a draft runs", "run", action(root, conflict))
ack(root, conflict)
expect("the same conflict runs once", "nothing new", action(root, conflict))
expect("unknown merge state is quiet", "nothing new", action(root, watch_data([], mergeable="UNKNOWN")))

root = make_root(SPECS)
other = watch_data([node("o1", "reviewer", "2026-01-03")], repo="api")
line = call([BIN + "watch-prs", "once", "--data-file", other], root)
expect("a PR of another repository has its name", "api#10", line.split("\t")[0])
call([BIN + "watch-prs", "ack", "10", "--data-file", other], root)
expect("an app PR number does not handle it", "run", action(root, other))
call([BIN + "watch-prs", "ack", "api#10", "--data-file", other], root)
expect("its own name handles it", "nothing new", action(root, other))
app = watch_data([node("o1", "reviewer", "2026-01-03")])
expect("an app PR keeps the number", "#10", call([BIN + "watch-prs", "once", "--data-file", app], root).split("\t")[0])

cases = call([BIN + "cases", "page", "https://github.com/example/specs/blob/develop/Cases/Messages/Conversation%20list.md"])
expect("web case is listed", True, "C106720\t" in cases)
expect("second web case is listed", True, "C106724\t" in cases)
expect("ios and android case is hidden", False, "C108378\t" in cases)
expect("wrong file name is still found", True, "Coversation list.yaml" in cases)
ids = call([BIN + "cases", "ids", "C106724 C108378 C999999999"]).splitlines()
expect("id result has the e2e state", "candidate", ids[0].split("\t")[1])
expect("id result marks a mobile case", "not-web", ids[1].split("\t")[2])
expect("unknown id is reported", "not on develop", ids[2].split("\t")[1])
found = call([BIN + "cases", "search", "conversation list"])
expect("search finds the page", True, "Cases/Messages/Conversation list.md" in found)

print("passed %d, failed %d" % (len(PASSED), len(FAILED)))
raise SystemExit(1 if FAILED else 0)
