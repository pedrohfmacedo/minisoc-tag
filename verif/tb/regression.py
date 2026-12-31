#!/usr/bin/env python3

import argparse
import csv
import datetime
import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

import yaml


TB_DIR = Path(__file__).resolve().parent
TEST_NAME_PATTERN = re.compile(r"^minisoc_[A-Za-z0-9_]+$")
REG_ID_PATTERN = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_-]*$")
RETRYABLE_STATUSES = {"FAIL", "TIMEOUT", "INCONCLUSIVE"}
KNOWN_STATUSES = RETRYABLE_STATUSES | {"REVIEW"}


def load_plan(path):
    try:
        with path.open(encoding="utf-8") as plan_file:
            plan = yaml.safe_load(plan_file)
    except (OSError, yaml.YAMLError) as error:
        raise ValueError(f"cannot read {path}: {error}") from error

    if not isinstance(plan, dict) or plan.get("version") != 1:
        raise ValueError("testlist.yaml must define version: 1")

    defaults = plan.get("defaults")
    suites = plan.get("suites")
    if not isinstance(defaults, dict) or not isinstance(suites, dict) or not suites:
        raise ValueError("testlist.yaml must define defaults and at least one suite")

    for name, suite in suites.items():
        if not isinstance(suite, dict):
            raise ValueError(f"suite {name!r} must be a mapping")
        seed_count = suite.get("seed_count")
        tests = suite.get("tests")
        if not isinstance(seed_count, int) or isinstance(seed_count, bool) or seed_count < 1:
            raise ValueError(f"suite {name!r} must have a positive integer seed_count")
        if not isinstance(tests, list) or not tests:
            raise ValueError(f"suite {name!r} must have a non-empty tests list")
        if any(not isinstance(test, str) or not TEST_NAME_PATTERN.fullmatch(test) for test in tests):
            raise ValueError(f"suite {name!r} contains an invalid UVM test name")

    for setting in ("timeout", "verbosity", "coverage_types"):
        if not isinstance(defaults.get(setting), str) or not defaults[setting]:
            raise ValueError(f"defaults.{setting} must be a non-empty string")

    return plan


def expand_jobs(plan, suite_name):
    suites = plan["suites"]
    selected = list(suites) if suite_name == "full" else [suite_name]
    unknown = [name for name in selected if name not in suites]
    if unknown:
        raise ValueError(
            f"unknown suite {unknown[0]!r}; choose {', '.join(suites)} or full"
        )

    return [
        (test, seed)
        for name in selected
        for test in suites[name]["tests"]
        for seed in range(1, suites[name]["seed_count"] + 1)
    ]


def make_command(*arguments):
    return ["make", "--no-print-directory", "-C", str(TB_DIR), *arguments]


def campaign_attempts(campaign_root):
    run_root = campaign_root / "runs"
    records = []
    for case_dir in sorted(run_root.glob("*/seed_*/attempt_*")):
        if not case_dir.is_dir():
            continue
        test_name = case_dir.parent.parent.name
        try:
            seed = int(case_dir.parent.name[len("seed_"):])
            attempt = int(case_dir.name[len("attempt_"):])
        except ValueError:
            continue

        status_path = case_dir / "status.txt"
        status = status_path.read_text(encoding="utf-8").strip() if status_path.is_file() else "INCONCLUSIVE"
        if status not in KNOWN_STATUSES:
            status = "INCONCLUSIVE"
        exit_path = case_dir / "exit_code"
        try:
            exit_code = int(exit_path.read_text(encoding="utf-8").strip())
        except (OSError, ValueError):
            exit_code = None

        records.append({
            "test": test_name,
            "seed": seed,
            "attempt": attempt,
            "status": status,
            "exit_code": exit_code,
            "case_dir": str(case_dir.relative_to(campaign_root)),
            "log": str((case_dir / "console.log").relative_to(campaign_root)),
        })
    records.sort(
        key=lambda record: (
            record["test"],
            int(record["seed"]),
            int(record["attempt"]),
        )
    )
    return records


def latest_attempts(records):
    latest = {}
    for record in records:
        key = (record["test"], record["seed"])
        if key not in latest or record["attempt"] > latest[key]["attempt"]:
            latest[key] = record
    return latest


