#!/bin/bash

set -e

echo "Compiling Traditional Chinese translations"
python3 manage.py compilemessages --locale zh_Hant

exec /home/wger/entrypoint.sh
