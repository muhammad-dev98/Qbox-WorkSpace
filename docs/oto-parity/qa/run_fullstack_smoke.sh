#!/usr/bin/env bash
# Holds the heavy lock: local backend :8011 (qbox_e2e_f) + static panel :3021 proxying to it, then the OTO smoke spec. Stops both.
BE=/home/hassaanqazi/Documents/Qbox-WorkSpace/.worktrees/oto-f-qa-be
FE=/home/hassaanqazi/Documents/Qbox-WorkSpace/.worktrees/oto-f-qa-fe
export DJANGO_ENV=test DJANGO_ENV_FILE=$SCRATCH/env.e2e-f QBOX_LOCAL_DEMO=1 TZ=Asia/Riyadh
(cd $BE && exec venv/bin/python manage.py runserver 127.0.0.1:8011 --noreload > $SCRATCH/f-backend.log 2>&1) &
BPID=$!
(cd $FE && QBOX_SPA_API_ORIGIN=http://127.0.0.1:8011 exec node scripts/serve-spa.mjs apps/merchant-panel/out 3021 > $SCRATCH/f-spa.log 2>&1) &
SPID=$!
trap 'kill $BPID $SPID 2>/dev/null; wait' EXIT
trap 'exit 143' TERM INT HUP
for i in $(seq 60); do curl -s -o /dev/null http://127.0.0.1:8011/api/v1/merchants/kyb/configuration/ && break; sleep 1; done
curl -sI http://127.0.0.1:3021/api/v1/merchants/kyb/configuration/ | grep -i '^server'
cd $FE/apps/merchant-panel && QBOX_E2E_MERCHANT_URL=http://127.0.0.1:3021 QBOX_E2E_OTO_EMAIL=demo.merchant@qbox.local QBOX_E2E_OTO_PASSWORD="${QBOX_E2E_OTO_PASSWORD:?set the local demo merchant password}"   QBOX_E2E_LOGIN_CODE_CMD="cd $BE && venv/bin/python manage.py local_login_code"   timeout 900 pnpm exec playwright test -c playwright.fullstack.config.ts e2e-fullstack/oto-smoke.spec.ts "$@"