def next_attempt(campaign_root, test_name, seed):
    seed_dir = campaign_root / "runs" / test_name / f"seed_{seed}"
    attempts = []
    for path in seed_dir.glob("attempt_*"):
        try:
            attempts.append(int(path.name[len("attempt_"):]))
        except ValueError:
            continue
    return max(attempts, default=0) + 1


def write_reports(campaign_root, reg_id, suite_name, jobs, records, merge_status, campaign_error=None):
    campaign_root.mkdir(parents=True, exist_ok=True)
    latest = latest_attempts(records)
    selected_results = []
    for test_name, seed in jobs:
        record = latest.get((test_name, seed))
        if record:
            selected_results.append(record)
        else:
            selected_results.append({
                "test": test_name,
                "seed": seed,
                "attempt": None,
                "status": "NOT_RUN",
                "exit_code": None,
                "case_dir": "",
                "log": "",
            })

    fields = ("test", "seed", "attempt", "status", "exit_code", "case_dir", "log")
    with (campaign_root / "summary.csv").open("w", newline="", encoding="utf-8") as report_file:
        writer = csv.DictWriter(report_file, fieldnames=fields)
        writer.writeheader()
        writer.writerows(records)

    summary = {
        "reg_id": reg_id,
        "suite": suite_name,
        "generated_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "planned_cases": len(jobs),
        "latest_status_counts": dict(Counter(record["status"] for record in selected_results)),
        "coverage_merge": merge_status,
        "coverage_merge_report": (
            str(campaign_root / "report_review")
            if merge_status == "MERGED"
            else None
        ),
        "attempts": records,
        "latest_results": selected_results,
    }
    if campaign_error:
        summary["campaign_error"] = campaign_error
    with (campaign_root / "summary.json").open("w", encoding="utf-8") as report_file:
        json.dump(summary, report_file, indent=2, sort_keys=True)
        report_file.write("\n")


def run_case(campaign_root, make_settings, test_name, seed, attempt):
    case_dir = campaign_root / "runs" / test_name / f"seed_{seed}" / f"attempt_{attempt}"
    command = make_command(
        "reg_run",
        *make_settings,
        f"UVM_TESTNAME={test_name}",
        f"UVM_SEED={seed}",
        f"REG_ATTEMPT={attempt}",
    )
    result = subprocess.run(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        universal_newlines=True,
        check=False,
    )
    output = result.stdout or ""
    if output:
        print(output, end="" if output.endswith("\n") else "\n")

    case_dir.mkdir(parents=True, exist_ok=True)
    (case_dir / "runner.log").write_text(output, encoding="utf-8")
    status_path = case_dir / "status.txt"
    if status_path.is_file():
        status = status_path.read_text(encoding="utf-8").strip()
        if status not in KNOWN_STATUSES:
            status = "INCONCLUSIVE"
    else:
        status = "FAIL" if result.returncode else "INCONCLUSIVE"
        status_path.write_text(status + "\n", encoding="utf-8")
    exit_path = case_dir / "exit_code"
    if not exit_path.is_file():
        exit_path.write_text(str(result.returncode) + "\n", encoding="utf-8")
    if result.returncode and status == "REVIEW":
        status = "FAIL"
        status_path.write_text(status + "\n", encoding="utf-8")
    return status


