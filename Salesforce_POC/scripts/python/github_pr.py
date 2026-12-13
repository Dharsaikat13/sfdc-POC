import argparse
import os
import sys

import requests


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pr-id", required=True)
    args = parser.parse_args()

    repo = os.environ["GITHUB_REPO"]
    api_url = os.environ.get("GITHUB_API_URL", "https://api.github.com").rstrip("/")
    token = os.environ["GITHUB_TOKEN"]
    headers = {"Authorization": "Bearer " + token,
               "Accept": "application/vnd.github+json",
               "X-GitHub-Api-Version": "2022-11-28"}
    response = requests.get(api_url + "/repos/" + repo + "/pulls/" + args.pr_id,
                            headers=headers, timeout=30)
    response.raise_for_status()
    pr = response.json()
    if not pr.get("merged"):
        raise SystemExit("Pull request " + args.pr_id + " is not merged")

    print(pr["merge_commit_sha"])
    print(pr["base"]["sha"])
    print(pr["head"]["sha"])


if __name__ == "__main__":
    main()
