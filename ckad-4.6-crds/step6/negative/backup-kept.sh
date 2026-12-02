#!/bin/bash
set -euo pipefail
cdlab delete crd websites.example.com --timeout=90s
cdlab discovery example.com ''