def run_campaign(
    plan, suite_name, jobs, reg_id, workspace, testlist_path, reuse_build, rerun_failed
):
    if not REG_ID_PATTERN.fullmatch(reg_id):
        raise ValueError("REG_ID must contain only letters, digits, '_' or '-'")
    if rerun_failed and not reuse_build:
        raise ValueError("--rerun-failed requires --reuse-build")

    defaults = plan["defaults"]
    workspace = workspace.resolve()
    campaign_root = workspace / "regression" / reg_id
    build_dir = campaign_root / "build"
    make_settings = [
        f"REG_ID={reg_id}",
        f"WORKSPACE={workspace}",
        f"REG_TIMEOUT={defaults['timeout']}",
        f"REG_VERBOSITY={defaults['verbosity']}",
        f"COV_TYPES={defaults['coverage_types']}",
        f"TESTLIST={testlist_path}",
    ]

    if not reuse_build:
        if campaign_root.exists():
            raise ValueError(f"{campaign_root} already exists; use a new REG_ID or --reuse-build")
        print(f"Compiling once for REG_ID={reg_id}")
        compile_result = subprocess.run(
            make_command("reg_compile", *make_settings),
            check=False,
        )
        if compile_result.returncode:
            write_reports(
                campaign_root,
                reg_id,
                suite_name,
                jobs,
                campaign_attempts(campaign_root),
                "NOT_RUN",
                campaign_error=f"compile exited with status {compile_result.returncode}",
            )
            return compile_result.returncode
    elif not (build_dir / "ready").is_file():
        raise ValueError(f"no compiled campaign build at {build_dir}")

    records = campaign_attempts(campaign_root)
    latest = latest_attempts(records)
    if rerun_failed:
        selected_jobs = [
            job for job in jobs
            if latest.get(job, {}).get("status") in RETRYABLE_STATUSES
        ]
        if not selected_jobs:
            print("No failed or inconclusive tests to rerun.")
    else:
        selected_jobs = [job for job in jobs if job not in latest]

    for test_name, seed in selected_jobs:
        attempt = next_attempt(campaign_root, test_name, seed)
        print(f"Running {test_name} seed={seed} attempt={attempt}")
        run_case(campaign_root, make_settings, test_name, seed, attempt)

    records = campaign_attempts(campaign_root)
    merge_status = "SKIPPED_NO_REVIEW_RUNS"
    if any(record["status"] == "REVIEW" for record in records):
        merge_command = make_command(
            "reg_merge",
            *make_settings,
            "MERGE_MODE=review",
        )
        merge_result = subprocess.run(
            merge_command,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            universal_newlines=True,
            check=False,
        )
        merge_output = merge_result.stdout or ""
        if merge_output:
            print(merge_output, end="" if merge_output.endswith("\n") else "\n")
        (campaign_root / "coverage_merge.log").write_text(merge_output, encoding="utf-8")
        merge_status = "MERGED" if merge_result.returncode == 0 else "FAILED"

    write_reports(campaign_root, reg_id, suite_name, jobs, records, merge_status)
    latest = latest_attempts(records)
    if rerun_failed:
        evaluated_jobs = selected_jobs
    elif reuse_build:
        evaluated_jobs = [job for job in jobs if job in latest]
    else:
        evaluated_jobs = jobs
    failed = any(
        job not in latest or latest[job]["status"] != "REVIEW"
        for job in evaluated_jobs
    )
    return 1 if failed or merge_status == "FAILED" else 0


def main():
    parser = argparse.ArgumentParser(description="Run the MiniSoC UVM regression plan")
    parser.add_argument("--testlist", type=Path, default=TB_DIR / "testlist.yaml")
    parser.add_argument("--suite", default="smoke", help="suite name or full")
    parser.add_argument("--reg-id", default="pilot01")
    parser.add_argument("--workspace", type=Path, default=TB_DIR / "workspace")
    parser.add_argument("--reuse-build", action="store_true")
    parser.add_argument("--rerun-failed", action="store_true")
    parser.add_argument("--plan", action="store_true", help="list tests and seeds only")
    args = parser.parse_args()

    try:
        if not REG_ID_PATTERN.fullmatch(args.reg_id):
            raise ValueError("REG_ID must contain only letters, digits, '_' or '-'")
        testlist_path = args.testlist.resolve()
        if args.reuse_build:
            snapshot = args.workspace.resolve() / "regression" / args.reg_id / "testlist.yaml"
            if not snapshot.is_file():
                raise ValueError(f"campaign testlist snapshot not found at {snapshot}")
            testlist_path = snapshot
        plan = load_plan(testlist_path)
        jobs = expand_jobs(plan, args.suite)
        if args.plan:
            for test_name, seed in jobs:
                print(f"{test_name}:{seed}")
            print(f"Total: {len(jobs)}")
            return 0

        return run_campaign(
            plan,
            args.suite,
            jobs,
            args.reg_id,
            args.workspace,
            testlist_path,
            args.reuse_build,
            args.rerun_failed,
        )
    except ValueError as error:
        print(f"regression: {error}", file=sys.stderr)
        return 2
    except subprocess.CalledProcessError as error:
        print(f"regression: command failed with exit code {error.returncode}", file=sys.stderr)
        return error.returncode or 1


if __name__ == "__main__":
    raise SystemExit(main())
