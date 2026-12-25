"""Validate the requested Xcode test bundles in xcresulttool JSON."""

import json
import sys


def walk(nodes):
    for node in nodes:
        yield node
        yield from walk(node.get("children", []))


def verify(roots, name):
    bundles = [node for node in walk(roots)
               if node.get("name") == name and node.get("nodeType", "").lower().endswith("test bundle")]
    cases = [node for node in walk(bundles) if node.get("nodeType") == "Test Case"]
    passed = sum(case.get("result") == "Passed" for case in cases)
    skipped = [case for case in cases if case.get("result") == "Skipped"]
    for case in skipped:
        if name != "FinAITests" or case.get("name") != "physicalDeviceReportsCompleteProtectionForStoreAndSidecars()":
            sys.exit(f"::error::{name} unexpectedly skipped a test")
    if not passed or passed + len(skipped) != len(cases) or any(b.get("result") != "Passed" for b in bundles):
        sys.exit(f"::error::{name} is missing, empty or has incomplete tests")
    print(f"- {name} passed {passed} test cases, skipped {len(skipped)} device-only checks")


if __name__ == "__main__":
    roots = json.load(sys.stdin)["testNodes"]
    for bundle in sys.argv[1:]:
        verify(roots, bundle)
