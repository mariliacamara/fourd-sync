#!/bin/sh
set -e

# As migrations correm só no serviço da API, antes de ele aceitar tráfego.
# O worker nunca as aplica, para não haver dois processos a migrar ao mesmo tempo.
if [ "${APP_ROLE:-api}" = "api" ]; then
  ./node_modules/.bin/prisma migrate deploy
fi

exec node dist/main.js
