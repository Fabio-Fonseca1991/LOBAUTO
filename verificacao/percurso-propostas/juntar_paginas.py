"""Join the paged reports of the journey test (one test method per page) into one text per segment."""
import json
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
data = json.loads(open(sys.argv[1], encoding="utf-8-sig").read())
result = data.get("result", data)
for key in (
    "status",
    "checkOnly",
    "numberComponentErrors",
    "numberComponentsDeployed",
    "numberTestErrors",
    "numberTestsTotal",
):
    print(key, result.get(key))
details = result.get("details", {})
compile_failures = details.get("componentFailures", [])
if isinstance(compile_failures, dict):
    compile_failures = [compile_failures]
for failure in compile_failures:
    print(" COMPILE -", failure.get("fileName"), failure.get("lineNumber"), failure.get("problem"))
tests = details.get("runTestResult", {})
failures = tests.get("failures", [])
if isinstance(failures, dict):
    failures = [failures]
print("tests run", tests.get("numTestsRun"), "| failures", len(failures), "| total ms", tests.get("totalTime"))

segments = {}
other = []
for failure in failures:
    name = failure.get("methodName", "")
    message = failure.get("message", "")
    match = re.match(r"(.+)_p(\d+)$", name)
    marker = re.search(r"PERCURSO p(\d+)/(\d+) (.*?)\n(.*)", message, flags=re.S)
    if not match or not marker:
        other.append((name, message, failure.get("stackTrace")))
        continue
    segments.setdefault(match.group(1), {})[int(match.group(2))] = (
        int(marker.group(2)),
        marker.group(3),
        marker.group(4),
    )

for name in sorted(segments):
    pages = segments[name]
    total = max(p[0] for p in pages.values())
    header = pages[min(pages)][1]
    print()
    print("=" * 100)
    print(name, "|", header, "| pages", total, "| got", sorted(pages))
    body = ""
    for number in range(1, total + 1):
        if number in pages:
            body += pages[number][2]
        else:
            body += "\n[PAGINA %d EM FALTA]\n" % number
    print(body)
    headers = {p[1] for p in pages.values()}
    if len(headers) > 1:
        print("!! the pages do not agree on the header:", headers)

if other:
    print()
    print("=" * 100)
    print("OTHER FAILURES (not a report):")
    for name, message, stack in other:
        print("-", name, "|", message[:700], "| stack:", str(stack)[:300])
