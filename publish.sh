#!/usr/bin/env bash
set -e
git init
git branch -M main
git add .
git commit -m "Initial Reticulum All-in-One site"
git remote add origin "https://github.com/kxyznew/reticulum-all-in-one.git"
git push -u origin main
