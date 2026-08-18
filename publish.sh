#!/usr/bin/env bash
set -e
git init
git branch -M main
git add .
if git diff --cached --quiet; then
	echo "No new changes to commit."
else
	git commit -m "Update Reticulum All-in-One site"
fi

if git remote get-url origin >/dev/null 2>&1; then
	git remote set-url origin "https://github.com/kxyznew/reticulum-all-in-one.git"
else
	git remote add origin "https://github.com/kxyznew/reticulum-all-in-one.git"
fi
git push -u origin main
