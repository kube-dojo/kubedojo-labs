#!/bin/bash
# Step 3: the backend accepts HTTP from the frontend and not from the database;
# the database accepts HTTP from the backend and not from the frontend. Each
# blocked request is paired with the allowed request to the same server, which
# is its positive control: the server is up, so the failure is the policy's.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
backend_ip=$(kubectl -n netpol-lab get pod backend -o jsonpath='{.status.podIP}' 2>/dev/null) && [ -n "$backend_ip" ] ||
  fail "cannot read the IP of Pod backend in netpol-lab"
database_ip=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}' 2>/dev/null) && [ -n "$database_ip" ] ||
  fail "cannot read the IP of Pod database in netpol-lab"
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$backend_ip/" >/dev/null 2>&1 ||
  fail "frontend cannot reach backend on port 80: apply allow-frontend-to-backend"
kd-expect fails database wget -q -O /dev/null -T 2 "http://$backend_ip/" >/dev/null 2>&1 ||
  fail "database also reaches backend: the backend's allow rule admits more than tier=frontend"
kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$database_ip/" >/dev/null 2>&1 ||
  fail "backend cannot reach database on port 80: apply allow-backend-to-database"
kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$database_ip/" >/dev/null 2>&1 ||
  fail "frontend also reaches database: the database's allow rule admits more than tier=backend"
echo "PASS: frontend->backend and backend->database are open; database->backend and frontend->database stay blocked."
exit 0
