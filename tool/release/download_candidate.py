#!/usr/bin/env python3
"""Download the files of one exact, reviewed candidate build."""
import argparse
from pathlib import Path
import subprocess

from github_api import gh_json
from publish_beta import require_run_id, validate_build_run

ARTIFACTS = {'tawaq-macos-arm64', 'tawaq-macos-x64', 'tawaq-windows', 'tawaq-linux'}


def validate_candidate(run, artifacts, repo, run_id, revision):
    validate_build_run(run, repo, run_id)
    if run.get('head_sha') != revision:
        raise ValueError(f"The build is of commit {run.get('head_sha')}, not {revision}")
    saved = {a['name'] for a in artifacts if not a.get('expired')}
    if not ARTIFACTS <= saved:
        raise ValueError('The build has no saved files for: ' + ', '.join(sorted(ARTIFACTS - saved)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', required=True)
    parser.add_argument('--run-id', required=True)
    parser.add_argument('--revision', required=True)
    parser.add_argument('--directory', required=True)
    args = parser.parse_args()
    run_id = require_run_id(args.run_id)
    path = f'repos/{args.repo}/actions/runs/{run_id}'
    validate_candidate(gh_json(path), gh_json(f'{path}/artifacts?per_page=100')['artifacts'],
                       args.repo, run_id, args.revision)
    Path(args.directory).mkdir(parents=True)
    # One call per artifact puts the files side by side instead of in subfolders.
    for name in sorted(ARTIFACTS):
        subprocess.run(['gh', 'run', 'download', run_id, '--repo', args.repo,
                        '--name', name, '--dir', args.directory], check=True)


if __name__ == '__main__':
    main()
