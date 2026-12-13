import argparse
import json
import os
import sys

import requests


def salesforce_headers(access_token):
    return {"Authorization": "Bearer " + access_token, "Accept": "application/json"}


def get_files(instance_url, access_token, request_id, output_dir):
    headers = salesforce_headers(access_token)
    query = (
        "SELECT ContentDocumentId, ContentDocument.Title, "
        "ContentDocument.FileExtension "
        "FROM ContentDocumentLink "
        "WHERE LinkedEntityId='" + request_id + "'"
    )
    result = requests.get(
        instance_url + "/services/data/v68.0/query",
        headers=headers,
        params={"q": query},
        timeout=30,
    )
    result.raise_for_status()
    os.makedirs(output_dir, exist_ok=True)
    downloaded = []
    for record in result.json().get("records", []):
        document_id = record["ContentDocumentId"]
        title = record["ContentDocument"]["Title"]
        extension = record["ContentDocument"].get("FileExtension") or ""
        filename = title if extension and title.lower().endswith("." + extension.lower()) else title + (("." + extension) if extension else "")
        content = requests.get(
            instance_url + "/services/data/v68.0/sobjects/ContentDocument/"
            + document_id + "/LatestPublishedVersion/VersionData",
            headers=headers,
            timeout=30,
        )
        content.raise_for_status()
        path = os.path.join(output_dir, filename)
        with open(path, "wb") as output:
            output.write(content.content)
        downloaded.append(path)
    return downloaded


def callback(instance_url, access_token, request_id, token, status, result,
             build_url="", build_number="", commit_sha="", error=""):
    payload = {
        "requestId": request_id,
        "callbackToken": token,
        "status": status,
        "result": result,
        "buildUrl": build_url,
        "buildNumber": build_number,
        "commitSha": commit_sha,
        "error": error,
    }
    response = requests.post(
        instance_url + "/services/apexrest/deployment/callback",
        headers=salesforce_headers(access_token),
        json=payload,
        timeout=30,
    )
    response.raise_for_status()


def main():
    parser = argparse.ArgumentParser()
    subcommands = parser.add_subparsers(dest="command", required=True)

    download = subcommands.add_parser("download")
    download.add_argument("--request-id", required=True)
    download.add_argument("--output-dir", required=True)

    post = subcommands.add_parser("callback")
    post.add_argument("--request-id", required=True)
    post.add_argument("--callback-token", required=True)
    post.add_argument("--status", required=True)
    post.add_argument("--result", required=True)
    post.add_argument("--build-url", default="")
    post.add_argument("--build-number", default="")
    post.add_argument("--commit-sha", default="")
    post.add_argument("--error", default="")

    args = parser.parse_args()
    instance_url = os.environ["SF_REQUEST_INSTANCE_URL"].rstrip("/")
    access_token = os.environ["SF_REQUEST_ACCESS_TOKEN"]

    if args.command == "download":
        print(json.dumps(get_files(instance_url, access_token, args.request_id, args.output_dir)))
    else:
        callback(instance_url, access_token, args.request_id, args.callback_token,
                 args.status, args.result, args.build_url, args.build_number,
                 args.commit_sha, args.error)


if __name__ == "__main__":
    main()
